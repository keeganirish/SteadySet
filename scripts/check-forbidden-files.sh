#!/usr/bin/env bash
# Blocks files that must never be committed (G-06, S-05).
# Usage: check-forbidden-files.sh [--staged | <base-ref>]
set -euo pipefail
readonly FORBIDDEN='(^|/)(xcuserdata/|DerivedData/|\.build/|\.DS_Store$|\.env(\..*)?$|.*\.p12$|.*\.mobileprovision$|.*\.p8$|Secrets\.xcconfig$|GoogleService-Info\.plist$)'
readonly MAX_FILE_BYTES=$((1024 * 1024))

if [[ "${1:-}" == "--staged" ]]; then
  diff_args=(--cached)
else
  diff_args=("${1:?usage: check-forbidden-files.sh [--staged | <base-ref>]}...HEAD")
fi

status=0
while IFS= read -r file; do
  if [[ "$file" =~ $FORBIDDEN ]]; then
    echo "::error file=${file}::Forbidden file type (G-06)."
    status=1
  elif [[ -f "$file" ]] && (( $(wc -c < "$file") > MAX_FILE_BYTES )); then
    echo "::error file=${file}::File over 1 MB; large assets need an ADR (G-06)."
    status=1
  fi
done < <(git diff --name-only --diff-filter=ACM "${diff_args[@]}")
exit "$status"
