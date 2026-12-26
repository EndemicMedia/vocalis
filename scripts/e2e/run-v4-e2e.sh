#!/usr/bin/env bash
# Runs the V4 UI E2E suites (E2E-04, E2E-04b, E2E-04c, E2E-04d) on the pinned
# headless iPad simulator and audits the run for offline/no-network behavior
# and log content. Writes readable report + log + xcresult artifacts and
# enforces zero failures and zero skipped tests.
#
# Usage:
#   scripts/e2e/run-v4-e2e.sh [--v4-only | --build-only | --preflight] [--no-build]
#
# Options:
#   --v4-only   Run the E2E04* UI suites and enforce the V4 gate (default)
#   --build-only
#               Only generate the project and build-for-testing; compiles the
#               V4 UI test support without running UI tests
#   --preflight Only check the app wiring: exits 0 when the V4 gate can run,
#               exits 3 with the blocker report when it cannot. Builds nothing.
#   --no-build  Skip xcodegen and build-for-testing (reuses build/dd)
#
# The V4 gate runs only after the expansion screen is mounted and the expansion
# fakes are wired into the app's test composition. Until then --v4-only and
# --preflight exit 3 with a blocker report naming the missing pieces (see the
# V4-T12 handoff for the A0 wiring request); the runner never skips silently or
# reports a false pass.
#
# Audits (always run after the tests):
#   - Static no-network scan of app + package sources, Info.plist and
#     entitlements/project settings.
#   - Runtime network-subsystem scan of the app's unified log for this run.
#   - Log-content audit: no expansion fixture fragment or candidate text
#     appears in the app log.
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

MODE="v4-only"
MODE_SET=0
NO_BUILD=0
for arg in "$@"; do
  case "$arg" in
    --v4-only)
      if [ "$MODE_SET" -eq 1 ] && [ "$MODE" != "v4-only" ]; then
        echo "Conflicting mode options: cannot combine --v4-only with --$MODE" >&2
        exit 2
      fi
      MODE="v4-only"
      MODE_SET=1
      ;;
    --build-only)
      if [ "$MODE_SET" -eq 1 ] && [ "$MODE" != "build-only" ]; then
        echo "Conflicting mode options: cannot combine --build-only with --$MODE" >&2
        exit 2
      fi
      MODE="build-only"
      MODE_SET=1
      ;;
    --preflight)
      if [ "$MODE_SET" -eq 1 ] && [ "$MODE" != "preflight" ]; then
        echo "Conflicting mode options: cannot combine --preflight with --$MODE" >&2
        exit 2
      fi
      MODE="preflight"
      MODE_SET=1
      ;;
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

DEFAULT_BUNDLE="build/e2e-v4.xcresult"
DEFAULT_LOG="build/e2e-v4.log"
DEFAULT_REPORT="build/e2e-v4-report.txt"
DEFAULT_APP_LOG="build/e2e-v4-app-log.txt"
DEFAULT_AUDIT_REPORT="build/e2e-v4-audit.txt"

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
=== Vocalis V4 UI & Offline Report (mode=$MODE) ===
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

mkdir -p "$(dirname "$RESULT_BUNDLE")" "$(dirname "$LOG_PATH")" \
  "$(dirname "$REPORT_PATH")" "$(dirname "$APP_LOG_PATH")" "$(dirname "$AUDIT_REPORT_PATH")"
rm -rf -- "$RESULT_BUNDLE"
: > "$LOG_PATH"
: > "$APP_LOG_PATH"
: > "$AUDIT_REPORT_PATH"
write_failure_report "Run in progress (did not complete)" "1"

# MARK: preflight

CURRENT_STEP="V4 preflight"
E2E04_CLASSES=""
BLOCKERS=()

collect_v4_blockers() {
  BLOCKERS=()
  # The expansion flow lives on the Talk screen (20-ui-specification.md).
  local expansion_mounts
  expansion_mounts="$(
    grep -R -l -E 'TalkScreen\(' \
      ios/Packages/VocalisKit/Sources ios/Vocalis 2>/dev/null \
      | grep -v -E '/Talk/(TalkScreen|TalkPreviews)\.swift' || true
  )"
  if [ -z "$expansion_mounts" ]; then
    BLOCKERS+=(
      "expansion screen is not mounted: no app or feature source builds TalkScreen outside its own definition"
    )
  fi

  if ! grep -R -q "UITestExpansionConfiguration" ios/Vocalis/App 2>/dev/null; then
    BLOCKERS+=(
      "expansion fakes are not wired into the app test composition (expected UITestExpansionConfiguration in ios/Vocalis/App)"
    )
  fi

  if ! grep -R -q "UITestTTSConfiguration" ios/Vocalis/App 2>/dev/null; then
    BLOCKERS+=(
      "TTS fakes are not wired into the app test composition (expected UITestTTSConfiguration in ios/Vocalis/App)"
    )
  fi

  if ! grep -R -q -E "CandidateSaving|candidateSaving" ios/Vocalis/App 2>/dev/null; then
    BLOCKERS+=(
      "candidate save wiring (V4-T09) is not in the app composition (expected CandidateSaving in ios/Vocalis/App)"
    )
  fi

  E2E04_CLASSES="$(
    grep -R -h -E "^final class E2E04" ios/VocalisUITests 2>/dev/null \
      | sed -E 's/^final class ([A-Za-z0-9_]+).*/\1/' | sort -u || true
  )"
  for suite in E2E04TextExpansionTests E2E04bEditCandidateTests \
    E2E04cCancelFallbackTests E2E04dInputValidationTests; do
    if ! printf '%s\n' "$E2E04_CLASSES" | grep -qx "$suite"; then
      BLOCKERS+=("E2E UI test class $suite is missing")
    fi
  done
}

