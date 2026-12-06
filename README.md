# cron

A small, generic cron runner: Alpine + BusyBox `crond` with helpers for HTTP calls and logging. The image contains no schedules or jobs. You mount a config directory, and everything it runs comes from there.

## Config directory

Mount it at `/config` (override with `CRON_CONFIG_DIR`):

```
config/
  crontab        # required
  jobs/*.sh      # optional scripts the crontab calls
```

A crontab line looks like this:

```cron
*/5 * * * * /usr/local/bin/run-job <name> <command> [args...]
```

Use the full path to `run-job`, because crond may start jobs with a minimal `PATH`. `run-job` restores the full environment, including `PATH`, before running the command.

See [`examples/crontab`](examples/crontab).

On start, the crontab is validated and copied into `/etc/crontabs/root`, because crond requires a root-owned file. An invalid crontab at start stops the container.

## Reloading

Edits to the mounted crontab are picked up without a restart. `cron-watch` polls the file every few seconds (polling, because inotify is unreliable across Docker Desktop bind mounts). When the content changes it runs `cron-reload`, which validates the file and installs it atomically. crond runs the new schedule within a minute.

**Ad-hoc runs.** A writer can drop `$CRON_TRIGGER_DIR/<id>.run` (default `/config/.triggers/`) containing a job label; `cron-watch` then runs that job's crontab line now (enabled or not) through `run-job`. The command comes from the crontab, never from the trigger file. Files present at start are ignored.

- **Invalid edits are rejected.** The previous crontab keeps running and the error is logged. Checks cover blank/comment lines, `NAME=value` lines, `@daily`-style lines and five-field lines with a command, plus CRLF line endings. Values are not range-checked.
- **Manual reload or dry run:** `docker compose exec cron cron-reload` (or `cron-reload --check` to validate only).
- **Write the crontab atomically** (write a temp file in the same directory, then rename), so the watcher never reads a half-written file. The watcher also waits for the content to be stable for a second before acting.
- **Status file (optional).** Set `CRON_STATUS_FILE` and every reload attempt writes JSON there, so a UI or script can confirm a change was applied:

  ```json
  {"ok": true, "error": null, "checksum": "<sha256 of crontab>", "appliedChecksum": "<sha256 last installed>",
   "jobs": 3, "checkedAt": "2026-12-01T22:40:29Z"}
  ```

  A change is live when `appliedChecksum` equals the SHA-256 of the file you wrote. If `ok` is false, `error` says why and `appliedChecksum` still points at the schedule that is running. Mount the status file's directory somewhere the reader can see it.

The crontab mount can now be read-write for whatever edits it; the cron container itself only needs read access.

## Helpers

| Command | Purpose |
|---|---|
| `run-job <name> <cmd...>` | Loads the container's environment (crond can start jobs with a minimal one), runs the command, and writes timestamped output plus the exit code and duration to the container log |
| `cron-reload [--check]` | Validates the crontab and installs it for crond; rejects invalid files and keeps the old schedule |
| `cron-watch` | Started by the entrypoint; runs `cron-reload` when the crontab changes |
| `http-call <METHOD> <URL> [JSON]` | `curl` that fails on HTTP errors, sends a JSON body when given, and trims long responses |

`bash`, `curl` and `jq` are available to job scripts. Run scripts as `bash /config/jobs/x.sh` so they don't depend on the executable bit surviving the mount.

## Environment

| Variable | Default | Purpose |
|---|---|---|
| `CRON_CONFIG_DIR` | `/config` | Where the config directory is mounted |
| `CRONTAB` | `$CRON_CONFIG_DIR/crontab` | Crontab file to load |
| `CRON_LOG_LEVEL` | `8` | crond log level (0 = most verbose) |
| `CRON_WATCH` | `1` | Set to `0` to disable the crontab watcher |
| `CRON_WATCH_INTERVAL` | `5` | Seconds between crontab change checks |
| `CRON_TRIGGER_DIR` | `$CRON_CONFIG_DIR/.triggers` | Directory polled for `*.run` ad-hoc trigger files |
| `CRON_STATUS_FILE` | unset | If set, `cron-reload` writes a JSON status file here |
| `NOTIFY_URL` | unset | If set, `run-job` POSTs `{"level","text"}` JSON here when a job fails or recovers (see below) |
| `NOTIFY_REPEAT` | `3600` | Seconds between repeat "still failing" alerts for the same job |
| `NOTIFY_STATE_DIR` | `/tmp/run-job-state` | Per-job failure state; lost on container restart |
| `HTTP_TIMEOUT` | `120` | `http-call` timeout in seconds |
| `HTTP_MAX_OUTPUT` | `500` | Characters of the response `http-call` prints |
| `TZ` | UTC | Time zone the schedule runs in |

All other container env vars are passed through to jobs.

## Failure alerts

With `NOTIFY_URL` set, `run-job` sends a message (`level` is `error` or `success`, plus `text` with the last output lines) on the first failure of a job, again every `NOTIFY_REPEAT` seconds while it keeps failing, and once when it works again. Jobs that run every minute therefore cannot flood the channel. Delivery is best effort with a 10 s timeout and never changes how the job runs. The endpoint is anything that accepts that JSON, such as a chat bridge.

## Usage with Compose

```yaml
cron:
  build: ./cron
  restart: unless-stopped
  environment:
    TZ: Asia/Singapore
  volumes:
    - ./config/cron:/config:ro
```
