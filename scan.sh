#!/usr/bin/env bash
set -euo pipefail
if [ -z "${QS_KEY:-}" ] && [ -z "${QS_EMAIL:-}" ]; then
  echo "::error::Set api-key (recommended) or email"
  exit 1
fi
args=(--data-urlencode "host=$QS_HOST" --data-urlencode "checks=$QS_CHECKS")
[ -n "${QS_EMAIL:-}" ] && args+=(--data-urlencode "email=$QS_EMAIL")
[ -n "${QS_CBOM:-}" ] && args+=(--data-urlencode "include_cbom=true")
auth=()
[ -n "${QS_KEY:-}" ] && auth=(-H "Authorization: Bearer $QS_KEY")
status=$(curl -sS --max-time 90 -G "$QS_API" "${auth[@]}" "${args[@]}" -o qsafe.json -w '%{http_code}' || echo "000")
if [ "$status" != "200" ]; then
  msg=$(jq -r '.error // empty' qsafe.json 2>/dev/null || true)
  echo "::error::Q Safe API returned HTTP $status${msg:+: $msg}"
  exit 1
fi
score=$(jq -r .score qsafe.json)
level=$(jq -r '.pqLevel // "none"' qsafe.json)
label=$(jq -r .label qsafe.json)
{
  echo "score=$score"
  echo "pq_level=$level"
  echo "label=$label"
} >> "$GITHUB_OUTPUT"
if [ -n "${QS_CBOM:-}" ]; then
  jq '.cbom' qsafe.json > "$QS_CBOM"
fi
{
  echo "### Q Safe: $QS_HOST scored $score/100 ($label)"
  echo
  echo "Post-quantum key exchange on HTTPS: **$level**. Threshold: $QS_MIN."
  echo
  echo "| Severity | Finding |"
  echo "| --- | --- |"
  jq -r '.report.findings[] | select(.severity != "info") | "| \(.severity) | \(.title) |"' qsafe.json
  [ -n "${QS_CBOM:-}" ] && echo && echo "CBOM written to \`$QS_CBOM\`."
  true
} >> "$GITHUB_STEP_SUMMARY"
echo "Q Safe: $QS_HOST scored $score/100 ($label), post-quantum level $level"
jq -r '.report.findings[] | select(.severity != "info") | "  [\(.severity)] \(.title)"' qsafe.json
if [ "$QS_MIN" -gt 0 ] && [ "$score" -lt "$QS_MIN" ]; then
  echo "::error::Q Safe score $score is below $QS_MIN for $QS_HOST"
  exit 1
fi
if [ "$QS_REQUIRE_PQ" = "true" ] && [ "$level" = "none" ]; then
  echo "::error::$QS_HOST accepts no post-quantum key exchange group"
  exit 1
fi