write_blocked_report() {
  {
    echo "=== Vocalis V4 UI & Offline Report (mode=$MODE) ==="
    echo "Summary: xcresult=NotRun passed=0 failed=0 skipped=0 runtimeWarnings=0 runnerExit=3"
    echo "Gate: BLOCKED (no V4 UI tests run; nothing skipped)"
    echo "Blockers:"
    for blocker in "${BLOCKERS[@]}"; do
      echo "  - $blocker"
    done
    echo "A0 wiring request (V4-T12 handoff):"
    echo "  1. Merge V4-T08 (candidate UI) and V4-T09 (candidate/history persistence wiring)."
    echo "  2. Add expansionService and candidateSaving to AppEnvironment; build FakeExpansionService from UITestExpansionConfiguration in TestComposition."
    echo "  3. Mount TalkScreen for .communicate in DestinationRootView over the frozen ExpansionService, CandidateSaving and TTSService."
    echo "  4. Keep the V3 TTS fakes wired; the V4 flows speak through them."
    echo "  5. Notify A4 so the E2E-04/04b/04c/04d UI tests can gate."
    echo "Artifacts: log=$LOG_PATH report=$REPORT_PATH"
  } > "$REPORT_PATH"
  REPORT_FINALIZED=1
  echo "V4 UI gate blocked: nothing ran, nothing skipped. See $REPORT_PATH" >&2
}

collect_v4_blockers

if [ "$MODE" = "preflight" ]; then
  if [ "${#BLOCKERS[@]}" -ne 0 ]; then
    write_blocked_report
    exit 3
  fi
  {
    echo "=== Vocalis V4 preflight report ==="
    echo "Gate: READY (expansion screen mounted, expansion/TTS fakes wired, candidate saving present, E2E-04 suites present)"
    echo "Suites: $E2E04_CLASSES"
  } > "$REPORT_PATH"
  REPORT_FINALIZED=1
  echo "V4 preflight ready. Report: $REPORT_PATH"
  exit 0
fi

if [ "$MODE" = "v4-only" ] && [ "${#BLOCKERS[@]}" -ne 0 ]; then
  write_blocked_report
  exit 3
fi

# MARK: build

CURRENT_STEP="simulator setup (scripts/ci/sim-setup.sh)"
UDID="$(bash scripts/ci/sim-setup.sh)"
echo "V4 runner (mode=$MODE) simulator UDID: $UDID"

if [ "$NO_BUILD" -eq 0 ]; then
  CURRENT_STEP="xcodegen generate"
  xcodegen generate --spec ios/project.yml
  CURRENT_STEP="xcodebuild build-for-testing"
  set +e
  xcodebuild build-for-testing \
    -project ios/Vocalis.xcodeproj \
    -scheme Vocalis \
    -destination "platform=iOS Simulator,id=$UDID" \
    -derivedDataPath "$DERIVED_DATA" 2>&1 | tee -a "$LOG_PATH"
  build_status=${PIPESTATUS[0]}
  set -e
  if [ "$build_status" -ne 0 ]; then
    write_failure_report "xcodebuild build-for-testing failed (exit $build_status)" "$build_status"
    REPORT_FINALIZED=1
    echo "V4 build-for-testing failed (exit $build_status). Log: $LOG_PATH Report: $REPORT_PATH" >&2
    exit "$build_status"
  fi
fi

if [ "$MODE" = "build-only" ]; then
  cat > "$REPORT_PATH" <<EOF
=== Vocalis V4 UI & Offline Report (mode=$MODE) ===
Summary: build-for-testing=Passed (UI test support compiles; no UI tests run)
Gate: PASSED (build only)
Artifacts: log=$LOG_PATH report=$REPORT_PATH
EOF
  REPORT_FINALIZED=1
  echo "V4 build-only passed: UI test target built. Report: $REPORT_PATH"
  exit 0
