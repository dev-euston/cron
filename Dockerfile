FROM alpine:3.20

RUN apk add --no-cache bash curl jq tzdata

COPY jobs/ /opt/jobs/
RUN chmod +x /opt/jobs/*.sh

# docker/cron/crontab is bind-mounted at /opt/crontab and copied in on start (crond wants it
# root-owned), so schedule edits only need `docker compose restart cron`.
CMD ["sh", "-c", "cp /opt/crontab /etc/crontabs/root && chmod 600 /etc/crontabs/root && exec crond -f -l 8"]
