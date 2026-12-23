#!/usr/bin/env bash
# Tests find-tested-build.sh, so build-test is skipped only for files that already passed it.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0
readonly OWN=1 FORK=2
name="$(bash scripts/tested-build-name.sh)"

# Expects `answer` (true or false) for the API response at `path`.
expect() {
  local answer="$1" case_name="$2" path="$3" output
  output="$(REPOSITORY_ID=$OWN bash scripts/find-tested-build.sh "$path")"
  if [[ "$output" != "build-tested=${answer}" ]]; then
    echo "::error::${case_name}: expected ${answer}, got ${output}"
    failures=$((failures + 1))
  fi
}

# Writes a response with one artifact and prints its path.
response() {
  local artifact="$1" expired="$2" head_repository="$3" path
  path="$(mktemp "$work/XXXXXX")"
  jq -n --arg name "$artifact" --argjson expired "$expired" --argjson own "$OWN" --argjson head "$head_repository" \
    '{artifacts: [{name: $name, expired: $expired,
      workflow_run: {repository_id: $own, head_repository_id: $head}}]}' > "$path"
  echo "$path"
}

echo '{"artifacts": []}' > "$work/none"
echo '{"message": "Server Error"}' > "$work/error"
: > "$work/empty"

expect true "same files, own branch" "$(response "$name" false "$OWN")"
expect false "same files, fork" "$(response "$name" false "$FORK")"
expect false "same files, expired" "$(response "$name" true "$OWN")"
expect false "other files" "$(response "tested-build-0000" false "$OWN")"
expect false "no artifacts" "$work/none"
expect false "error response" "$work/error"
expect false "empty response" "$work/empty"
expect false "missing response" "$work/missing"

if (( failures > 0 )); then exit 1; fi
echo "find-tested-build.sh: all cases passed."
