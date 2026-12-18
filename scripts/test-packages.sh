#!/usr/bin/env bash
# Builds and tests every local Swift package with warnings as errors, then applies the
# coverage gates (C-05, T-09). Packages are tested on their own so a broken layer
# boundary fails here, before the app links them together.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

status=0
while IFS= read -r manifest; do
  package="$(dirname "$manifest")"
  echo "== ${package}"
  swift test --package-path "$package" --enable-code-coverage -Xswiftc -warnings-as-errors
  scripts/check-coverage.sh "$(swift test --package-path "$package" --show-codecov-path)" || status=1
done < <(git ls-files -- 'Packages/*/Package.swift')
exit "$status"
