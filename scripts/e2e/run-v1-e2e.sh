#!/usr/bin/env bash
# Runs the V1 E2E suite (E2E-00 launch, E2E-01 navigation + orientation smoke)
# on the pinned headless iPad simulator and reports results by test ID with logs.
#
# Usage:
#   scripts/e2e/run-v1-e2e.sh [--all] [--no-build]
#
# Options:
#   --all       Run every test class in VocalisUITests (default: E2E-00 + E2E-01)
#   --no-build  Skip xcodegen and build-for-testing (reuses build/dd)
#
# Environment:
#   VOCALIS_E2E_RESULT_BUNDLE  Override .xcresult output path (default: build/e2e-v1.xcresult;
#                              must end in .xcresult and resolve under build/ or a temp dir)
#   VOCALIS_E2E_LOG            Override raw xcodebuild log path (default: build/e2e-v1.log)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

RUN_ALL=0
NO_BUILD=0
for arg in "$@"; do
  case "$arg" in
    --all) RUN_ALL=1 ;;
    --no-build) NO_BUILD=1 ;;
    -h|--help)
      sed -n '2,16p' "${BASH_SOURCE[0]}"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

RESULT_BUNDLE="${VOCALIS_E2E_RESULT_BUNDLE:-build/e2e-v1.xcresult}"
LOG_PATH="${VOCALIS_E2E_LOG:-build/e2e-v1.log}"
DERIVED_DATA="${VOCALIS_DERIVED_DATA:-build/dd}"

# Validate VOCALIS_E2E_RESULT_BUNDLE before any deletion so an override cannot
# direct `rm -rf` at an arbitrary path.
RESULT_BUNDLE="$(python3 - "$ROOT" "$RESULT_BUNDLE" <<'PY'
import os
import sys
import tempfile

root = os.path.realpath(sys.argv[1])
raw = sys.argv[2].strip()
if not raw:
    print("VOCALIS_E2E_RESULT_BUNDLE must not be empty", file=sys.stderr)
    raise SystemExit(2)

resolved = os.path.realpath(raw if os.path.isabs(raw) else os.path.join(root, raw))
name = os.path.basename(resolved)
if not name.endswith(".xcresult") or name == ".xcresult":
    print(f"VOCALIS_E2E_RESULT_BUNDLE must end with .xcresult: {raw}", file=sys.stderr)
    raise SystemExit(2)

allowed_roots = {
    os.path.realpath(os.path.join(root, "build")),
    os.path.realpath(tempfile.gettempdir()),
    os.path.realpath("/tmp"),
}
tmpdir_env = os.environ.get("TMPDIR")
if tmpdir_env:
    allowed_roots.add(os.path.realpath(tmpdir_env))

def is_under(path, base):
    try:
        return os.path.commonpath([path, base]) == base and path != base
    except ValueError:
        return False

if not any(is_under(resolved, base) for base in allowed_roots):
    print(
        f"VOCALIS_E2E_RESULT_BUNDLE must resolve inside build/ or a temp directory: {resolved}",
        file=sys.stderr,
    )
    raise SystemExit(2)

print(resolved)
PY
)"

mkdir -p "$(dirname "$RESULT_BUNDLE")" "$(dirname "$LOG_PATH")"

UDID="$(bash scripts/ci/sim-setup.sh)"
echo "E2E simulator UDID: $UDID"

if [ "$NO_BUILD" -eq 0 ]; then
  xcodegen generate --spec ios/project.yml
  set +e
  if command -v xcbeautify >/dev/null 2>&1; then
    xcodebuild build-for-testing \
      -project ios/Vocalis.xcodeproj \
      -scheme Vocalis \
      -destination "platform=iOS Simulator,id=$UDID" \
      -derivedDataPath "$DERIVED_DATA" 2>&1 | tee "$LOG_PATH" | xcbeautify
    build_status=${PIPESTATUS[0]}
  else
    xcodebuild build-for-testing \
      -project ios/Vocalis.xcodeproj \
      -scheme Vocalis \
      -destination "platform=iOS Simulator,id=$UDID" \
      -derivedDataPath "$DERIVED_DATA" 2>&1 | tee "$LOG_PATH"
    build_status=${PIPESTATUS[0]}
  fi
  set -e
  if [ "$build_status" -ne 0 ]; then
    echo "E2E build-for-testing failed (exit $build_status). Log: $LOG_PATH" >&2
    exit "$build_status"
  fi
fi

rm -rf -- "$RESULT_BUNDLE"

ONLY_TESTING=()
if [ "$RUN_ALL" -eq 1 ]; then
  ONLY_TESTING+=("-only-testing:VocalisUITests")
else
  ONLY_TESTING+=(
    "-only-testing:VocalisUITests/E2E00LaunchTests"
    "-only-testing:VocalisUITests/E2E00TestModeLaunchTests"
    "-only-testing:VocalisUITests/E2E01NavigationTests"
  )
fi

