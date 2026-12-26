#!/usr/bin/env bash
# Installs the built app and launches it once before the UI tests.
#
# The first launch after an install can fail in the simulator with
# `posix_spawn ... Operation not permitted`, which costs whichever test runs
# first its two minutes. This absorbs that launch outside the tests. It never
# fails the run: the tests are the gate.
#
# Usage: sim-warmup.sh <simulator UDID> <derived data path>
set -euo pipefail

UDID="$1"
APP="$2/Build/Products/Debug-iphonesimulator/Vocalis.app"
BUNDLE_ID="com.vocalis.app"
ATTEMPTS=3

if ! xcrun simctl install "$UDID" "$APP"; then
  echo "sim-warmup: could not install $APP" >&2
  exit 0
fi
for attempt in $(seq "$ATTEMPTS"); do
  if xcrun simctl launch "$UDID" "$BUNDLE_ID" --vocalis-test-mode >/dev/null; then
    xcrun simctl terminate "$UDID" "$BUNDLE_ID" || true
    exit 0
  fi
  echo "sim-warmup: launch $attempt of $ATTEMPTS failed" >&2
done
