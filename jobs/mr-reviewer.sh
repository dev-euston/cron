#!/usr/bin/env bash
# Queue an auto-review for every open PR/MR mr-reviewer is configured to watch, then
# re-check replies on open findings. review/auto skips MRs whose head SHA / diff is unchanged,
# so running this often is cheap.
set -uo pipefail

BASE="${MR_REVIEWER_URL:-http://mr-reviewer:3102}"
ts() { date '+%Y-%m-%d %H:%M:%S'; }

mrs=$(curl -fsS -m 120 "$BASE/api/mergerequests") || {
  echo "$(ts) [mr-reviewer] failed to list merge requests"
  exit 1
}

count=$(printf '%s' "$mrs" | jq 'length')
echo "$(ts) [mr-reviewer] $count open PR/MR(s)"

printf '%s' "$mrs" | jq -r '.[] | [(if .provider == "github" then "github:" + .projectPath else .projectPath end), (.iid | tostring)] | @tsv' |
while IFS=$'\t' read -r project iid; do
  q="project=$(jq -rn --arg v "$project" '$v|@uri')&mr=$iid"
  r=$(curl -fsS -m 60 -X POST "$BASE/api/review/auto?$q" 2>&1); rc=$?
  echo "$(ts) [mr-reviewer] review/auto $project#$iid rc=$rc ${r:0:200}"
  r=$(curl -fsS -m 120 -X POST "$BASE/api/review/check-replies?$q" 2>&1); rc=$?
  echo "$(ts) [mr-reviewer] check-replies $project#$iid rc=$rc ${r:0:200}"
done