set +e
xcodebuild test-without-building \
  -project ios/Vocalis.xcodeproj \
  -scheme Vocalis \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath "$DERIVED_DATA" \
  "${ONLY_TESTING[@]}" \
  -resultBundlePath "$RESULT_BUNDLE" 2>&1 | tee -a "$LOG_PATH"
test_status=${PIPESTATUS[0]}
set -e

if [ ! -d "$RESULT_BUNDLE" ]; then
  echo "E2E failed: missing result bundle at $RESULT_BUNDLE. Log: $LOG_PATH" >&2
  exit 1
fi

summary_json="$(xcrun xcresulttool get test-results summary --path "$RESULT_BUNDLE")"
tests_json="$(xcrun xcresulttool get test-results tests --path "$RESULT_BUNDLE")"

python3 - "$summary_json" "$tests_json" "$RESULT_BUNDLE" "$LOG_PATH" <<'PY'
import json
import sys

summary = json.loads(sys.argv[1])
tests_doc = json.loads(sys.argv[2])
bundle_path = sys.argv[3]
log_path = sys.argv[4]

cases = []

def normalize_id(suite, name):
    clean_name = name[:-2] if name.endswith("()") else name
    return f"{suite}/{clean_name}" if suite else clean_name

def walk(node, ancestors):
    node_type = node.get("nodeType", "")
    name = node.get("name", "")
    if node_type == "Test Case":
        suite = ancestors[-1] if ancestors else ""
        cases.append({
            "suite": suite,
            "name": name,
            "id": f"{suite}/{name}" if suite else name,
            "normalized_id": normalize_id(suite, name),
            "result": node.get("result", "Unknown"),
            "duration": node.get("duration", ""),
            "details": [
                child.get("name", "")
                for child in node.get("children", [])
                if child.get("nodeType") == "Failure Message"
            ],
        })
        return
    next_ancestors = ancestors + ([name] if node_type == "Test Suite" else [])
    for child in node.get("children", []):
        walk(child, next_ancestors)

for root in tests_doc.get("testNodes", []):
    walk(root, [])

def e2e_label(suite):
    if suite.startswith("E2E00"):
        return "E2E-00"
    if suite.startswith("E2E01"):
        return "E2E-01"
    if suite == "AccessibilitySmokeTests":
        return "L5-AX"
    return suite

print("=== Vocalis V1 E2E Report ===")
for case in cases:
    tag = e2e_label(case["suite"])
    dur = f" ({case['duration']})" if case["duration"] else ""
    print(f"  [{case['result']}] {tag} {case['id']}{dur}")
    for detail in case["details"]:
        print(f"      Failure: {detail}")

passed = int(summary.get("passedTests", 0))
failed = int(summary.get("failedTests", 0))
skipped = int(summary.get("skippedTests", 0))
overall = summary.get("result", "Unknown")
print(f"Summary: result={overall} passed={passed} failed={failed} skipped={skipped}")
print(f"Artifacts: xcresult={bundle_path} log={log_path}")

required_test_ids = [
    "E2E00LaunchTests/testLaunchShowsVocalisPlaceholder",
    "E2E00LaunchTests/testColdLaunchToShellInTestModeWithinBudget",
    "E2E00TestModeLaunchTests/testLaunchArgumentShowsTestModeMarker",
    "E2E00TestModeLaunchTests/testLaunchEnvironmentShowsTestModeMarker",
    "E2E00TestModeLaunchTests/testLaunchWithoutFlagsHasNoTestModeMarker",
    "E2E01NavigationTests/testNavigateAllTopLevelDestinationsAndReturnHome",
    "E2E01NavigationTests/testOrientationSmokeMidFlowPortraitLandscapePortrait",
]

results_by_id = {}
for case in cases:
    results_by_id.setdefault(case["normalized_id"], []).append(case["result"])

missing_ids = [tid for tid in required_test_ids if tid not in results_by_id]
non_passing_required = [
    f"{tid} ({','.join(results_by_id[tid])})"
    for tid in required_test_ids
    if tid in results_by_id and not all(r == "Passed" for r in results_by_id[tid])
]

errors = []
if missing_ids:
    errors.append(f"Required E2E test IDs did not run: {', '.join(missing_ids)}")
if non_passing_required:
    errors.append(f"Required E2E test IDs did not pass: {', '.join(non_passing_required)}")
if passed <= 0:
    errors.append("No tests passed")
if failed != 0:
    failed_ids = [case["id"] for case in cases if case["result"] != "Passed"]
    errors.append(f"Failed tests ({failed}): {', '.join(failed_ids)}")
if skipped != 0:
    skipped_ids = [case["id"] for case in cases if case["result"] == "Skipped"]
    errors.append(
        f"Skipped/disabled tests do not count toward the gate ({skipped}): {', '.join(skipped_ids)}"
    )
if overall != "Passed":
    errors.append(f"Overall xcresult status is {overall}")

if errors:
    print("E2E GATE FAILED:", file=sys.stderr)
    for err in errors:
        print(f"  - {err}", file=sys.stderr)
    print(f"Inspect full log at: {log_path}", file=sys.stderr)
    raise SystemExit(1)
PY

exit "$test_status"
