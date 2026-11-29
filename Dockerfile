# Generic cron runner: BusyBox crond plus a few helpers. All schedules and job scripts
# come from the mounted config directory (default /config), so the image knows nothing
# about what it runs.
FROM alpine:3.20

RUN apk add --no-cache bash ca-certificates curl jq tzdata

COPY bin/ /usr/local/bin/
RUN chmod +x /usr/local/bin/*

ENV CRON_CONFIG_DIR=/config

ENTRYPOINT ["/usr/local/bin/cron-entrypoint"]
