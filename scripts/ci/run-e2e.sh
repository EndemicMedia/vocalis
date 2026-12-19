#!/usr/bin/env bash
set -euo pipefail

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
  -resultBundlePath build/e2e.xcresult \
  -retry-tests-on-failure \
  -test-iterations 2
test_status=$?
set -e

if [ -f build/e2e.xcresult ]; then
  xcrun xcresulttool get test-results summary --path build/e2e.xcresult || true
fi

exit "$test_status"
