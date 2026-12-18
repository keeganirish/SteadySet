#!/usr/bin/env bash
# A PR that adds or changes a third-party dependency must add or edit an ADR (A-09, M-05, P-02).
# Usage: check-deps-adr.sh <base-ref>
set -euo pipefail
base="${1:?usage: check-deps-adr.sh <base-ref>}"
changed="$(git diff --name-only "${base}...HEAD")"
if ! grep -qE '(^|/)Package\.swift$|Package\.resolved$' <<<"$changed"; then
  exit 0
fi
if git diff "${base}...HEAD" -- '*Package.swift' | grep -qE '^\+.*\.package\(' \
  && ! grep -qE '^docs/adr/[0-9]{4}-.*\.md$' <<<"$changed"; then
  echo "::error::New package dependency without an ADR in docs/adr/ (A-09)."
  exit 1
fi
