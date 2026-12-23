#!/usr/bin/env bash
# Enforces per-target line coverage (T-09, A-06) from an Xcode .xcresult bundle or a
# SwiftPM coverage export (`swift test --enable-code-coverage --show-codecov-path`).
# Usage: check-coverage.sh <path.xcresult | codecov.json>
set -euo pipefail
result="${1:?usage: check-coverage.sh <path.xcresult | codecov.json>}"

# target-name regex => minimum line coverage (0-1). First match wins.
readonly GATES=(
  '^Domain$=0.90'
  '^(Backup|Health|Persistence|Snapshot|Sync)$=0.75'
  'ViewModels?$=0.70'
)

# Targets without a gate (T-09), whose package would otherwise fail for measuring nothing.
readonly UNGATED='^DesignSystem$'

# Files left out of their target's coverage, by path suffix. Only code that cannot run in CI
# belongs here, with its reason, and only with the owner's approval (T-09).
readonly EXEMPT_FILES=(
  # HealthKit calls need the signed app's entitlement, usage text and a person allowing access,
  # none of which a CI test host has; the logic behind it is tested through HealthStoreClient.
  'Packages/Data/Health/Sources/Health/HealthKitClient.swift'
)
EXEMPT_JSON="$(printf '%s\n' "${EXEMPT_FILES[@]}" | jq -R . | jq -s .)"
readonly EXEMPT_JSON

# Prints a {path, lines, covered} object for every source file in the result.
file_coverage() {
  if [[ "$result" == *.xcresult ]]; then
    xcrun xccov view --report --json "$result" \
      | jq '.targets[].files[] | {path, lines: .executableLines, covered: .coveredLines}'
    return
  fi
  # Only the tested package's own sources count: its local dependencies are gated in their own run.
  jq --arg sources "${result%%/.build/*}/Sources/" '
    .data[0].files[]
    | select(.filename | startswith($sources))
    | {path: .filename, lines: .summary.lines.count, covered: .summary.lines.covered}' "$result"
}

# Prints one "target<TAB>coverage" line per package target, which is the folder under Sources/.
# Xcode reports binaries instead, and repeats a file for each one that links it; the best of
# those is a lower bound on the file's real coverage.
target_coverage() {
  file_coverage | jq -rs --argjson exempt "$EXEMPT_JSON" '
    map(
      select(.path as $p | $exempt | any(. as $e | $p | endswith($e)) | not)
      | (.path | capture("/Packages/.+/Sources/(?<target>[^/]+)/")?) as $match
      | select($match != null)
      | . + $match)
    | group_by(.path) | map(max_by(.covered))
    | group_by(.target)[]
    | select((map(.lines) | add) > 0)
    | [.[0].target, ((map(.covered) | add) / (map(.lines) | add))]
    | @tsv'
}

if ! targets="$(target_coverage)"; then
  echo "::error::Coverage in ${result} could not be read (T-09)."
  exit 1
fi

status=0
measured=0
while IFS=$'\t' read -r name coverage; do
  if [[ "$name" =~ $UNGATED ]]; then measured=1; fi
  for gate in "${GATES[@]}"; do
    pattern="${gate%=*}"
    minimum="${gate##*=}"
    if [[ "$name" =~ $pattern ]]; then
      measured=1
      if awk -v c="$coverage" -v m="$minimum" 'BEGIN { exit !(c < m) }'; then
        echo "::error::${name} coverage $(awk -v c="$coverage" 'BEGIN{printf "%.1f", c*100}')% < $(awk -v m="$minimum" 'BEGIN{printf "%.0f", m*100}')% (T-09)."
        status=1
      else
        echo "${name}: $(awk -v c="$coverage" 'BEGIN{printf "%.1f", c*100}')% ok"
      fi
      break
    fi
  done
done <<< "$targets"

if (( measured == 0 )); then
  echo "::error::No gated target in ${result} (T-09). Targets found: $(cut -f1 <<< "$targets" | xargs)."
  status=1
fi
exit "$status"
