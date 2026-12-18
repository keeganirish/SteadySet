#!/usr/bin/env bash
# Validates every commit subject in BASE..HEAD (G-02). Usage: check-commits.sh <base-ref>
set -euo pipefail
source "$(dirname "$0")/lib-conventional.sh"
base="${1:?usage: check-commits.sh <base-ref>}"
failures=0
while IFS= read -r line; do
  sha="${line%% *}"
  subject="${line#* }"
  if ! reason="$(validate_subject "$subject")"; then
    echo "::error::${sha:0:8} ${reason//$'\n'/ | }"
    failures=$((failures + 1))
  fi
done < <(git log --no-merges --format='%H %s' "${base}..HEAD")
exit $(( failures > 0 ))
