#!/usr/bin/env bash
# Runs the V2 UI E2E suites (E2E-02, E2E-02b) on the pinned headless iPad
# simulator, optionally together with the V1 suites, and audits the run for
# offline/no-network behavior and log content. Writes readable report + log +
# xcresult artifacts and enforces mandatory test IDs with zero failures and
# zero skipped tests.
#
# Usage:
#   scripts/e2e/run-v2-e2e.sh [--all | --v2-only] [--no-build]
#
# Options:
#   --all      Run every test class in VocalisUITests and enforce the V1
#              E2E-00/E2E-01/L5-AX IDs plus the V2 E2E-02/E2E-02b IDs (default)
#   --v2-only  Run E2E02PhraseBankTests and E2E02bHistoryTests only
#   --no-build Skip xcodegen and build-for-testing (reuses build/dd)
#
# Audits (always run after the tests):
#   - Static no-network scan of app + package sources, Info.plist and
#     entitlements/project settings.
#   - Runtime network-subsystem scan of the app's unified log for this run.
#   - Log-content audit: no phrase/history text typed or seeded by the E2E
#     tests appears in the app log.
#   - History-off store audit: the persisted UI-test store holds no utterance
#     text and keeps the history switch off.
#
# Environment:
#   VOCALIS_E2E_RESULT_BUNDLE   Override .xcresult path (under build/ or temp)
#   VOCALIS_E2E_LOG            Override raw xcodebuild log path
#   VOCALIS_E2E_REPORT         Override readable report path
#   VOCALIS_E2E_APP_LOG        Override captured app log path
#   VOCALIS_E2E_AUDIT_REPORT   Override audit report path
#   VOCALIS_DERIVED_DATA       Override derived data path (default: build/dd)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

MODE="all"
MODE_SET=0
NO_BUILD=0
for arg in "$@"; do
  case "$arg" in
    --all)
      if [ "$MODE_SET" -eq 1 ] && [ "$MODE" != "all" ]; then
        echo "Conflicting mode options: cannot combine --all with --$MODE" >&2
        exit 2
      fi
      MODE="all"
      MODE_SET=1
      ;;
    --v2-only)
      if [ "$MODE_SET" -eq 1 ] && [ "$MODE" != "v2-only" ]; then
        echo "Conflicting mode options: cannot combine --v2-only with --$MODE" >&2
        exit 2
      fi
      MODE="v2-only"
      MODE_SET=1
      ;;
    --no-build) NO_BUILD=1 ;;
    -h|--help)
      sed -n '2,37p' "${BASH_SOURCE[0]}"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

DEFAULT_BUNDLE="build/e2e-v2.xcresult"
DEFAULT_LOG="build/e2e-v2.log"
DEFAULT_REPORT="build/e2e-v2-report.txt"
DEFAULT_APP_LOG="build/e2e-v2-app-log.txt"
DEFAULT_AUDIT_REPORT="build/e2e-v2-audit.txt"

RESULT_BUNDLE="${VOCALIS_E2E_RESULT_BUNDLE:-$DEFAULT_BUNDLE}"
LOG_PATH="${VOCALIS_E2E_LOG:-$DEFAULT_LOG}"
REPORT_PATH="${VOCALIS_E2E_REPORT:-$DEFAULT_REPORT}"
APP_LOG_PATH="${VOCALIS_E2E_APP_LOG:-$DEFAULT_APP_LOG}"
AUDIT_REPORT_PATH="${VOCALIS_E2E_AUDIT_REPORT:-$DEFAULT_AUDIT_REPORT}"
DERIVED_DATA="${VOCALIS_DERIVED_DATA:-build/dd}"

