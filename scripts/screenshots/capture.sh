#!/usr/bin/env bash
# Runs the screenshot tests on the newest simulator whose name matches SIMULATOR. Images and
# logs are pushed to OUTPUT_BRANCH after the build and after each test, so a slow or failed
# test never costs the earlier ones.
set -euo pipefail
source ci.env
readonly OUT=/tmp/arlis-shots
mkdir -p "$OUT"
git -C "$OUT" init -q -b output
python3 scripts/screenshots/seed.py /tmp/arlis-seed.json

publish() {
  git -C "$OUT" add -A
  git -C "$OUT" -c user.name="github-actions[bot]" \
    -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
    commit -q --allow-empty -m "chore: App Store screenshots, $1"
  git -C "$OUT" push -q --force \
    "https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}.git" "output:${OUTPUT_BRANCH}"
}

udid="$(xcrun simctl list devices available --json | jq -r --arg name "$SIMULATOR" '
  .devices | to_entries | map(select(.key | test("SimRuntime\\.iOS-")))
  | sort_by(.key | capture("iOS-(?<v>[0-9-]+)").v | split("-") | map(tonumber))
  | map(.value[] | select(.name | test($name))) | last.udid // empty')"
[[ -n "$udid" ]] || { echo "No simulator matches ${SIMULATOR}" >&2; exit 1; }
xcrun simctl list devices available > "$OUT/devices.txt"
xcrun simctl boot "$udid" &

status=0
xcodebuild build-for-testing -project "$XCODE_PROJECT" -scheme Screenshots \
  -destination "id=$udid" -derivedDataPath build/dd > "$OUT/build.log" 2>&1 || status=$?
{ date -u; grep -E "error:|BUILD" "$OUT/build.log" | head -40 || true; } > "$OUT/build-summary.txt"
rm "$OUT/build.log"
publish "build"
(( status == 0 )) || exit "$status"

xcrun simctl bootstatus "$udid" -b
xcrun simctl ui "$udid" appearance "${APPEARANCE:-light}"
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState discharging --batteryLevel 100 \
  --wifiBars 3 --cellularMode active --cellularBars 4
for test in ${TESTS:-test_1_browse test_2_workout test_3_setup test_4_privacy test_6_liveActivity test_5_widgets}; do
  xcodebuild test-without-building -project "$XCODE_PROJECT" -scheme Screenshots \
    -destination "id=$udid" -derivedDataPath build/dd -parallel-testing-enabled NO \
    -only-testing:"ArlisUITests/AppStoreScreenshots/$test" > "$OUT/$test.log" 2>&1 || status=$?
  publish "$test"
done
exit "$status"
