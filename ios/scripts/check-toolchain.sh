#!/usr/bin/env bash
# Verify the pinned iOS toolchain versions from ios/Brewfile.
set -euo pipefail

expected_xcodegen="2.49.1"
expected_xcbeautify="3.2.1"

fail() {
  echo "toolchain check failed: $1" >&2
  exit 1
}

command -v xcodegen >/dev/null 2>&1 \
  || fail "xcodegen not found; run: brew bundle --file ios/Brewfile && brew pin xcodegen xcbeautify"

command -v xcbeautify >/dev/null 2>&1 \
  || fail "xcbeautify not found; run: brew bundle --file ios/Brewfile && brew pin xcodegen xcbeautify"

actual_xcodegen="$(xcodegen --version | sed -n 's/^Version: //p')"
actual_xcbeautify="$(xcbeautify --version)"

[[ "${actual_xcodegen}" == "${expected_xcodegen}" ]] \
  || fail "xcodegen ${actual_xcodegen} found, expected ${expected_xcodegen}"

[[ "${actual_xcbeautify}" == "${expected_xcbeautify}" ]] \
  || fail "xcbeautify ${actual_xcbeautify} found, expected ${expected_xcbeautify}"

echo "toolchain ok: xcodegen ${actual_xcodegen}, xcbeautify ${actual_xcbeautify}"