validate_output_path() {
  local var_name="$1"
  local raw_value="$2"
  local required_suffix="${3:-}"
  python3 - "$ROOT" "$var_name" "$raw_value" "$required_suffix" <<'PY'
import os
import sys
import tempfile

root = os.path.realpath(sys.argv[1])
var_name = sys.argv[2]
raw = sys.argv[3].strip()
suffix = sys.argv[4]

if not raw:
    print(f"{var_name} must not be empty", file=sys.stderr)
    raise SystemExit(2)

resolved = os.path.realpath(raw if os.path.isabs(raw) else os.path.join(root, raw))
name = os.path.basename(resolved)
if suffix and (not name.endswith(suffix) or name == suffix):
    print(f"{var_name} must end with {suffix}: {raw}", file=sys.stderr)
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
        f"{var_name} must resolve inside build/ or a temp directory: {resolved}",
        file=sys.stderr,
    )
    raise SystemExit(2)

print(resolved)
PY
}

RESULT_BUNDLE="$(validate_output_path VOCALIS_E2E_RESULT_BUNDLE "$RESULT_BUNDLE" ".xcresult")"
LOG_PATH="$(validate_output_path VOCALIS_E2E_LOG "$LOG_PATH" "")"
REPORT_PATH="$(validate_output_path VOCALIS_E2E_REPORT "$REPORT_PATH" "")"
APP_LOG_PATH="$(validate_output_path VOCALIS_E2E_APP_LOG "$APP_LOG_PATH" "")"
AUDIT_REPORT_PATH="$(validate_output_path VOCALIS_E2E_AUDIT_REPORT "$AUDIT_REPORT_PATH" "")"

REPORT_FINALIZED=0
CURRENT_STEP="initialization"

write_failure_report() {
  local reason="$1"
  local runner_exit="${2:-1}"
  cat > "$REPORT_PATH" <<EOF
=== Vocalis V2 UI & Offline Report (mode=$MODE) ===
Summary: xcresult=Failed passed=0 failed=0 skipped=0 runtimeWarnings=0 runnerExit=$runner_exit
Gate: FAILED
Gate Failures:
  - $reason
Artifacts: xcresult=$RESULT_BUNDLE log=$LOG_PATH appLog=$APP_LOG_PATH audit=$AUDIT_REPORT_PATH report=$REPORT_PATH
EOF
}

on_exit() {
  local rc=$?
  if [ "$REPORT_FINALIZED" -eq 0 ] && [ "$rc" -ne 0 ]; then
    write_failure_report "Runner aborted during $CURRENT_STEP (exit $rc)" "$rc"
  fi
}
trap on_exit EXIT

write_failure_report "Run in progress (did not complete)" "1"
mkdir -p "$(dirname "$RESULT_BUNDLE")" "$(dirname "$LOG_PATH")" \
  "$(dirname "$REPORT_PATH")" "$(dirname "$APP_LOG_PATH")" "$(dirname "$AUDIT_REPORT_PATH")"
rm -rf -- "$RESULT_BUNDLE"
: > "$LOG_PATH"
: > "$APP_LOG_PATH"
: > "$AUDIT_REPORT_PATH"
write_failure_report "Run in progress (did not complete)" "1"

CURRENT_STEP="simulator setup (scripts/ci/sim-setup.sh)"
UDID="$(bash scripts/ci/sim-setup.sh)"
echo "V2 runner (mode=$MODE) simulator UDID: $UDID"

if [ "$NO_BUILD" -eq 0 ]; then
  CURRENT_STEP="xcodegen generate"
  xcodegen generate --spec ios/project.yml
  CURRENT_STEP="xcodebuild build-for-testing"
  set +e
  if command -v xcbeautify >/dev/null 2>&1; then
    xcodebuild build-for-testing \
      -project ios/Vocalis.xcodeproj \
      -scheme Vocalis \
      -destination "platform=iOS Simulator,id=$UDID" \
      -derivedDataPath "$DERIVED_DATA" 2>&1 | tee -a "$LOG_PATH" | xcbeautify
    build_status=${PIPESTATUS[0]}
  else
    xcodebuild build-for-testing \
      -project ios/Vocalis.xcodeproj \
      -scheme Vocalis \
      -destination "platform=iOS Simulator,id=$UDID" \
      -derivedDataPath "$DERIVED_DATA" 2>&1 | tee -a "$LOG_PATH"
    build_status=${PIPESTATUS[0]}
  fi
  set -e
  if [ "$build_status" -ne 0 ]; then
    write_failure_report "xcodebuild build-for-testing failed (exit $build_status)" "$build_status"
    REPORT_FINALIZED=1
    echo "V2 build-for-testing failed (exit $build_status). Log: $LOG_PATH Report: $REPORT_PATH" >&2
    exit "$build_status"
  fi
