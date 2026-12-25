#!/usr/bin/env bash
# Fails when app or package code could log user content (NFR-023, P4-4).
# The rules are those documented in ios/Vocalis/App/Logging.swift.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

python3 - <<'PY'
import re
from pathlib import Path

ROOTS = [Path("ios/Vocalis"), Path("ios/Packages/VocalisKit/Sources")]
LOGGING_FILE = Path("ios/Vocalis/App/Logging.swift")

FORBIDDEN = re.compile(r"(?<![\w.])(print|debugPrint|dump|NSLog|os_log)\(")
NEW_LOGGER = re.compile(r"\bLogger\(")
LOG_CALL = re.compile(r"\bLog\.\w+\.(trace|debug|info|notice|warning|error|critical|fault|log)\(")


def call_text(text, start):
    """The call from `start` to its closing parenthesis."""
    depth = 0
    for index in range(start, len(text)):
        if text[index] == "(":
            depth += 1
        elif text[index] == ")":
            depth -= 1
            if depth == 0:
                return text[start : index + 1]
    return text[start:]


def interpolations(call):
    return [call_text(call, match.start() + 1) for match in re.finditer(r"\\\(", call)]


problems = []
files = sorted(path for root in ROOTS for path in root.rglob("*.swift"))
if not files:
    raise SystemExit("log audit: no Swift sources found")

for path in files:
    # Comments are blanked so that line numbers stay true.
    text = re.sub(r"(?m)^\s*//.*$", "", path.read_text())

    def report(position, reason):
        line = text.count("\n", 0, position) + 1
        problems.append(f"{path}:{line}: {reason}")

    for match in FORBIDDEN.finditer(text):
        report(match.start(), f"{match.group(1)} is not allowed")
    if path != LOGGING_FILE:
        for match in NEW_LOGGER.finditer(text):
            report(match.start(), "create loggers only in Logging.swift")
    for match in LOG_CALL.finditer(text):
        for value in interpolations(call_text(text, match.end() - 1)):
            if "privacy: .public" not in value:
                report(match.start(), "interpolated values must be static and marked public")
            if re.search(r"\b(error|text|phrase|transcript|summary|title)\b(?!\.code)", value):
                report(match.start(), "interpolated value may carry user content")

if problems:
    print("log audit failed:")
    print("\n".join(problems))
    raise SystemExit(1)
print(f"log audit passed ({len(files)} files)")
PY
