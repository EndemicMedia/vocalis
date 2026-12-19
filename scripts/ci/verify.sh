#!/usr/bin/env bash
# Autonomous verification entry point. Usage: verify.sh [L0] [L1] ... [L5]
# With no arguments, runs L0 and L1.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

LEVELS=("$@")
if [ "${#LEVELS[@]}" -eq 0 ]; then
  LEVELS=(L0 L1)
fi

level_l0() {
  python3 scripts/swarm/tickets.py validate
  if [ -f .swift-format ]; then
    xcrun swift-format lint --strict --recursive \
      ios/Packages/VocalisKit/Package.swift \
      ios/Packages/VocalisKit/Sources \
      ios/Packages/VocalisKit/Tests \
      ios/Vocalis \
      ios/VocalisTests \
      ios/VocalisUITests
  fi
  xcrun swift build --package-path ios/Packages/VocalisKit
  bash scripts/ci/check-deps.sh
  if [ -z "${BASE_BRANCH:-}" ]; then
    BRANCH="$(git branch --show-current 2>/dev/null || true)"
    if [[ "$BRANCH" =~ ^swarm/(V[0-9]+)- ]]; then
      VERSION="$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:upper:]' '[:lower:]')"
      BASE_BRANCH="integration/$VERSION"
    else
      BASE_BRANCH="integration/v0"
    fi
    if ! git rev-parse --verify "$BASE_BRANCH" >/dev/null 2>&1; then
      BASE_BRANCH="origin/$BASE_BRANCH"
    fi
  fi
  bash scripts/ci/check-ownership.sh "$BASE_BRANCH"
}

level_l1() {
  xcrun swift test --package-path ios/Packages/VocalisKit --skip RealModel
}

level_l2() {
  set +e
  grep -R -q "RealModel" ios/Packages/VocalisKit/Tests
  grep_status=$?
  set -e
  if [ "$grep_status" -eq 2 ]; then
    echo "L2: failed to search for RealModel tests" >&2
    return 1
  fi
  if [ "$grep_status" -eq 1 ]; then
    echo "L2: no RealModel tests present; skipping"
    return 0
  fi

  targets="$(grep -R -l "RealModel" ios/Packages/VocalisKit/Tests | sed 's#ios/Packages/VocalisKit/Tests/##' | cut -d/ -f1 | sort -u)"
  if [ -z "$targets" ]; then
    echo "L2: RealModel marker found but no test target identified" >&2
    return 1
  fi

  bash scripts/models/fetch.sh
  rm -rf build/dd-l2 build/l2.xcresult
  args=()
  for target in $targets; do
    args+=("-only-testing:$target")
  done
  (
    cd ios/Packages/VocalisKit
    xcodebuild test \
      -scheme VocalisKit-Package \
      -destination 'platform=macOS' \
      -derivedDataPath ../../../build/dd-l2 \
      -resultBundlePath ../../../build/l2.xcresult \
      "${args[@]}"
  )
  if [ -d build/l2.xcresult ]; then
    summary="$(xcrun xcresulttool get test-results summary --path build/l2.xcresult || true)"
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
    if ! xcrun xcresulttool get test-results tests --path build/l2.xcresult | grep -q 'RealModel'; then
      echo "L2: no RealModel test executed" >&2
      return 1
    fi
  else
    return 1
  fi
}

level_l3() {
  UDID="$(bash scripts/ci/sim-setup.sh)"
  xcodegen generate --spec ios/project.yml
  rm -rf build/unit.xcresult
  xcodebuild build-for-testing \
    -project ios/Vocalis.xcodeproj \
    -scheme Vocalis \
    -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath build/dd
  set +e
  xcodebuild test-without-building \
    -project ios/Vocalis.xcodeproj \
    -scheme Vocalis \
    -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath build/dd \
    -only-testing:VocalisTests \
    -resultBundlePath build/unit.xcresult
  status=$?
  set -e
  if [ -d build/unit.xcresult ]; then
    summary="$(xcrun xcresulttool get test-results summary --path build/unit.xcresult || true)"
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
  else
    return 1
  fi
  return "$status"
}

level_l4() {
  bash scripts/ci/run-e2e.sh
}

level_l5() {
  UDID="$(bash scripts/ci/sim-setup.sh)"
  xcodegen generate --spec ios/project.yml
  xcodebuild build-for-testing \
    -project ios/Vocalis.xcodeproj \
    -scheme Vocalis \
    -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath build/dd
  rm -rf build/l5.xcresult
  set +e
  xcodebuild test-without-building \
    -project ios/Vocalis.xcodeproj \
    -scheme Vocalis \
    -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath build/dd \
    -only-testing:VocalisUITests/AccessibilitySmokeTests \
    -resultBundlePath build/l5.xcresult
  status=$?
  set -e
  if [ -d build/l5.xcresult ]; then
    summary="$(xcrun xcresulttool get test-results summary --path build/l5.xcresult || true)"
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
    xcrun simctl io "$UDID" screenshot build/l5-accessibility.png >/dev/null 2>&1 || true
  else
    return 1
  fi
  return "$status"
}

for level in "${LEVELS[@]}"; do
  case "$level" in
    L0) level_l0 ;;
    L1) level_l1 ;;
    L2) level_l2 ;;
    L3) level_l3 ;;
    L4) level_l4 ;;
    L5) level_l5 ;;
    *) echo "unknown level: $level" >&2; exit 2 ;;
  esac
done

echo "verify.sh: all requested levels passed"