fi

rm -rf -- "$RESULT_BUNDLE"

ONLY_TESTING=()
case "$MODE" in
  all)
    ONLY_TESTING+=("-only-testing:VocalisUITests")
    ;;
  v2-only)
    ONLY_TESTING+=(
      "-only-testing:VocalisUITests/E2E02PhraseBankTests"
      "-only-testing:VocalisUITests/E2E02bHistoryTests"
    )
    ;;
esac

CURRENT_STEP="simulator warm-up"
bash scripts/ci/sim-warmup.sh "$UDID" "$DERIVED_DATA"

START_DATE="$(date '+%Y-%m-%d %H:%M:%S')"

CURRENT_STEP="xcodebuild test-without-building"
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

# MARK: offline, log and store audits

AUDIT_ERRORS=()
audit_error() {
  AUDIT_ERRORS+=("$1")
}

CURRENT_STEP="app log capture"
if ! xcrun simctl spawn "$UDID" log show --start "$START_DATE" --info --debug \
  --predicate 'process == "Vocalis"' --style compact > "$APP_LOG_PATH" 2>>"$LOG_PATH"; then
  audit_error "app log capture failed (xcrun simctl spawn $UDID log show)"
fi

CURRENT_STEP="static no-network audit"
STATIC_HITS="$(
  rg -n 'URLSession|URLRequest|NSURLConnection|NWConnection|NWPathMonitor|import Network|CFNetwork|WKWebView|WebSocket' \
    ios/Vocalis ios/Packages/VocalisKit/Sources 2>/dev/null || true
)"
if [ -n "$STATIC_HITS" ]; then
  audit_error "network API used in app or package sources: $STATIC_HITS"
fi
if plutil -p ios/Vocalis/Resources/Info.plist 2>/dev/null \
  | grep -Eq 'NSAppTransportSecurity|NSLocalNetworkUsageDescription|NSAllowsArbitraryLoads'; then
  audit_error "network-related Info.plist keys found"
fi
ENTITLEMENT_HITS="$(
  rg -n 'com\.apple\.developer\.networking|aps-environment' \
    ios/project.yml ios --glob '*.entitlements' 2>/dev/null || true
)"
if [ -n "$ENTITLEMENT_HITS" ]; then
  audit_error "network or push entitlement configured: $ENTITLEMENT_HITS"
fi

CURRENT_STEP="runtime network audit"
if [ -s "$APP_LOG_PATH" ]; then
  # `nw_activity` tracing is XPC bookkeeping, not a network connection, so
  # only connection/session markers count as network activity here.
  NETWORK_LINES="$(
    grep -Ei 'NSURLSession|URLSession|CFNetwork|nw_connection|nw_socket|nw_endpoint|nw_listener|WebSocket' \
      "$APP_LOG_PATH" || true
  )"
  if [ -n "$NETWORK_LINES" ]; then
    audit_error "network subsystem activity logged during the run: $(printf '%s' "$NETWORK_LINES" | head -5)"
  fi
else
  audit_error "app log is empty; runtime no-network and content audits cannot run"
fi

