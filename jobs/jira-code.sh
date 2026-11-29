#!/usr/bin/env bash
# Usage: jira-code.sh advance-all | check-prs | retry-failed
set -uo pipefail

BASE="${JIRA_CODE_URL:-http://jira-code:3101}"
ts() { date '+%Y-%m-%d %H:%M:%S'; }

case "${1:-}" in
  advance-all)
    if [ -z "${ENABLED_PROJECT_KEYS:-}" ]; then
      echo "$(ts) [jira-code] advance-all skipped: ENABLED_PROJECT_KEYS is empty"
      exit 0
    fi
    body=$(jq -cn --arg keys "$ENABLED_PROJECT_KEYS" \
      '{enabledProjectKeys: ($keys | split(",") | map(gsub("^\\s+|\\s+$"; "")) | map(select(length > 0)))}')
    out=$(curl -fsS -m 60 -X POST "$BASE/api/advance-all" -H 'Content-Type: application/json' -d "$body" 2>&1)
    ;;
  check-prs | retry-failed)
    out=$(curl -fsS -m 120 "$BASE/api/$1" 2>&1)
    ;;
  *)
    echo "usage: $0 advance-all|check-prs|retry-failed" >&2
    exit 2
    ;;
esac
rc=$?
echo "$(ts) [jira-code] $1 rc=$rc ${out:0:500}"
exit $rc
