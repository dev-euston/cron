# Generic cron runner: BusyBox crond plus a few helpers. All schedules and job scripts
# come from the mounted config directory (default /config), so the image knows nothing
# about what it runs.
FROM alpine:3.21

RUN sed -i 's|https://dl-cdn|http://dl-cdn|g' /etc/apk/repositories \
 && apk add --no-cache bash ca-certificates curl jq tzdata \
 && sed -i 's|http://dl-cdn|https://dl-cdn|g' /etc/apk/repositories

COPY bin/ /usr/local/bin/
RUN chmod +x /usr/local/bin/*

ENV CRON_CONFIG_DIR=/config

ENTRYPOINT ["/usr/local/bin/cron-entrypoint"]