CURRENT_STEP="log content audit"
# NFR-023 covers the app's own logging. XCTest's accessibility-snapshot debug
# lines (com.apple.dt.xctest) quote element labels by design, so the content
# audit reads only the app subsystem `com.vocalis.app`.
APP_LOG_LINES="$(grep -F '[com.vocalis.app' "$APP_LOG_PATH" || true)"
CONTENT_MARKERS=(
  "E2E phrase alpha"
  "E2E phrase persist"
  "E2E history agua, por favor."
  "E2E history repeat please."
)
for marker in "${CONTENT_MARKERS[@]}"; do
  if printf '%s\n' "$APP_LOG_LINES" | grep -Fq -- "$marker"; then
    audit_error "user content leaked into app logging: $marker"
  fi
done

CURRENT_STEP="history-off store audit"
CONTAINER="$(xcrun simctl get_app_container "$UDID" com.vocalis.app data 2>/dev/null || true)"
STORE_DIR="$CONTAINER/Library/Application Support/VocalisUITestStores/e2e02b-history-off"
if [ -z "$CONTAINER" ] || [ ! -d "$STORE_DIR" ]; then
  audit_error "history-off UI-test store not found under the app container"
else
  if [ ! -f "$STORE_DIR/history.json" ] || [ ! -f "$STORE_DIR/settings.json" ]; then
    audit_error "history-off UI-test store is missing history.json or settings.json"
  else
    if grep -Fq "E2E history" "$STORE_DIR/history.json"; then
      audit_error "history-off store still contains utterance text"
    fi
    if ! python3 - "$STORE_DIR/history.json" "$STORE_DIR/settings.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    history = json.load(handle)
with open(sys.argv[2], encoding="utf-8") as handle:
    settings = json.load(handle)
if history:
    raise SystemExit(f"history-off store still holds {len(history)} entries")
if settings.get("isHistoryEnabled") is not False:
    raise SystemExit("history switch did not persist as off")
PY
    then
      audit_error "history-off store violates the no-text/off guarantee"
    fi
  fi
fi

