#!/usr/bin/env bash
# Fails PRs over the size limit and warns on large commits (G-01, G-04).
# Usage: check-pr-size.sh <base-ref>
set -euo pipefail
base="${1:?usage: check-pr-size.sh <base-ref>}"
readonly MAX_PR_LINES="${MAX_PR_LINES:-400}"
readonly WARN_COMMIT_LINES="${WARN_COMMIT_LINES:-150}"
EXCLUDES=(':(exclude)*.resolved' ':(exclude)*.xcstrings' ':(exclude)*.pbxproj' ':(exclude)**/Generated/**' ':(exclude)docs/**')

count_lines() {
  git diff --numstat "$@" -- . "${EXCLUDES[@]}" | awk '$1 != "-" { total += $1 + $2 } END { print total + 0 }'
}

pr_lines="$(count_lines "${base}...HEAD")"
echo "PR changes ${pr_lines} lines (limit ${MAX_PR_LINES}, excluding lockfiles, catalogs, generated, docs)."

while read -r sha; do
  lines="$(count_lines "${sha}^" "${sha}")"
  if (( lines > WARN_COMMIT_LINES )); then
    echo "::warning::Commit ${sha:0:8} changes ${lines} lines; consider splitting (G-01)."
  fi
done < <(git rev-list --no-merges "${base}..HEAD")

if (( pr_lines > MAX_PR_LINES )); then
  echo "::error::PR is ${pr_lines} lines; split it into smaller PRs (G-04)."
  exit 1
fi
