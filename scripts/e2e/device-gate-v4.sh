#!/usr/bin/env bash
# Lane B device gate for V4 text expansion (V4-T11): real local model smoke.
#
# The gate runs the RealModel-marked VocalisKit suites against a real local LLM
# artifact and requires, from the same run:
#   - a loaded model that expands fragments into 2-3 valid candidates;
#   - NFR-001 latency: first token < 800 ms, complete candidates < 2.5 s warm;
#   - NFR-004 memory: peak footprint within a ceiling (default 3072 MB);
#   - NFR-013 cancellation: cancel mid-generation stops promptly and delivers
#     no stale candidate;
#   - a pt-BR smoke: pt-BR fragment in, Portuguese candidate out.
#
# Lane B1 (Mac host) is the automated gate this ticket delivers. Lane B2
# (physical iPad) is human gate H4: the report records it as pending and this
# script never marks it done.
#
# Missing model artifacts or RealModel suites BLOCK the gate (exit 3) with
# instructions; they are never skipped and never reported as passing.
#
# Usage:
#   scripts/e2e/device-gate-v4.sh                 # Lane B1, Mac host
#   scripts/e2e/device-gate-v4.sh --self-test     # deterministic gate-logic check
#   scripts/e2e/device-gate-v4.sh --no-build      # reuse build/dd-device-gate
#   scripts/e2e/device-gate-v4.sh --destination 'platform=iOS,id=<UDID>'
#                                                # Lane B2, run by a human
#
# Model artifacts (first hit wins):
#   1. VOCALIS_LLM_MODEL_PATH: a development-installed artifact directory.
#   2. $VOCALIS_MODEL_CACHE (default ~/Library/Caches/vocalis-models): the
#      cache scripts/models/fetch.sh downloads into (fetch.sh is still a V7
#      stub, so today it downloads nothing).
#
# Metric protocol: the RealModel suite prints one line per measurement:
#   V4_DEVICE_GATE_METRIC key=value
# Required keys: candidates.count, latency.firstTokenMs, latency.completeMs,
# memory.peakMB, cancellation.stopMs, cancellation.staleCandidates,
# ptbr.candidate, ptbr.language. Optional: memory.jetsamEvents (must be 0).
# Repeated keys are judged by their worst value (max latency/memory/stop,
# min/max candidate count), so one slow fragment cannot hide behind a fast one.
#
# Thresholds (overridable):
#   VOCALIS_DEVICE_GATE_MEMORY_CEILING_MB   default 3072 (NFR-004 first choice,
#                                          tune per model once measured)
#   VOCALIS_DEVICE_GATE_CANCEL_MS           default 1000
#
# Exit codes: 0 passed, 1 failed, 2 usage, 3 blocked.
#
# Outputs:
#   build/device-gate-v4-report.md   readable gate report (always written)
#   build/device-gate-v4.log        full xcodebuild log
#   build/v4-device-gate.xcresult   result bundle (only when the suite runs)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

MODE="run"
NO_BUILD=0
DESTINATION="platform=macOS"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --self-test) MODE="self-test" ;;
    --no-build) NO_BUILD=1 ;;
    --destination)
      if [ "$#" -lt 2 ]; then
        echo "--destination needs an xcodebuild destination value" >&2
        exit 2
      fi
      DESTINATION="$2"
      shift
      ;;
    -h|--help)
      awk 'NR > 1 && /^set -euo pipefail$/ { exit } NR > 1 { print }' "${BASH_SOURCE[0]}"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
  shift
done

case "$DESTINATION" in
  *Simulator*)
    echo "The device gate runs on the Mac host or a physical iPad, not a simulator:" >&2
    echo "  $DESTINATION" >&2
    echo "Use scripts/e2e/run-v4-e2e.sh for simulator runs." >&2
    exit 2
    ;;
esac

IS_HOST_LANE=1
case "$DESTINATION" in
  platform=macOS*) ;;
  *) IS_HOST_LANE=0 ;;
esac

