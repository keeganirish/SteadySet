#!/usr/bin/env bash
# Runs the screenshot tests on the newest Pro Max and Pro simulators. Images and logs go to
# /tmp/steadyset-shots. A failed test doesn't stop the others.
set -euo pipefail
source ci.env
readonly OUT=/tmp/steadyset-shots
mkdir -p "$OUT"
python3 scripts/screenshots/seed.py /tmp/steadyset-seed.json
xcrun simctl list devices available > "$OUT/devices.txt"

newest() {
  xcrun simctl list devices available --json | jq -r --arg name "$1" '
    .devices | to_entries | map(select(.key | test("SimRuntime\\.iOS-")))
    | sort_by(.key | capture("iOS-(?<v>[0-9-]+)").v | split("-") | map(tonumber))
    | map(.value[] | select(.name | test($name))) | last.udid // empty'
}

status=0
xcodebuild build-for-testing -project "$XCODE_PROJECT" -scheme "$XCODE_SCHEME" \
  -destination "generic/platform=iOS Simulator" -derivedDataPath build/dd > "$OUT/build.log" 2>&1 || status=$?
if (( status != 0 )); then
  grep -E "error:|BUILD" "$OUT/build.log" | head -40
  exit "$status"
fi
rm "$OUT/build.log"

for pattern in '^iPhone [0-9]+ Pro Max$' '^iPhone [0-9]+ Pro$'; do
  udid="$(newest "$pattern")"
  [[ -n "$udid" ]] || { echo "No simulator matches ${pattern}" >&2; exit 1; }
  xcrun simctl bootstatus "$udid" -b
  xcrun simctl ui "$udid" appearance light
  xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100 \
    --wifiBars 3 --cellularMode active --cellularBars 4
  xcodebuild test-without-building -project "$XCODE_PROJECT" -scheme "$XCODE_SCHEME" \
    -destination "id=$udid" -derivedDataPath build/dd -parallel-testing-enabled NO \
    -only-testing:SteadySetUITests/AppStoreScreenshots > "$OUT/test-$udid.log" 2>&1 || status=$?
  xcrun simctl shutdown "$udid"
done
grep -hE "error:|Test Case.*(passed|failed)" "$OUT"/test-*.log || true
exit "$status"
