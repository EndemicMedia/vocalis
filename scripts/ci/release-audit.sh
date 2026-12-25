#!/usr/bin/env bash
# Builds the app in Release for the simulator and checks that no test support
# shipped in it (D15) and that the privacy manifest did.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

DERIVED="build/dd-release"
APP="$DERIVED/Build/Products/Release-iphonesimulator/Vocalis.app"
trap 'rm -rf "$DERIVED"' EXIT

xcodegen generate --spec ios/project.yml
xcodebuild build \
  -project ios/Vocalis.xcodeproj \
  -scheme Vocalis \
  -configuration Release \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$DERIVED"

symbols="$(nm "$APP/Vocalis" | xcrun swift-demangle)"
if grep -E 'Fake[A-Z]|TestComposition|VocalisTestSupport\.' <<<"$symbols" >build/release-audit.log; then
  echo "release-audit: test support in the Release binary, see build/release-audit.log" >&2
  exit 1
fi
if [ ! -f "$APP/PrivacyInfo.xcprivacy" ]; then
  echo "release-audit: PrivacyInfo.xcprivacy is not in the app bundle" >&2
  exit 1
fi
echo "release-audit: passed"
