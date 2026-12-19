#!/usr/bin/env bash
# Creates or reuses the dedicated headless iPad simulator and prints its UDID.
set -euo pipefail

LOCK_DIR="${TMPDIR:-/tmp}/vocalis-sim.lock"
while ! mkdir "$LOCK_DIR" 2>/dev/null; do
  sleep 1
done
trap 'rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT

NAME="${VOCALIS_SIM_NAME:-Vocalis CI iPad}"
TYPE="${VOCALIS_SIM_TYPE:-com.apple.CoreSimulator.SimDeviceType.iPad-Pro-11-inch-M4-16GB}"
RUNTIME="${VOCALIS_SIM_RUNTIME:-com.apple.CoreSimulator.SimRuntime.iOS-26-4}"

EXISTING="$(xcrun simctl list devices -j | python3 -c \
  'import json,sys
name=sys.argv[1]; wanted_type=sys.argv[2]; wanted_runtime=sys.argv[3]
data=json.load(sys.stdin)
for runtime, devices in data["devices"].items():
    for device in devices:
        if device["name"] == name and device["isAvailable"]:
            device_type = device.get("deviceTypeIdentifier")
            if device_type != wanted_type:
                print("mismatched device type: " + str(device_type), file=sys.stderr)
                raise SystemExit(2)
            if runtime != wanted_runtime:
                print("mismatched runtime: " + str(runtime), file=sys.stderr)
                raise SystemExit(2)
            print(device["udid"]); raise SystemExit
' "$NAME" "$TYPE" "$RUNTIME")" || {
  status=$?
  if [ "$status" -eq 2 ]; then
    echo "existing simulator '$NAME' does not match requested type/runtime; delete or rename it" >&2
    exit 2
  fi
  exit "$status"
}

if [ -z "$EXISTING" ]; then
  UDID="$(xcrun simctl create "$NAME" "$TYPE" "$RUNTIME")"
else
  UDID="$EXISTING"
fi

xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
xcrun simctl erase "$UDID" >&2
xcrun simctl bootstatus "$UDID" -b >&2

echo "$UDID"