fi

# MARK: test run

ONLY_TESTING=()
while IFS= read -r suite; do
  [ -n "$suite" ] && ONLY_TESTING+=("-only-testing:VocalisUITests/$suite")
done <<< "$E2E04_CLASSES"
ONLY_TESTING+=("-only-testing:VocalisUITests/AccessibilitySmokeTests")

rm -rf -- "$RESULT_BUNDLE"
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

# MARK: offline, log and content audits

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
  grep -R -n -E 'URLSession|URLRequest|NSURLConnection|NWConnection|NWPathMonitor|import Network|CFNetwork|WKWebView|WebSocket' \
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
  grep -R -n -E 'com\.apple\.developer\.networking|aps-environment' \
    ios/project.yml ios --include='*.entitlements' 2>/dev/null || true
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
CONTENT_MARKERS_FILE="$(mktemp "${TMPDIR:-/tmp}/vocalis-v4-markers.XXXXXX")"
python3 - "$CONTENT_MARKERS_FILE" <<'PY'
import json
import sys

with open("TestFixtures/expansion/expansion-fixtures.json", encoding="utf-8") as handle:
    data = json.load(handle)
markers = []
for fragment in data.get("fragments", []):
    markers.append(fragment["fragment"])
    for candidate in fragment.get("candidates", []):
        markers.append(candidate["text"])
# V3 TTS fixture utterances stay in the audit too.
markers.extend(["Hello, how are you?", "Olá, tudo bem?"])
with open(sys.argv[1], "w", encoding="utf-8") as handle:
    for marker in markers:
        handle.write(marker + "\n")
PY
if [ ! -s "$CONTENT_MARKERS_FILE" ]; then
  audit_error "could not load expansion fixture content markers"
fi
while IFS= read -r marker; do
  if printf '%s\n' "$APP_LOG_LINES" | grep -Fq -- "$marker"; then
    audit_error "expansion content leaked into app logging: $marker"
  fi
done < "$CONTENT_MARKERS_FILE"
rm -f -- "$CONTENT_MARKERS_FILE"

{
  echo "=== Vocalis V4 offline & log audit (mode=$MODE) ==="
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
  echo "V4 suite failed: missing result bundle at $RESULT_BUNDLE. Log: $LOG_PATH Report: $REPORT_PATH" >&2
  exit 1
fi

CURRENT_STEP="xcresulttool extraction"
summary_json="$(xcrun xcresulttool get test-results summary --path "$RESULT_BUNDLE")"
tests_json="$(xcrun xcresulttool get test-results tests --path "$RESULT_BUNDLE")"

CURRENT_STEP="gate evaluation"
AUDIT_ERRORS_JOINED="$(printf '%s\n' "${AUDIT_ERRORS[@]:-}")"
E2E04_CLASSES_JOINED="$E2E04_CLASSES"
set +e
python3 - "$MODE" "$summary_json" "$tests_json" "$RESULT_BUNDLE" "$LOG_PATH" \
  "$APP_LOG_PATH" "$AUDIT_REPORT_PATH" "$REPORT_PATH" "$test_status" \
  "$AUDIT_ERRORS_JOINED" "$E2E04_CLASSES_JOINED" <<'PY'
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
required_suites = [line for line in sys.argv[11].splitlines() if line.strip()]

cases = []

def walk(node, ancestors):
    node_type = node.get("nodeType", "")
    name = node.get("name", "")
    if node_type == "Test Case":
        suite = ancestors[-1] if ancestors else ""
        cases.append({
            "suite": suite,
            "name": name,
            "id": f"{suite}/{name}" if suite else name,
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
    if suite.startswith("E2E04d"):
        return "E2E-04d"
    if suite.startswith("E2E04c"):
        return "E2E-04c"
    if suite.startswith("E2E04b"):
        return "E2E-04b"
    if suite.startswith("E2E04"):
        return "E2E-04"
    if suite == "AccessibilitySmokeTests":
        return "L5-AX"
    return suite

passed = int(summary.get("passedTests", 0))
failed = int(summary.get("failedTests", 0))
skipped = int(summary.get("skippedTests", 0))
overall = summary.get("result", "Unknown")
runtime_warnings = summary.get("runtimeWarnings", []) or []

ran_suites = {case["suite"] for case in cases}
missing_suites = [suite for suite in required_suites if suite not in ran_suites]

errors = []
if runner_exit != 0:
    errors.append(f"xcodebuild test-without-building exited with status {runner_exit}")
if missing_suites:
    errors.append(f"Required V4 suites did not run: {', '.join(missing_suites)}")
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

lines = [f"=== Vocalis V4 UI & Offline Report (mode={mode}) ==="]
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
    print("V4 UI/OFFLINE GATE FAILED:", file=sys.stderr)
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
