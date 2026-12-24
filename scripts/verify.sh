#!/usr/bin/env bash
# Runs the same quality gates as CI, locally. Configure the scheme in ci.env.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
source ci.env

swift format lint --strict --recursive --configuration .swift-format App Packages
swiftlint lint --quiet
scripts/check-rls.sh
scripts/test-check-coverage.sh
scripts/test-packages.sh

if [[ ! -f "$XCODE_SPEC" ]]; then
  exit 0
fi
xcodegen generate --spec "$XCODE_SPEC"

readonly RESULT=build/verify.xcresult
rm -rf "$RESULT"
xcodebuild test \
  -project "$XCODE_PROJECT" -scheme "$XCODE_SCHEME" \
  -destination "id=$(scripts/simulator-udid.sh)" \
  -enableCodeCoverage YES -resultBundlePath "$RESULT" \
  SWIFT_TREAT_WARNINGS_AS_ERRORS=YES GCC_TREAT_WARNINGS_AS_ERRORS=YES
scripts/check-coverage.sh "$RESULT"
