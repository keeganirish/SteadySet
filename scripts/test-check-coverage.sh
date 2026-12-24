#!/usr/bin/env bash
# Tests check-coverage.sh against small made-up reports, so the gate can't pass without
# measuring anything (T-09).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0

# Expects the gate to end with `status` (pass or fail) for the report at `path`.
expect() {
  local status="$1" name="$2" path="$3" actual=pass output
  output="$(PATH="$work/bin:$PATH" bash scripts/check-coverage.sh "$path" 2>&1)" || actual=fail
  if [[ "$actual" != "$status" ]]; then
    echo "::error::${name}: expected ${status}, got ${actual}. Output: ${output}"
    failures=$((failures + 1))
  fi
}

# Writes a SwiftPM export where `target` of `package` has `covered` of 100 lines, and prints its path.
export_report() {
  local package="$work/Packages/$1" target="$2" covered="$3"
  mkdir -p "$package/.build"
  jq -n --arg file "$package/Sources/$target/File.swift" --argjson covered "$covered" \
    '{data: [{files: [{filename: $file, summary: {lines: {count: 100, covered: $covered}}}]}]}' \
    > "$package/.build/report.json"
  echo "$package/.build/report.json"
}

echo 'not json' > "$work/malformed.json"
: > "$work/empty.json"
expect fail "missing report" "$work/missing.json"
expect fail "malformed report" "$work/malformed.json"
expect fail "empty report" "$work/empty.json"
expect fail "no gated target" "$(export_report Data/Renamed Renamed 100)"
expect pass "package of views only" "$(export_report DesignSystem DesignSystem 0)"
for target in Backup Health Persistence Snapshot; do
  expect fail "${target} below 75%" "$(export_report "Data/$target" "$target" 74)"
  expect pass "${target} at 75%" "$(export_report "Data/$target" "$target" 75)"
done

# Xcode names targets after the binaries it builds and lists a package's files under each one
# that links them. This stands in for xccov, printing the report the test saved.
mkdir "$work/bin"
printf '#!/usr/bin/env bash\ncat "%s"\n' "$work/xccov.json" > "$work/bin/xcrun"
chmod +x "$work/bin/xcrun"
xcode_report() {
  jq -n --argjson covered "$1" \
    '{path: "/repo/Packages/Domain/Sources/Domain/File.swift", executableLines: 100} as $file
      | {targets: [
          {name: "SteadySet.app", files: [$file + {coveredLines: 10}]},
          {name: "DomainTests.xctest", files: [$file + {coveredLines: $covered}]}
        ]}' > "$work/xccov.json"
}
xcode_report 90
expect pass "Xcode result at the gate" "$work/ci.xcresult"
xcode_report 89
expect fail "Xcode result below the gate" "$work/ci.xcresult"
echo '{"targets": []}' > "$work/xccov.json"
expect fail "Xcode result without targets" "$work/ci.xcresult"

if (( failures > 0 )); then exit 1; fi
echo "check-coverage.sh: all cases ok"
