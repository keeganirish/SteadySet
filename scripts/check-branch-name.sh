#!/usr/bin/env bash
# Branch names follow type/short-kebab-description (G-03). Bots use their own prefix. Usage: check-branch-name.sh <branch>
set -euo pipefail
source "$(dirname "$0")/lib-conventional.sh"
branch="${1:?usage: check-branch-name.sh <branch>}"
pattern="^(${CC_TYPES}|dependabot|claude)/[a-z0-9]+([-/._][a-z0-9]+)*$"
if ! [[ "$branch" =~ $pattern ]]; then
  echo "::error::Branch '${branch}' must look like feat/log-set-entry (types: ${CC_TYPES//|/ })"
  exit 1
fi
