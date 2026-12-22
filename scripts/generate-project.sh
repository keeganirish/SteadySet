#!/usr/bin/env bash
# Generates the Xcode project on a CI runner with the pinned, checksum-verified XcodeGen
# (ADR 0003).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
source ci.env

tools="$(mktemp -d)"
trap 'rm -rf "$tools"' EXIT
curl -sSfL -o "$tools/xcodegen.zip" \
  "https://github.com/yonaskolb/XcodeGen/releases/download/${XCODEGEN_VERSION}/xcodegen.zip"
echo "${XCODEGEN_SHA256}  $tools/xcodegen.zip" | shasum -a 256 -c -
unzip -q "$tools/xcodegen.zip" -d "$tools"
"$tools/xcodegen/bin/xcodegen" generate --spec "$XCODE_SPEC"
