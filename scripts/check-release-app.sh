#!/usr/bin/env bash
# Checks a built SteadySet.app for problems that App Store Connect rejects after upload, or that
# only show up on a device: mismatched versions, a missing privacy manifest, lost entitlements.
# Usage: check-release-app.sh <path/to/SteadySet.app>
set -euo pipefail
app="${1:?usage: check-release-app.sh <path/to/SteadySet.app>}"
readonly BUNDLE_ID="com.keeganirish.steadyset"
readonly APP_GROUP="group.${BUNDLE_ID}"
widgets="$app/PlugIns/SteadySetWidgets.appex"
status=0

expect() {
  local label="$1" expected="$2" actual="$3"
  if [[ "$actual" == "$expected" ]]; then
    echo "ok: ${label} = ${actual}"
  else
    echo "::error::${label}: expected '${expected}', found '${actual}'."
    status=1
  fi
}

# Prints a value from a plist, or nothing when the key is missing.
plist_value() { /usr/libexec/PlistBuddy -c "Print :$2" "$1" 2>/dev/null || true; }

entitlements="$(mktemp -d)"
trap 'rm -rf "$entitlements"' EXIT
codesign --verify --deep --strict "$app"
codesign -d --entitlements "$entitlements/app.plist" --xml "$app"
codesign -d --entitlements "$entitlements/widgets.plist" --xml "$widgets"

expect "app bundle ID" "$BUNDLE_ID" "$(plist_value "$app/Info.plist" CFBundleIdentifier)"
expect "widgets bundle ID" "${BUNDLE_ID}.widgets" "$(plist_value "$widgets/Info.plist" CFBundleIdentifier)"
for key in CFBundleShortVersionString CFBundleVersion; do
  expect "widgets ${key}" "$(plist_value "$app/Info.plist" "$key")" "$(plist_value "$widgets/Info.plist" "$key")"
done
expect "non-exempt encryption" false "$(plist_value "$app/Info.plist" ITSAppUsesNonExemptEncryption)"
expect "privacy manifest tracking" false "$(plist_value "$app/PrivacyInfo.xcprivacy" NSPrivacyTracking)"
expect "HealthKit entitlement" true "$(plist_value "$entitlements/app.plist" com.apple.developer.healthkit)"
expect "shared workout links" applinks:steadyset.github.io \
  "$(plist_value "$entitlements/app.plist" com.apple.developer.associated-domains:0)"
expect "age range entitlement" true \
  "$(plist_value "$entitlements/app.plist" com.apple.developer.declared-age-range)"
# A normal link to a framework iOS 17 doesn't have would stop the app from launching there.
expect "age range framework links" weak \
  "$(otool -L "$app/SteadySet" | awk '/DeclaredAgeRange/ { print (/weak/ ? "weak" : "required") }')"
expect "app group" "$APP_GROUP" "$(plist_value "$entitlements/app.plist" com.apple.security.application-groups:0)"
expect "widgets app group" "$APP_GROUP" \
  "$(plist_value "$entitlements/widgets.plist" com.apple.security.application-groups:0)"
exit "$status"
