#!/usr/bin/env bash
# Looks for a passing build-test of exactly the files checked out here, and prints
# "build-tested=true" or "build-tested=false" (ADR 0011).
# Usage: find-tested-build.sh <artifacts-json>, the response of GitHub's "list artifacts" endpoint
# for the name that `tested-build-name.sh` prints.
set -euo pipefail
artifacts="${1:?usage: find-tested-build.sh <artifacts-json>}"
name="$(bash "$(dirname "$0")/tested-build-name.sh")"

# Anyone can open a PR from a fork and upload an artifact with any name, so only builds of this
# repository's own branches count.
matches="$(jq --arg name "$name" --argjson repository "${REPOSITORY_ID:?}" \
  '[.artifacts[] | select(.name == $name and (.expired | not)
    and .workflow_run.repository_id == $repository
    and .workflow_run.head_repository_id == $repository)] | length' "$artifacts" 2>/dev/null)" || matches=0

# Anything unreadable counts as untested, so a failed lookup costs a build and never skips one.
if [[ "$matches" =~ ^[1-9][0-9]*$ ]]; then echo "build-tested=true"; else echo "build-tested=false"; fi
