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

On start, the crontab is copied into `/etc/crontabs/root`, because crond requires a root-owned file. After editing it, restart the container.

## Helpers

| Command | Purpose |
|---|---|
| `run-job <name> <cmd...>` | Loads the container's environment (crond can start jobs with a minimal one), runs the command, and writes timestamped output plus the exit code and duration to the container log |
| `http-call <METHOD> <URL> [JSON]` | `curl` that fails on HTTP errors, sends a JSON body when given, and trims long responses |

`bash`, `curl` and `jq` are available to job scripts. Run scripts as `bash /config/jobs/x.sh` so they don't depend on the executable bit surviving the mount.

## Environment

| Variable | Default | Purpose |
|---|---|---|
| `CRON_CONFIG_DIR` | `/config` | Where the config directory is mounted |
| `CRONTAB` | `$CRON_CONFIG_DIR/crontab` | Crontab file to load |
| `CRON_LOG_LEVEL` | `8` | crond log level (0 = most verbose) |
| `HTTP_TIMEOUT` | `120` | `http-call` timeout in seconds |
| `HTTP_MAX_OUTPUT` | `500` | Characters of the response `http-call` prints |
| `TZ` | UTC | Time zone the schedule runs in |

All other container env vars are passed through to jobs.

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