{
  echo "=== Vocalis V2 offline & log audit (mode=$MODE) ==="
  echo "simulator=$UDID appLog=$APP_LOG_PATH"
  echo "staticNoNetwork=$( [ -n "$STATIC_HITS" ] && echo FAIL || echo PASS )"
  echo "runtimeNetwork=$( [ -n "${NETWORK_LINES:-}" ] && echo FAIL || echo PASS )"
  echo "audits=$( [ "${#AUDIT_ERRORS[@]}" -eq 0 ] && echo PASS || echo FAIL )"
  if [ "${#AUDIT_ERRORS[@]}" -ne 0 ]; then
    echo "Audit Failures:"
    for err in "${AUDIT_ERRORS[@]}"; do
      echo "  - $err"
    done
  fi
} > "$AUDIT_REPORT_PATH"

if [ ! -d "$RESULT_BUNDLE" ]; then
  write_failure_report "Missing result bundle at $RESULT_BUNDLE (xcodebuild exit $test_status)" "${test_status:-1}"
  REPORT_FINALIZED=1
  echo "V2 suite failed: missing result bundle at $RESULT_BUNDLE. Log: $LOG_PATH Report: $REPORT_PATH" >&2
  exit 1
fi

CURRENT_STEP="xcresulttool extraction"
summary_json="$(xcrun xcresulttool get test-results summary --path "$RESULT_BUNDLE")"
tests_json="$(xcrun xcresulttool get test-results tests --path "$RESULT_BUNDLE")"

CURRENT_STEP="gate evaluation"
AUDIT_ERRORS_JOINED="$(printf '%s\n' "${AUDIT_ERRORS[@]:-}")"
set +e
python3 - "$MODE" "$summary_json" "$tests_json" "$RESULT_BUNDLE" "$LOG_PATH" \
  "$APP_LOG_PATH" "$AUDIT_REPORT_PATH" "$REPORT_PATH" "$test_status" \
  "$AUDIT_ERRORS_JOINED" <<'PY'
import json
import sys

mode = sys.argv[1]
summary = json.loads(sys.argv[2])
tests_doc = json.loads(sys.argv[3])
bundle_path = sys.argv[4]
log_path = sys.argv[5]
app_log_path = sys.argv[6]
audit_report_path = sys.argv[7]
report_path = sys.argv[8]
runner_exit = int(sys.argv[9])
audit_errors = [line for line in sys.argv[10].splitlines() if line.strip()]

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

def suite_tag(suite):
    if suite.startswith("E2E00"):
        return "E2E-00"
    if suite.startswith("E2E01"):
        return "E2E-01"
    if suite.startswith("E2E02b"):
        return "E2E-02b"
    if suite.startswith("E2E02"):
        return "E2E-02"
    if suite == "AccessibilitySmokeTests":
        return "L5-AX"
    return suite

v1_required_ids = [
    "E2E00LaunchTests/testLaunchShowsVocalisPlaceholder",
    "E2E00LaunchTests/testColdLaunchToShellInTestModeWithinBudget",
    "E2E00TestModeLaunchTests/testLaunchArgumentShowsTestModeMarker",
    "E2E00TestModeLaunchTests/testLaunchEnvironmentShowsTestModeMarker",
    "E2E00TestModeLaunchTests/testLaunchWithoutFlagsHasNoTestModeMarker",
    "E2E01NavigationTests/testNavigateAllTopLevelDestinationsAndReturnHome",
    "E2E01NavigationTests/testOrientationSmokeMidFlowPortraitLandscapePortrait",
]

ax_required_ids = [
    "AccessibilitySmokeTests/testPlaceholderAccessibilityAudit",
    "AccessibilitySmokeTests/testAccessibilityAuditAndVoiceOverLabelsAcrossAllDestinations",
    "AccessibilitySmokeTests/testDynamicTypeLargestSizeLayoutAndAuditAcrossAllDestinations",
    "AccessibilitySmokeTests/testOrientationAccessibilityAuditPortraitAndLandscape",
    "AccessibilitySmokeTests/testTalkViewsAudit",
    "AccessibilitySmokeTests/testKeyStatesAuditInDarkAndAtLargestTextInBothOrientations",
    "AccessibilitySmokeTests/testMoreTalkKeyStatesAudit",
    "AccessibilitySmokeTests/testKeyStatesOutsideTalkAudit",
]

v2_required_ids = [
    "E2E02PhraseBankTests/testAddEditFavoriteDeleteUndoAndSearch",
    "E2E02PhraseBankTests/testDataSurvivesRelaunch",
    "E2E02PhraseBankTests/testCommandFFocusesSearch",
    "E2E02PhraseBankTests/testASearchWithoutResultsOffersToAddThoseWords",
    "E2E02PhraseBankTests/testEditModeDoesNotSpeakAndHearItRecordsNothing",
    "E2E02bHistoryTests/testHistoryOffModePersistsNoText",
    "E2E02bHistoryTests/testHistoryStoreSearchReadDeleteAndClear",
]

talk_view_required_ids = [
    "E2E16TalkViewTests/testPickingFocusKeepsTheConversationAndSurvivesARelaunch",
    "E2E16TalkViewTests/testOwnWordsAreOneTapFromSpeechInFocus",
    "E2E16TalkViewTests/testFaceToFaceShowsTheOtherPersonOnlyWhatWasSaid",
    "E2E16TalkViewTests/testShowLargeInFaceToFaceEndsWithItsConversation",
    "E2E16TalkViewTests/testLargeWordingAndSpeakNeedNoScrollingInFocus",
    "E2E16TalkViewTests/testLargeWordingAndSpeakNeedNoScrollingInFaceToFace",
]

message_and_setup_required_ids = [
    "E2E13MessageTests/testPasteReadWriteCopyAndClose",
    "E2E13MessageTests/testChangeYourWordsBringsTheTextBack",
    "E2E17SetupAndTalkTests/testTheLevelIsChosenOnceAndSurvivesARelaunch",
    "E2E17SetupAndTalkTests/testAWordingShowsHowItMayLand",
    "E2E17SetupAndTalkTests/testATipWithoutAReadingCanBeMarkedNotHelpful",
    "E2E17SetupAndTalkTests/testFocusKeepsTheNoticeAndClearInReach",
    "E2E17SetupAndTalkTests/testAStoreThatDoesNotOpenKeepsStopAndUrgent",
]

assistant_required_ids = [
    "E2E12AssistantTests/testCaptionsQuestionReadingsReplyAndCopy",
    "E2E12AssistantTests/testEndKeepsNoPartnerLineInHistory",
    "E2E12AssistantTests/testEndStoresASummary",
    "E2E12AssistantTests/testTheIndicatorFollowsEveryListeningState",
    "E2E12AssistantTests/testNothingRestartsAPausedConversationAndBackgroundStopsIt",
    "E2E18PrivacyTests/testClearRemovesWhatOthersSaid",
    "E2E18PrivacyTests/testTheSpokenNoticeIsSaidAloud",
    "E2E18PrivacyTests/testOneConversationCanBeDeleted",
    "E2E18PrivacyTests/testClearingHistoryDeletesEveryConversation",
    "E2E18PrivacyTests/testTheFirstRunExampleWritesNothing",
]

if mode == "v2-only":
    required_test_ids = v2_required_ids
else:
    required_test_ids = v1_required_ids + ax_required_ids + v2_required_ids + talk_view_required_ids + assistant_required_ids + message_and_setup_required_ids

passed = int(summary.get("passedTests", 0))
failed = int(summary.get("failedTests", 0))
skipped = int(summary.get("skippedTests", 0))
overall = summary.get("result", "Unknown")
runtime_warnings = summary.get("runtimeWarnings", []) or []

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
if runner_exit != 0:
    errors.append(f"xcodebuild test-without-building exited with status {runner_exit}")
if missing_ids:
    errors.append(f"Required test IDs did not run: {', '.join(missing_ids)}")
if non_passing_required:
    errors.append(f"Required test IDs did not pass: {', '.join(non_passing_required)}")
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
errors.extend(audit_errors)

gate_verdict = "FAILED" if errors else "PASSED"

lines = [f"=== Vocalis V2 UI & Offline Report (mode={mode}) ==="]
for case in cases:
    tag = suite_tag(case["suite"])
    dur = f" ({case['duration']})" if case["duration"] else ""
    lines.append(f"  [{case['result']}] {tag} {case['id']}{dur}")
    for detail in case["details"]:
        lines.append(f"      Failure: {detail}")

lines.append(
    f"Summary: xcresult={overall} passed={passed} failed={failed} skipped={skipped} "
    f"runtimeWarnings={len(runtime_warnings)} runnerExit={runner_exit} audits={len(audit_errors)}"
)
lines.append(f"Gate: {gate_verdict}")
if errors:
    lines.append("Gate Failures:")
    for err in errors:
        lines.append(f"  - {err}")
lines.append(
    f"Artifacts: xcresult={bundle_path} log={log_path} appLog={app_log_path} "
    f"audit={audit_report_path} report={report_path}"
)

report_text = "\n".join(lines) + "\n"
with open(report_path, "w", encoding="utf-8") as handle:
    handle.write(report_text)
print(report_text, end="")

if errors:
    print("V2 UI/OFFLINE GATE FAILED:", file=sys.stderr)
    for err in errors:
        print(f"  - {err}", file=sys.stderr)
    print(f"Inspect full log at: {log_path}", file=sys.stderr)
    print(f"Inspect report at: {report_path}", file=sys.stderr)
    raise SystemExit(1)
PY
gate_status=$?
set -e

if [ "$gate_status" -ne 0 ]; then
  if ! grep -Fq "Gate: FAILED" "$REPORT_PATH"; then
    write_failure_report "Gate evaluator failed (exit $gate_status)" "$gate_status"
  fi
  REPORT_FINALIZED=1
  exit "$gate_status"
fi
REPORT_FINALIZED=1
exit "$test_status"
