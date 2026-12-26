#!/usr/bin/env bash
# Autonomous verification entry point. Usage: verify.sh [L0] [L1] ... [L5]
# With no arguments, runs L0 and L1.
#
# V2 notes (wiring ticket V2-T02): the L0-L5 ladder above is also the V2 gate.
# L0/L1 cover the frozen V2 repository contracts (V2-T01) and their fakes;
# L3 covers the app-target composition root wiring those contracts in
# (V2-T02), real repositories in V2-T04, and the hosted VocalisTests suite.
# L4/L5 still dispatch to the V1 runner (scripts/e2e/run-v1-e2e.sh, E2E-00/
# E2E-01 + accessibility smoke) and must stay green unchanged through V2;
# the V2 runner for E2E-02/E2E-02b lands with V2-T11 (A4-owned scripts/e2e/)
# and plugs into level_l4/level_l5 then, without retiring the V1 IDs.
# V2 branch integration order (merge into main in this sequence):
#   V2-T01 contracts freeze -> V2-T02 wiring/CI -> V2-T03 schema ->
#   V2-T04 repositories -> V2-T05 seed -> V2-T06 history ->
#   V2-T07 data protection -> V2-T08/V2-T09 UI -> V2-T10/V2-T11 tests ->
#   V2-T12 gate (tag v0.2.0-data). Only A0 edits this file and
#   ios/project.yml / Package.swift; other agents never edit project files.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

LEVELS=("$@")
if [ "${#LEVELS[@]}" -eq 0 ]; then
  LEVELS=(L0 L1)
fi

level_l0() {
  python3 scripts/swarm/tickets.py validate
  bash ios/scripts/check-toolchain.sh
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
    BASE_BRANCH="main"
    if ! git rev-parse --verify "$BASE_BRANCH" >/dev/null 2>&1; then
      BASE_BRANCH="origin/$BASE_BRANCH"
    fi
  fi
  bash scripts/ci/check-ownership.sh "$BASE_BRANCH"
}

# SwiftData resolves entities by name process-wide. A test that writes rows with
# the classes of an older schema (VocalisSchemaV1, or the VocalisSchemaV2 history
# row) aborts (NSUnknownKeyException, signal 6) when containers of the current
# schema are live in the same process, so each one runs in its own process.
LEGACY_V1_STORE_TEST="v1StoreMigratesToCurrentKeepingEveryRowAndDefaultingNewFields"
LEGACY_V2_STORE_TEST="v2StoreMigratesToV3KeepingHistoryAsSinglePhrases"

# A wall-clock latency budget on the main actor. In the shared run, other suites
# held the main actor for tens of seconds on the CI runner (17.9 s measured
# against a 0.3 s budget), so it is measured in its own process.
LATENCY_TEST="speakToSpeakingStateMeetsStartLatencyBudgetOnHost"

run_isolated() {
  local name="$1" log="build/l1-$1.log"
  xcrun swift test --package-path ios/Packages/VocalisKit \
    --filter "$name" 2>&1 | tee "$log"
  # A filter that matches nothing exits 0, so require the pass line.
  if ! grep -q "Test $name() passed" "$log"; then
    echo "L1: isolated test $name did not run" >&2
    return 1
  fi
}

level_l1() {
  local status=0
  xcrun swift test --package-path ios/Packages/VocalisKit \
    --skip RealModel --skip "$LEGACY_V1_STORE_TEST" \
    --skip "$LEGACY_V2_STORE_TEST" --skip "$LATENCY_TEST" || status=$?
  mkdir -p build
  # The isolated tests run even when the shared run failed.
  run_isolated "$LEGACY_V1_STORE_TEST" || status=1
  run_isolated "$LEGACY_V2_STORE_TEST" || status=1
  run_isolated "$LATENCY_TEST" || status=1
  return "$status"
}

level_l2() {
  set +e
  rg -q "RealModel" ios/Packages/VocalisKit/Tests
  grep_status=$?
  set -e
  if [ "$grep_status" -eq 2 ]; then
    echo "L2: failed to search for RealModel tests" >&2
    return 1
  fi
  if [ "$grep_status" -eq 1 ]; then
    echo "L2: no RealModel tests present; nothing real ran" >&2
    return 3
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
  if [ -x scripts/e2e/run-v2-e2e.sh ]; then
    bash scripts/e2e/run-v2-e2e.sh --all
  else
    bash scripts/e2e/run-v1-e2e.sh --e2e-only
  fi
}

level_l5() {
  bash scripts/ci/audit-logs.sh
  bash scripts/ci/audit-network.sh
  bash scripts/e2e/run-v1-e2e.sh --accessibility-only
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
