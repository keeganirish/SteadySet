#!/usr/bin/env bash
# Prints the UDID of an available iPhone simulator on the newest installed iOS runtime.
# Picked at run time because runner images change which device names exist.
set -euo pipefail
udid="$(xcrun simctl list devices available --json | jq -r '
  .devices
  | to_entries
  | map(select(.key | test("SimRuntime\\.iOS-")))
  | sort_by(.key | capture("iOS-(?<v>[0-9-]+)").v | split("-") | map(tonumber))
  | last.value
  | map(select(.name | startswith("iPhone")))
  | first.udid // empty')"
if [[ -z "$udid" ]]; then
  echo "No available iPhone simulator found." >&2
  exit 1
fi
echo "$udid"