LOG="build/device-gate-v4.log"
REPORT="build/device-gate-v4-report.md"
RESULT_BUNDLE="build/v4-device-gate.xcresult"
DERIVED_DATA="build/dd-device-gate"
SUMMARY_FILE="build/device-gate-v4-summary.json"
TESTS_FILE="build/device-gate-v4-tests.json"
SELFTEST_DIR="build/device-gate-v4-selftest"

MEMORY_CEILING_MB="${VOCALIS_DEVICE_GATE_MEMORY_CEILING_MB:-3072}"
CANCEL_BUDGET_MS="${VOCALIS_DEVICE_GATE_CANCEL_MS:-1000}"

# MARK: metric and xcresult evaluation

# Evaluates one run and writes the Markdown report.
#
# Arguments, in order:
#   1 log file, 2 xcresult summary JSON, 3 xcresult tests JSON, 4 report path,
#   5 xcodebuild exit, 6 memory ceiling MB, 7 cancel budget ms, 8 date,
#   9 commit, 10 host, 11 destination, 12 model description, 13 lane label.
# Exits 0 when the gate passed, 1 when it failed. A missing measurement is a
# failure, never a skip.
evaluate_run() {
  python3 - "$@" <<'PY'
import json
import os
import re
import sys

(
    log_path,
    summary_path,
    tests_path,
    report_path,
    runner_exit,
    ceiling_mb,
    cancel_budget_ms,
    date,
    commit,
    host,
    destination,
    model,
    lane_label,
) = sys.argv[1:14]
runner_exit = int(runner_exit)
ceiling_mb = int(ceiling_mb)
cancel_budget_ms = int(cancel_budget_ms)

errors = []
rows = []


def add_row(name, measured, budget, verdict):
    rows.append(
        {"name": name, "measured": measured, "budget": budget, "verdict": verdict}
    )
    if verdict == "MISSING":
        errors.append(f"{name}: no measurement (missing metric)")
    elif verdict == "FAIL":
        errors.append(f"{name}: {measured} outside budget {budget}")


def load_json(path):
    try:
        with open(path, encoding="utf-8") as handle:
            text = handle.read().strip()
        return json.loads(text) if text else None
    except (OSError, json.JSONDecodeError):
        return None


summary = load_json(summary_path) or {}
tests_doc = load_json(tests_path) or {}

passed = int(summary.get("passedTests", 0) or 0)
failed = int(summary.get("failedTests", 0) or 0)
skipped = int(summary.get("skippedTests", 0) or 0)
overall = summary.get("result", "Missing")

if not summary:
    errors.append("no xcresult summary: the run produced no result bundle")
else:
    if overall != "Passed":
        errors.append(f"xcresult result is {overall}")
    if passed <= 0:
        errors.append("xcresult has no passed tests")
    if failed != 0:
        errors.append(f"xcresult has {failed} failed tests")
    if skipped != 0:
        errors.append(
            f"{skipped} skipped tests: skipped device steps do not count as passing"
        )
if runner_exit != 0:
    errors.append(f"xcodebuild exited with status {runner_exit}")

real_cases = []


def walk(node, ancestors):
    node_type = node.get("nodeType", "")
    name = node.get("name", "")
    if node_type == "Test Case":
        if "RealModel" in " ".join(ancestors + [name]):
            real_cases.append(
                {
                    "id": "/".join(ancestors + [name]),
                    "result": node.get("result", "Unknown"),
                }
            )
        return
    next_ancestors = ancestors + ([name] if node_type == "Test Suite" else [])
    for child in node.get("children", []):
        walk(child, next_ancestors)


for root in tests_doc.get("testNodes", []):
    walk(root, [])

if summary and not real_cases:
    errors.append("no RealModel test executed")
for case in real_cases:
    if case["result"] != "Passed":
        errors.append(f"RealModel case did not pass: {case['id']} ({case['result']})")

# Metrics: every occurrence is kept, the worst one decides.
values = {}
metric_pattern = re.compile(r"V4_DEVICE_GATE_METRIC\s+([A-Za-z0-9_.-]+)=(.*?)\s*$")
ansi_pattern = re.compile(r"\x1b\[[0-9;]*m")
oom_markers = []
if os.path.exists(log_path):
    with open(log_path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            line = ansi_pattern.sub("", line)
            match = metric_pattern.search(line)
            if match:
                values.setdefault(match.group(1), []).append(match.group(2))
            elif re.search(r"EXC_RESOURCE|JetsamEvent|killed by jetsam", line):
                oom_markers.append(line.strip()[:160])


def numbers(key):
    parsed = []
    for raw in values.get(key, []):
        try:
            parsed.append(float(raw))
        except ValueError:
            pass
    return parsed


def last(key):
    items = values.get(key, [])
    return items[-1] if items else None


counts = numbers("candidates.count")
if not counts:
    add_row("valid candidates", "MISSING", "2-3", "MISSING")
else:
    lowest, highest = min(counts), max(counts)
    shown = f"{lowest:g}" if lowest == highest else f"{lowest:g}-{highest:g}"
    add_row(
        "valid candidates",
        shown,
        "2-3",
        "PASS" if lowest >= 2 and highest <= 3 else "FAIL",
    )

first_tokens = numbers("latency.firstTokenMs")
if not first_tokens:
    add_row("first token", "MISSING", "< 800 ms", "MISSING")
else:
    worst = max(first_tokens)
    add_row("first token", f"{worst:g} ms", "< 800 ms", "PASS" if worst < 800 else "FAIL")

completes = numbers("latency.completeMs")
if not completes:
    add_row("complete candidates", "MISSING", "< 2500 ms warm", "MISSING")
else:
    worst = max(completes)
    add_row(
        "complete candidates",
        f"{worst:g} ms",
        "< 2500 ms warm",
        "PASS" if worst < 2500 else "FAIL",
    )

peaks = numbers("memory.peakMB")
if not peaks:
    add_row("peak memory", "MISSING", f"<= {ceiling_mb} MB", "MISSING")
else:
    worst = max(peaks)
    add_row(
        "peak memory",
        f"{worst:g} MB",
        f"<= {ceiling_mb} MB",
        "PASS" if worst <= ceiling_mb else "FAIL",
    )

add_row(
    "OOM/jetsam markers",
    str(len(oom_markers)),
    "0",
    "PASS" if not oom_markers else "FAIL",
)
if oom_markers:
    errors.append("OOM/jetsam markers in the log: " + "; ".join(oom_markers[:3]))

jet_sams = numbers("memory.jetsamEvents")
if jet_sams:
    worst = max(jet_sams)
    add_row("jetsam events", f"{worst:g}", "0", "PASS" if worst == 0 else "FAIL")
else:
    add_row("jetsam events", "not reported", "0 (optional metric)", "N/A")

stops = numbers("cancellation.stopMs")
if not stops:
    add_row("cancel stop", "MISSING", f"<= {cancel_budget_ms} ms", "MISSING")
else:
    worst = max(stops)
    add_row(
        "cancel stop",
        f"{worst:g} ms",
        f"<= {cancel_budget_ms} ms",
        "PASS" if worst <= cancel_budget_ms else "FAIL",
    )

stales = numbers("cancellation.staleCandidates")
if not stales:
    add_row("stale candidates after cancel", "MISSING", "0", "MISSING")
else:
    worst = max(stales)
    add_row(
        "stale candidates after cancel",
        f"{worst:g}",
        "0",
        "PASS" if worst == 0 else "FAIL",
    )

language = last("ptbr.language")
add_row(
    "pt-BR language",
    language or "MISSING",
    "starts with pt",
    "MISSING" if not language else ("PASS" if language.lower().startswith("pt") else "FAIL"),
)

candidate = last("ptbr.candidate")
add_row(
    "pt-BR candidate",
    (candidate[:60] + "...") if candidate and len(candidate) > 60 else (candidate or "MISSING"),
    "non-empty",
    "MISSING" if not candidate else ("PASS" if candidate.strip() else "FAIL"),
)

gate_passed = not errors

lines = ["# Vocalis V4 Lane B device gate report", ""]
lines.append(f"- Date: {date}")
lines.append(f"- Commit: {commit}")
lines.append(f"- Host: {host}")
lines.append(f"- Destination: `{destination}`")
lines.append(f"- Lane: {lane_label}")
lines.append(f"- Model artifact: {model}")
lines.append(f"- Memory ceiling: {ceiling_mb} MB (NFR-004)")
lines.append(f"- Cancellation budget: {cancel_budget_ms} ms (NFR-013)")
lines.append("")
lines.append("## Gate result")
lines.append("")
lines.append("**PASSED**" if gate_passed else "**FAILED**")
lines.append("")
lines.append("## Required checks")
lines.append("")
lines.append("| Check | Measured | Budget | Verdict |")
lines.append("|---|---|---|---|")
for row in rows:
    lines.append(
        f"| {row['name']} | {row['measured']} | {row['budget']} | {row['verdict']} |"
    )
lines.append("")
lines.append("## Test run")
lines.append("")
lines.append(f"- xcresult result: {overall}")
lines.append(f"- passed/failed/skipped: {passed}/{failed}/{skipped}")
lines.append(f"- RealModel cases executed: {len(real_cases)}")
for case in real_cases:
    lines.append(f"  - [{case['result']}] {case['id']}")
lines.append(f"- xcodebuild exit: {runner_exit}")
lines.append("")
lines.append("## Lane B2 (physical iPad) - human gate H4")
lines.append("")
lines.append("**PENDING.** Lane B2 runs on a physical iPad and is a human gate (H4). This")
lines.append("report never marks it done. The human runs the same smoke with the iPad")
lines.append("connected and records the outcome in the human queue")
lines.append("(`docs/vocalis-ipad/evidence/human-queue.md`):")
lines.append("")
lines.append("    scripts/e2e/device-gate-v4.sh --destination 'platform=iOS,id=<UDID>'")
lines.append("")
lines.append("H2 (approve model choices and licenses) stays pending too until the human")
lines.append("confirms the artifact and its redistribution terms.")
lines.append("")
lines.append("## Artifacts")
lines.append("")
lines.append(f"- report: {report_path}")
lines.append("- log: build/device-gate-v4.log")
lines.append("- xcresult: build/v4-device-gate.xcresult")
if errors:
    lines.append("")
    lines.append("## Gate failures")
    lines.append("")
    for error in errors:
        lines.append(f"- {error}")

text = "\n".join(lines) + "\n"
with open(report_path, "w", encoding="utf-8") as handle:
    handle.write(text)
print(text, end="")
raise SystemExit(0 if gate_passed else 1)
PY
}

# MARK: self-test

# Replays fixture logs and xcresult summaries through evaluate_run, so the gate
# logic (thresholds, missing metrics, skipped tests, RealModel requirement) is
# deterministic and testable before a real model exists.
run_self_test() {
  mkdir -p "$SELFTEST_DIR"
  printf '%s\n' \
    'V4_DEVICE_GATE_METRIC candidates.count=3' \
    'V4_DEVICE_GATE_METRIC latency.firstTokenMs=120' \
    'V4_DEVICE_GATE_METRIC latency.completeMs=900' \
    'V4_DEVICE_GATE_METRIC memory.peakMB=1200' \
    'V4_DEVICE_GATE_METRIC cancellation.stopMs=80' \
    'V4_DEVICE_GATE_METRIC cancellation.staleCandidates=0' \
    'V4_DEVICE_GATE_METRIC ptbr.candidate=Olá, tudo bem?' \
    'V4_DEVICE_GATE_METRIC ptbr.language=pt' \
    > "$SELFTEST_DIR/metrics-pass.log"
  printf '%s\n' \
    '{"result": "Passed", "passedTests": 4, "failedTests": 0, "skippedTests": 0}' \
    > "$SELFTEST_DIR/summary-pass.json"
  printf '%s\n' \
    '{"testNodes": [{"nodeType": "Test Suite", "name": "RealModelExpansionTests", "children": [{"nodeType": "Test Case", "name": "realModelSmoke", "result": "Passed"}]}]}' \
    > "$SELFTEST_DIR/tests-pass.json"
  sed 's/latency.firstTokenMs=120/latency.firstTokenMs=1200/' \
    "$SELFTEST_DIR/metrics-pass.log" > "$SELFTEST_DIR/metrics-slow.log"
  grep -v 'cancellation.stopMs' \
    "$SELFTEST_DIR/metrics-pass.log" > "$SELFTEST_DIR/metrics-missing.log" || true
  printf '%s\n' \
    '{"result": "Passed", "passedTests": 3, "failedTests": 0, "skippedTests": 1}' \
    > "$SELFTEST_DIR/summary-skipped.json"
  printf '%s\n' \
    '{"testNodes": [{"nodeType": "Test Suite", "name": "OtherTests", "children": [{"nodeType": "Test Case", "name": "testSomething", "result": "Passed"}]}]}' \
    > "$SELFTEST_DIR/tests-other.json"

  local failures=0
  selftest_eval() {
    evaluate_run "$1" "$2" "$3" "$SELFTEST_DIR/report.md" 0 3072 1000 \
      "self-test" "self-test" "self-test" "platform=macOS" \
      "self-test artifact" "Lane B1 (self-test)" >/dev/null 2>&1
  }
  expect_gate() {
    local expected="$1" label="$2" log="$3" summary="$4" tests="$5" status
    set +e
    selftest_eval "$SELFTEST_DIR/$log" "$SELFTEST_DIR/$summary" "$SELFTEST_DIR/$tests"
    status=$?
    set -e
    if [ "$status" -eq "$expected" ]; then
      echo "  ok: $label (exit $status)"
    else
      echo "  FAIL: $label (expected exit $expected, got $status)" >&2
      failures=$((failures + 1))
    fi
  }

  expect_gate 0 "complete metrics pass" metrics-pass.log summary-pass.json tests-pass.json
  expect_gate 1 "first token over budget fails" metrics-slow.log summary-pass.json tests-pass.json
  expect_gate 1 "missing cancellation metric fails" metrics-missing.log summary-pass.json tests-pass.json
  expect_gate 1 "skipped test fails" metrics-pass.log summary-skipped.json tests-pass.json
  expect_gate 1 "no RealModel case fails" metrics-pass.log summary-pass.json tests-other.json

  if [ "$failures" -ne 0 ]; then
    echo "device gate self-test: FAILED ($failures fixture(s))" >&2
    exit 1
  fi
  echo "device gate self-test: PASS (5 fixtures, deterministic)"
  exit 0
}

if [ "$MODE" = "self-test" ]; then
  run_self_test
fi

# MARK: setup

export PATH="/opt/homebrew/bin:$PATH"

DATE="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
COMMIT="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"
BRANCH="$(git branch --show-current 2>/dev/null || echo unknown)"
HOST_ARCH="$(uname -m)"
HOST_DESCRIPTION="$(sw_vers -productName) $(sw_vers -productVersion) ($HOST_ARCH)"
if [ "$IS_HOST_LANE" -eq 1 ]; then
  LANE_LABEL="Lane B1 (Mac host, automated)"
else
  LANE_LABEL="Lane B2 (physical iPad, human-run; H4)"
fi

mkdir -p build
: > "$LOG"
rm -f "$SUMMARY_FILE" "$TESTS_FILE"

REPORT_FINALIZED=0
CURRENT_STEP="initialization"
on_exit() {
  local rc=$?
  if [ "$REPORT_FINALIZED" -eq 0 ] && [ "$rc" -ne 0 ]; then
    {
      echo "# Vocalis V4 Lane B device gate report"
      echo
      echo "- Date: $DATE"
      echo "- Commit: $COMMIT"
      echo "- Host: $HOST_DESCRIPTION"
      echo "- Destination: \`$DESTINATION\`"
      echo "- Gate: **FAILED** (runner aborted during $CURRENT_STEP, exit $rc)"
      echo "- Details: see $LOG"
    } > "$REPORT"
  fi
}
trap on_exit EXIT

# MARK: discovery

MODEL_DIR=""
MODEL_DESCRIPTION="none found"
MODEL_WARNINGS=()

artifact_has_weights() {
  local dir="$1"
  find "$dir" -maxdepth 3 \
    \( -type f \( \
      -name '*.safetensors' -o -name '*.gguf' -o -name '*.mlmodel' \
      -o -name '*.bin' -o -name '*.npz' -o -name '*.weights' \) \
      -o -type d -name '*.mlmodelc' \) \
    -print -quit | grep -q .
}

find_model_artifact() {
  local candidates=() dir
  if [ -n "${VOCALIS_LLM_MODEL_PATH:-}" ]; then
    candidates+=("$VOCALIS_LLM_MODEL_PATH")
  fi
  local cache="${VOCALIS_MODEL_CACHE:-$HOME/Library/Caches/vocalis-models}"
  if [ -d "$cache" ]; then
    while IFS= read -r dir; do
      candidates+=("$dir")
    done < <(find "$cache" -maxdepth 3 -type d | LC_ALL=C sort)
  fi
  if [ "${#candidates[@]}" -eq 0 ]; then
    return 1
  fi
  for dir in "${candidates[@]}"; do
    [ -d "$dir" ] || continue
    if artifact_has_weights "$dir"; then
      MODEL_DIR="$dir"
      MODEL_DESCRIPTION="$dir ($(du -sh "$dir" | cut -f1))"
      if ! find "$dir" -maxdepth 2 -type f \( -name 'config.json' -o -name 'tokenizer*' \) \
        -print -quit | grep -q .; then
        MODEL_WARNINGS+=(
          "artifact has weights but no config.json/tokenizer files; the runtime may fail to load it"
        )
      fi
      return 0
    fi
  done
  return 1
}

REAL_MODEL_FILTERS=()

discover_real_model_filters() {
  local files
  files="$(grep -R -l 'RealModel' ios/Packages/VocalisKit/Tests 2>/dev/null || true)"
  [ -n "$files" ] || return 0
  while IFS= read -r filter; do
    [ -n "$filter" ] && REAL_MODEL_FILTERS+=("$filter")
  done < <(python3 - $files <<'PY'
import os
import re
import sys

declaration = re.compile(
    r"^(?:final\s+)?(?:class|struct|actor|enum)\s+([A-Za-z_][A-Za-z0-9_]*)",
    re.MULTILINE,
)
marker = os.path.join("ios", "Packages", "VocalisKit", "Tests") + os.sep
found = set()
for path in sys.argv[1:]:
    relative = path[len(marker):] if path.startswith(marker) else path
    target = relative.split(os.sep)[0]
    with open(path, encoding="utf-8", errors="replace") as handle:
        text = handle.read()
    names = [name for name in declaration.findall(text) if "RealModel" in name]
    if names:
        found.update(f"{target}/{name}" for name in names)
    else:
        found.add(target)
for item in sorted(found):
    print(item)
PY
  )
}

BLOCKERS=()

collect_blockers() {
  BLOCKERS=()
  REAL_MODEL_FILTERS=()

  if ! command -v xcrun >/dev/null 2>&1 || ! command -v xcodebuild >/dev/null 2>&1; then
    BLOCKERS+=("Xcode command-line tools not found (xcrun/xcodebuild)")
  fi

  if [ "$IS_HOST_LANE" -eq 1 ]; then
    if [ "$HOST_ARCH" != "arm64" ]; then
      BLOCKERS+=(
        "host architecture is $HOST_ARCH, not arm64: the local model runtime needs Apple Silicon"
      )
    fi
    if ! find_model_artifact; then
      BLOCKERS+=(
        "no local model artifact found (checked VOCALIS_LLM_MODEL_PATH and ${VOCALIS_MODEL_CACHE:-$HOME/Library/Caches/vocalis-models})"
      )
    fi
  else
    MODEL_DESCRIPTION="development-installed on the iPad (not inspectable from this host)"
  fi

  discover_real_model_filters
  if [ "${#REAL_MODEL_FILTERS[@]}" -eq 0 ]; then
    BLOCKERS+=("no RealModel-marked test suite in ios/Packages/VocalisKit/Tests")
  fi
}

write_blocked_report() {
  {
    echo "# Vocalis V4 Lane B device gate report"
    echo
    echo "- Date: $DATE"
    echo "- Commit: $COMMIT ($BRANCH)"
    echo "- Host: $HOST_DESCRIPTION"
    echo "- Destination: \`$DESTINATION\`"
    echo "- Lane: $LANE_LABEL"
    echo "- Model artifact: $MODEL_DESCRIPTION"
    echo "- Memory ceiling: $MEMORY_CEILING_MB MB (NFR-004)"
    echo "- Cancellation budget: $CANCEL_BUDGET_MS ms (NFR-013)"
    echo
    echo "## Gate result"
    echo
    echo "**BLOCKED** (exit 3): nothing ran, nothing was skipped."
    echo
    echo "## Required checks"
    echo
    echo "| Check | Status |"
    echo "|---|---|"
    echo "| model loads | NOT RUN |"
    echo "| 2-3 valid candidates | NOT RUN |"
    echo "| first token < 800 ms | NOT RUN |"
    echo "| complete candidates < 2.5 s warm | NOT RUN |"
    echo "| memory ceiling (NFR-004) | NOT RUN |"
    echo "| cancellation mid-generation (NFR-013) | NOT RUN |"
    echo "| pt-BR smoke | NOT RUN |"
    echo
    echo "## Blockers"
    echo
    for blocker in "${BLOCKERS[@]}"; do
      echo "- $blocker"
    done
    if [ "${#MODEL_WARNINGS[@]}" -ne 0 ]; then
      for warning in "${MODEL_WARNINGS[@]}"; do
        echo "- WARNING: $warning"
      done
    fi
    echo
    echo "## How to unblock"
    echo
    echo "1. Provide the local model artifact (H2 approves the model choice and license):"
    echo "   - \`bash scripts/models/fetch.sh\` downloads the pinned artifact into"
    echo "     \`~/Library/Caches/vocalis-models/\` (or set \`VOCALIS_MODEL_CACHE\`). At the time of"
    echo "     writing fetch.sh is still the V7 stub: it prints 'not implemented yet' and"
    echo "     downloads nothing, so the gate stays blocked until it is implemented."
    echo "   - or point \`VOCALIS_LLM_MODEL_PATH\` at a development-installed artifact directory"
    echo "     containing the weights and tokenizer/config files."
    echo "2. Add the RealModel-marked suite that drives \`LocalExpansionService\` (V4-T06) over"
    echo "   the real runtime and prints the metric lines below. V4-T02 requested it from A0"
    echo "   together with the MLX dependency; it is not in this branch yet."
    echo "3. Re-run \`scripts/e2e/device-gate-v4.sh\`."
    echo
    echo "## Metric protocol"
    echo
    echo 'The RealModel suite prints `V4_DEVICE_GATE_METRIC key=value` lines:'
    echo
    echo "| Key | Required | Budget |"
    echo "|---|---|---|"
    echo "| \`candidates.count\` | yes | 2-3 |"
    echo "| \`latency.firstTokenMs\` | yes | < 800 ms (NFR-001) |"
    echo "| \`latency.completeMs\` | yes | < 2500 ms warm (NFR-001) |"
    echo "| \`memory.peakMB\` | yes | <= $MEMORY_CEILING_MB MB (NFR-004) |"
    echo "| \`cancellation.stopMs\` | yes | <= $CANCEL_BUDGET_MS ms (NFR-013) |"
    echo "| \`cancellation.staleCandidates\` | yes | 0 (NFR-013) |"
    echo "| \`ptbr.candidate\` | yes | non-empty Portuguese text |"
    echo "| \`ptbr.language\` | yes | starts with \`pt\` |"
    echo "| \`memory.jetsamEvents\` | no | 0 |"
    echo
    echo "## Lane B2 (physical iPad) - human gate H4"
    echo
    echo "**PENDING.** Lane B2 is a human gate (\`docs/vocalis-ipad/14-human-gates.md\`, H4)."
    echo "This report does not mark it done. After the human runs the same smoke with an"
    echo "iPad connected, the outcome belongs in the human queue"
    echo "(\`docs/vocalis-ipad/evidence/human-queue.md\`)."
    echo
    echo "## Human items"
    echo
    echo "- H2 (approve model choices and licenses): PENDING - the default"
    echo "  \`mlx-community/Qwen3-1.7B-4bit\` class model is used until approved."
    echo "- H4 (Lane B2 physical iPad): PENDING - not run, not claimed."
    echo
    echo "## Artifacts"
    echo
    echo "- report: $REPORT"
    echo "- log: $LOG (empty: nothing ran)"
  } > "$REPORT"
  REPORT_FINALIZED=1
  for blocker in "${BLOCKERS[@]}"; do
    echo "  - $blocker" >&2
  done
  if [ "${#MODEL_WARNINGS[@]}" -ne 0 ]; then
    for warning in "${MODEL_WARNINGS[@]}"; do
      echo "  - WARNING: $warning" >&2
    done
  fi
  echo "Device gate BLOCKED: nothing ran, nothing skipped. Report: $REPORT" >&2
}

CURRENT_STEP="prerequisite discovery"
collect_blockers

if [ "${#BLOCKERS[@]}" -ne 0 ]; then
  write_blocked_report
  exit 3
fi

# MARK: run

CURRENT_STEP="xcodebuild test"
rm -rf -- "$RESULT_BUNDLE" "$DERIVED_DATA"
ACTION="test"
if [ "$NO_BUILD" -eq 1 ]; then
  ACTION="test-without-building"
fi
ONLY_TESTING=()
for filter in "${REAL_MODEL_FILTERS[@]}"; do
  ONLY_TESTING+=("-only-testing:$filter")
done

echo "Device gate ($LANE_LABEL) running ${#ONLY_TESTING[@]} RealModel filter(s) against $MODEL_DESCRIPTION" >&2
cd ios/Packages/VocalisKit
set +e
xcodebuild "$ACTION" \
  -scheme VocalisKit-Package \
  -destination "$DESTINATION" \
  -derivedDataPath "$ROOT/$DERIVED_DATA" \
  -resultBundlePath "$ROOT/$RESULT_BUNDLE" \
  "${ONLY_TESTING[@]}" 2>&1 | tee -a "$ROOT/$LOG"
RUNNER_EXIT=${PIPESTATUS[0]}
set -e
cd "$ROOT"

CURRENT_STEP="xcresult extraction"
if [ -d "$RESULT_BUNDLE" ]; then
  xcrun xcresulttool get test-results summary --path "$RESULT_BUNDLE" \
    > "$SUMMARY_FILE" 2>>"$LOG" || true
  xcrun xcresulttool get test-results tests --path "$RESULT_BUNDLE" \
    > "$TESTS_FILE" 2>>"$LOG" || true
else
  : > "$SUMMARY_FILE"
  : > "$TESTS_FILE"
fi

CURRENT_STEP="gate evaluation"
set +e
evaluate_run "$LOG" "$SUMMARY_FILE" "$TESTS_FILE" "$REPORT" "$RUNNER_EXIT" \
  "$MEMORY_CEILING_MB" "$CANCEL_BUDGET_MS" "$DATE" "$COMMIT" "$HOST_DESCRIPTION" \
  "$DESTINATION" "$MODEL_DESCRIPTION" "$LANE_LABEL"
GATE_STATUS=$?
set -e
REPORT_FINALIZED=1
exit "$GATE_STATUS"
