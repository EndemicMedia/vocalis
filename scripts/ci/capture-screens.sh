#!/usr/bin/env bash
# Runs the screenshot harness (ios/VocalisUITests/Screenshot*.swift) on the
# worktree's iPad simulator and exports one PNG per state to build/screens, named
# <state>-<light|dark>-<portrait|landscape>[-large-<xl|xxl|xxxl>].png.
#
# Usage: capture-screens.sh [TestClass[/testMethod]]
#   VOCALIS_SHOTS_LOOKS=standard  only the default text size;
#   VOCALIS_SHOTS_LOOKS=large     only the three largest Dynamic Type sizes;
#   VOCALIS_SHOTS_LOOKS=ax5       only the default and the largest size.
#   VOCALIS_SHOTS_CONTRAST=increased  runs with Increase Contrast on.
#   VOCALIS_SHOTS_OUT=<dir>       exports there instead of build/screens.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

ONLY="${1:-ScreenshotJourneyTests}"
RESULT=build/screens.xcresult
EXPORT=build/screens-export
OUT="${VOCALIS_SHOTS_OUT:-build/screens}"

UDID="$(bash scripts/ci/sim-setup.sh)"
if [ "${VOCALIS_SHOTS_CONTRAST:-}" = increased ]; then
  xcrun simctl ui "$UDID" increase_contrast enabled
fi
xcodegen generate --spec ios/project.yml
rm -rf "$RESULT" "$EXPORT"
# A run of the whole class replaces the folder; a single test only its own files.
if [ "$#" -eq 0 ]; then rm -rf "$OUT"; fi

xcodebuild build-for-testing \
  -project ios/Vocalis.xcodeproj \
  -scheme VocalisScreens \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath build/dd

# Test-runner variables reach the test process without their prefix.
set +e
TEST_RUNNER_VOCALIS_SHOTS_LOOKS="${VOCALIS_SHOTS_LOOKS:-all}" \
  xcodebuild test-without-building \
  -project ios/Vocalis.xcodeproj \
  -scheme VocalisScreens \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath build/dd \
  -only-testing:"VocalisScreenshots/$ONLY" \
  -resultBundlePath "$RESULT"
test_status=$?
set -e

xcrun xcresulttool export attachments --path "$RESULT" --output-path "$EXPORT"
mkdir -p "$OUT"
python3 - "$EXPORT" "$OUT" <<'PY'
import json, re, shutil, sys
from pathlib import Path

# <state>-<light|dark>-<portrait|landscape>[-large-<xl|xxl|xxxl>]; Xcode's own
# failure snapshots and logs are attachments too, and are left out.
SCREEN_NAME = re.compile(r"^[a-z0-9-]+-(light|dark)-(portrait|landscape)(-large-(xl|xxl|xxxl))?$")

export, out = Path(sys.argv[1]), Path(sys.argv[2])
count = 0
for test in json.loads((export / "manifest.json").read_text()):
    for attachment in test["attachments"]:
        name = attachment["suggestedHumanReadableName"]
        # Xcode appends "_<index>_<UUID>.png" to the name given in the test.
        stem = name.rsplit("_", 2)[0]
        if not SCREEN_NAME.match(stem):
            continue
        shutil.copy(export / attachment["exportedFileName"], out / f"{stem}.png")
        count += 1
print(f"{count} screenshots in {out}")
PY
exit "$test_status"
