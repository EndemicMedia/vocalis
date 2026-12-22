#!/usr/bin/env bash
# Runs the V4-T10 golden eval harness offline and writes the deterministic
# baseline report.
#
# The harness is a hosted test in `ios/VocalisTests/GoldenEvalHarnessTests.swift`
# (A4-owned, per the V4-T10 ticket). It runs every V4-T07 golden fragment
# through prompt builder -> fake LLM -> parser -> ranker -> guardrails, replays
# the adversarial and malformed sets, and prints a Markdown baseline between
# two markers. This script extracts that report and gates the xcresult:
# zero failures and zero skipped tests, so skipped cases never count as
# passing. No real model, network or device is used.
#
# Usage:
#   scripts/e2e/run-v4-golden-eval.sh              # build and run
#   scripts/e2e/run-v4-golden-eval.sh --no-build   # reuse build/dd
#
# Outputs:
#   build/v4-golden-eval.log             full xcodebuild log
#   build/v4-golden-eval-baseline.md     extracted baseline report
#   build/golden-eval.xcresult           result bundle
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

NO_BUILD=0
for arg in "$@"; do
  case "$arg" in
    --no-build) NO_BUILD=1 ;;
    -h|--help)
      awk 'NR > 1 && /^set -euo pipefail$/ { exit } NR > 1 { print }' "${BASH_SOURCE[0]}"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

export PATH="/opt/homebrew/bin:$PATH"

LOG="build/v4-golden-eval.log"
REPORT="build/v4-golden-eval-baseline.md"
RESULT_BUNDLE="build/golden-eval.xcresult"

mkdir -p build
rm -rf -- "$RESULT_BUNDLE"
rm -f -- "$REPORT"
: > "$LOG"

UDID="$(bash scripts/ci/sim-setup.sh)"

if [ "$NO_BUILD" -eq 0 ]; then
  xcodegen generate --spec ios/project.yml 2>&1 | tee -a "$LOG"
  xcodebuild build-for-testing \
    -project ios/Vocalis.xcodeproj \
    -scheme Vocalis \
    -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath build/dd 2>&1 | tee -a "$LOG"
fi

set +e
xcodebuild test-without-building \
  -project ios/Vocalis.xcodeproj \
  -scheme Vocalis \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath build/dd \
  -only-testing:VocalisTests/GoldenEvalHarnessTests \
  -resultBundlePath "$RESULT_BUNDLE" 2>&1 | tee -a "$LOG"
status=${PIPESTATUS[0]}
set -e

if [ "$status" -ne 0 ]; then
  echo "Golden eval FAILED (exit $status). Log: $LOG" >&2
  exit "$status"
fi

if [ ! -d "$RESULT_BUNDLE" ]; then
  echo "Golden eval produced no result bundle at $RESULT_BUNDLE" >&2
  exit 1
fi

summary="$(xcrun xcresulttool get test-results summary --path "$RESULT_BUNDLE")"
python3 - "$summary" <<'PY'
import json
import sys

data = json.loads(sys.argv[1])
if data.get("result") != "Passed":
    raise SystemExit(f"xcresult result is {data.get('result')}, not Passed")
if int(data.get("passedTests", 0)) <= 0:
    raise SystemExit("xcresult has no passed tests")
if int(data.get("failedTests", 0)) != 0:
    raise SystemExit(f"xcresult has {data.get('failedTests')} failed tests")
if int(data.get("skippedTests", 0)) != 0:
    raise SystemExit(
        f"xcresult has {data.get('skippedTests')} skipped tests; "
        "skipped cases do not count as passing"
    )
PY

awk '/GOLDEN_EVAL_REPORT_BEGIN/{capture=1; next} /GOLDEN_EVAL_REPORT_END/{capture=0} capture' \
  "$LOG" > "$REPORT"

if [ ! -s "$REPORT" ]; then
  echo "Golden eval produced no report between markers. Log: $LOG" >&2
  exit 1
fi

echo "Golden eval passed. Baseline report: $REPORT"
