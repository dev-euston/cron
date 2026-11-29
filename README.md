# cron

Scheduler for the [autodev](https://github.com/dev-euston/autodev) stack. A small Alpine image running BusyBox `crond` that drives jira-code and mr-reviewer by calling their APIs over the compose network.

| Job | Calls | Default |
|---|---|---|
| `jobs/jira-code.sh advance-all` | `POST /api/advance-all` with `{"enabledProjectKeys": [...]}` from `ENABLED_PROJECT_KEYS` | every 5 min |
| `jobs/jira-code.sh check-prs` | `GET /api/check-prs` | every 5 min |
| `jobs/jira-code.sh retry-failed` | `GET /api/retry-failed` | every minute |
| `jobs/mr-reviewer.sh` | `GET /api/mergerequests`, then `POST /api/review/auto` + `/api/review/check-replies` per open PR/MR | every 10 min |

## Environment

| Variable | Default |
|---|---|
| `JIRA_CODE_URL` | `http://jira-code:3101` |
| `MR_REVIEWER_URL` | `http://mr-reviewer:3102` |
| `ENABLED_PROJECT_KEYS` | empty (advance-all is skipped) |
| `TZ` | container default (UTC) |

## Schedule

`crontab` is mounted at `/opt/crontab` and copied into `/etc/crontabs/root` on start, because crond wants it root-owned. After editing it, run `docker compose restart cron`; no rebuild is needed. Job output goes to the container log (`docker compose logs -f cron`).

Built and run by autodev's `docker-compose.yml` from `services/cron`.
