#!/usr/bin/env bash
set -euo pipefail

LOCK_DIR="${TMPDIR:-/tmp}/vocalis-sim.lock"
while ! mkdir "$LOCK_DIR" 2>/dev/null; do
  sleep 1
done
trap 'rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

UDID="$(bash scripts/ci/sim-setup.sh)"
echo "Using simulator UDID: $UDID"

xcodegen generate --spec ios/project.yml
rm -rf build/e2e.xcresult

set +e
xcodebuild build-for-testing \
  -project ios/Vocalis.xcodeproj \
  -scheme Vocalis \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath build/dd | xcbeautify
build_status=${PIPESTATUS[0]}
set -e
if [ "$build_status" -ne 0 ]; then
  echo "build-for-testing failed with exit $build_status" >&2
  exit "$build_status"
fi

set +e
xcodebuild test-without-building \
  -project ios/Vocalis.xcodeproj \
  -scheme Vocalis \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath build/dd \
  -only-testing:VocalisUITests \
  -resultBundlePath build/e2e.xcresult
test_status=$?
set -e

if [ -d build/e2e.xcresult ]; then
  summary="$(xcrun xcresulttool get test-results summary --path build/e2e.xcresult || true)"
  printf '%s\n' "$summary"
  python3 - "$summary" <<'PY'
import json, sys
try:
    data = json.loads(sys.argv[1])
except Exception:
    raise SystemExit("invalid xcresult summary")
if data.get("result") != "Passed":
    raise SystemExit("xcresult result is not Passed")
if int(data.get("passedTests", 0)) <= 0:
    raise SystemExit("xcresult has no passed tests")
if int(data.get("failedTests", 0)) != 0:
    raise SystemExit("xcresult has failed tests")
if int(data.get("skippedTests", 0)) != 0:
    raise SystemExit("xcresult has skipped tests")
PY
  if ! xcrun xcresulttool get test-results tests --path build/e2e.xcresult | grep -q 'E2E00LaunchTests'; then
    echo "E2E-00 (E2E00LaunchTests) did not run" >&2
    exit 1
  fi
else
  exit 1
fi

exit "$test_status"
