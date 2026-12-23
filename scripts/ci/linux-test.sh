#!/usr/bin/env bash
# Linux run of the VocalisKit targets that need no Apple SDK.
# Usage: scripts/ci/linux-test.sh [swift test args]   e.g. --filter VocalisTTSTests
#
# SUPPLEMENTS `verify.sh L1`, NEVER REPLACES IT. A pass here is not gate
# evidence: it uses Linux Foundation and a generated manifest, and it leaves
# out everything listed under "Excluded" below. Gates still need L1 on macOS.
#
# Covered: VocalisContracts, VocalisAI, VocalisTestSupport, VocalisSecurity,
# VocalisTTS, VocalisSpeech, VocalisModelManager, VocalisExportImport,
# VocalisConversation, plus the golden eval harness from ios/VocalisTests.
# AVFoundation code is behind `#if canImport(AVFoundation)`, so the real system
# speech engine and voice provider, and their tests, are compiled out here.
#
# Needs Docker with the image already pulled (default swift:6.2-noble, override
# with SWIFT_IMAGE). The container has no network. Tests run on a temporary copy
# of the working tree (uncommitted edits included); the repo is never written.
#
# The exit status is that of `swift test`. Failures are never filtered here,
# including ones caused by Linux Foundation differences. Known at the time of
# writing: 3 tests in the "AtomicDataStore force-quit simulation" suite fail
# with storageFailure, so the script currently exits non-zero.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
IMAGE="${SWIFT_IMAGE:-swift:6.2-noble}"
TARGETS=(VocalisContracts VocalisAI VocalisTestSupport VocalisSecurity VocalisTTS
  VocalisSpeech VocalisModelManager VocalisExportImport VocalisConversation)

# "path under ios/Packages/VocalisKit|reason"
EXCLUDED_FILES=(
  "Tests/VocalisAITests/ExpansionPromptBuilderTests.swift|imports CryptoKit"
  "Tests/VocalisTestSupportTests/V3NoModelsAndOfflineTests.swift|uses Apple-only URLSession APIs"
  "Tests/VocalisSecurityTests/FileProtectionTests.swift|Data Protection classes are not stored on Linux"
)
EXCLUDED_OTHER=(
  "VocalisDesignSystem and its tests|SwiftUI/UIKit"
  "VocalisFeatures and its tests|SwiftUI/UIKit"
  "VocalisPersistence and its tests|SwiftData"
  "ios/VocalisTests other than GoldenEvalHarness*.swift|hosted app tests, need the simulator"
  "ios/VocalisUITests|XCUITest, needs the simulator"
  "#if canImport(AVFoundation) blocks|no AVFoundation on Linux"
)

work="$(mktemp -d "${TMPDIR:-/tmp}/vocalis-linux-test.XXXXXX")"
trap 'rm -rf "$work"' EXIT
for dir in ios TestFixtures scripts docs; do
  cp -R "$ROOT/$dir" "$work/"
done
pkg="$work/ios/Packages/VocalisKit"
rm -rf "$pkg/.build"

echo "linux-test.sh: supplements verify.sh L1, does not replace it. Excluded:"
for entry in "${EXCLUDED_FILES[@]}"; do
  # A stale entry must fail, so the list cannot silently drift.
  rm "$pkg/${entry%%|*}"
  echo "  - ${entry%%|*} (${entry#*|})"
done
for entry in "${EXCLUDED_OTHER[@]}"; do
  echo "  - ${entry%%|*} (${entry#*|})"
done

cp "$work"/ios/VocalisTests/GoldenEvalHarness*.swift "$pkg/Tests/VocalisAITests/"

# Mirrors the real manifest: each target links only VocalisContracts, and each
# test target also links VocalisTestSupport.
{
  echo '// swift-tools-version: 6.0'
  echo 'import PackageDescription'
  echo 'let names = ['
  printf '  "%s",\n' "${TARGETS[@]}"
  echo ']'
  cat <<'SWIFT'
let package = Package(
  name: "VocalisKit",
  targets: names.flatMap { name -> [Target] in
    let dependencies = name == "VocalisContracts" ? [] : ["VocalisContracts"]
    let testDependencies = Set([name, "VocalisTestSupport"]).sorted()
    return [
      .target(name: name, dependencies: dependencies.map { .target(name: $0) }),
      .testTarget(name: name + "Tests", dependencies: testDependencies.map { .target(name: $0) }),
    ]
  },
  swiftLanguageModes: [.v6]
)
SWIFT
} > "$pkg/Package.swift"

# Build products stay inside the container, so no root-owned files are left.
docker run --rm --pull never --network none -v "$work:/repo" \
  -w /repo/ios/Packages/VocalisKit "$IMAGE" \
  swift test --scratch-path /tmp/build --skip RealModel "$@" 2>&1
