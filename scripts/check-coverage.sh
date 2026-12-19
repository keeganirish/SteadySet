#!/usr/bin/env bash
# Enforces per-target line coverage (T-09, A-06) from an Xcode .xcresult bundle or a
# SwiftPM coverage export (`swift test --enable-code-coverage --show-codecov-path`).
# Usage: check-coverage.sh <path.xcresult | codecov.json>
set -euo pipefail
result="${1:?usage: check-coverage.sh <path.xcresult | codecov.json>}"

# target-name regex => minimum line coverage (0-1). First match wins.
readonly GATES=(
  '^Domain$=0.90'
  '^(Persistence|Sync|Health)$=0.75'
  'ViewModels?$=0.70'
)

# Files left out of their target's coverage, by path suffix. Only code that cannot run in CI
# belongs here, with its reason, and only with the owner's approval (T-09).
readonly EXEMPT_FILES=(
  # HealthKit calls need the signed app's entitlement, usage text and a person allowing access,
  # none of which a CI test host has; the logic behind it is tested through HealthStoreClient.
  'Packages/Data/Health/Sources/Health/HealthKitClient.swift'
)
EXEMPT_JSON="$(printf '%s\n' "${EXEMPT_FILES[@]}" | jq -R . | jq -s .)"
readonly EXEMPT_JSON

# Prints one "target<TAB>coverage" line per target.
target_coverage() {
  if [[ "$result" == *.xcresult ]]; then
    xcrun xccov view --report --json "$result" | jq -r --argjson exempt "$EXEMPT_JSON" '
      .targets[]
      | [.files[] | select(.path as $p | $exempt | any(. as $e | $p | endswith($e)) | not)] as $files
      | select(($files | map(.executableLines) | add // 0) > 0)
      | [.name, (($files | map(.coveredLines) | add) / ($files | map(.executableLines) | add))]
      | @tsv'
    return
  fi
  # SwiftPM reports files, not targets; a target is the folder under Sources/. Only the
  # tested package's own sources count: its local dependencies are gated in their own run.
  local package="${result%%/.build/*}"
  jq -r --arg sources "${package}/Sources/" --argjson exempt "$EXEMPT_JSON" '
    [.data[0].files[]
      | select(.filename | startswith($sources))
      | select(.filename as $f | $exempt | any(. as $e | $f | endswith($e)) | not)
      | (.filename | capture("/Sources/(?<target>[^/]+)/")?) as $match
      | select($match != null)
      | {target: $match.target, count: .summary.lines.count, covered: .summary.lines.covered}]
    | group_by(.target)[]
    | [.[0].target, ((map(.covered) | add) / (map(.count) | add))]
    | @tsv' "$result"
}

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
done < <(target_coverage)
exit "$status"
