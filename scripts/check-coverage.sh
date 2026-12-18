#!/usr/bin/env bash
# Enforces per-target line coverage from an .xcresult bundle (T-09, A-06).
# Usage: check-coverage.sh <path.xcresult>
set -euo pipefail
result="${1:?usage: check-coverage.sh <path.xcresult>}"

# target-name regex => minimum line coverage (0-1). First match wins.
readonly GATES=(
  '^Domain$=0.90'
  '^(Persistence|Sync|Health)$=0.75'
  'ViewModels?$=0.70'
)

report="$(xcrun xccov view --report --json "$result")"
status=0
while IFS=$'\t' read -r name coverage; do
  for gate in "${GATES[@]}"; do
    pattern="${gate%=*}"
    minimum="${gate##*=}"
    if [[ "$name" =~ $pattern ]]; then
      if awk -v c="$coverage" -v m="$minimum" 'BEGIN { exit !(c < m) }'; then
        echo "::error::${name} coverage $(awk -v c="$coverage" 'BEGIN{printf "%.1f", c*100}')% < $(awk -v m="$minimum" 'BEGIN{printf "%.0f", m*100}')% (T-09)."
        status=1
      else
        echo "${name}: $(awk -v c="$coverage" 'BEGIN{printf "%.1f", c*100}')% ok"
      fi
      break
    fi
  done
done < <(jq -r '.targets[] | [.name, .lineCoverage] | @tsv' <<<"$report")
exit "$status"
