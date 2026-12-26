#!/usr/bin/env bash
# Fails when app or package code uses a networking API (P4-2, CA6-2): Vocalis
# makes no network requests. This reads the sources; the V2 and V4 runners also
# scan the app log of a run for network subsystem activity.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

python3 - <<'PY'
import re
from pathlib import Path

ROOTS = [Path("ios/Vocalis"), Path("ios/Packages/VocalisKit/Sources")]
FORBIDDEN = re.compile(
    r"\b(URLSession\w*|URLRequest|NSURLConnection|NW(Connection|Listener|PathMonitor|Browser)"
    r"|CF(Network|Socket|Host|StreamCreatePairWithSocket)\w*|WKWebView|SFSafariViewController"
    r"|AsyncImage|getStreamsToHost)\b"
    r"|\bimport\s+(Network|WebKit|CloudKit|MultipeerConnectivity|SafariServices)\b"
    r"|\bsocket\("
)

files = sorted(path for root in ROOTS for path in root.rglob("*.swift"))
if not files:
    raise SystemExit("network audit: no Swift sources found")

problems = []
for path in files:
    for number, line in enumerate(path.read_text().splitlines(), start=1):
        if line.lstrip().startswith("//"):
            continue
        match = FORBIDDEN.search(line)
        if match:
            problems.append(f"{path}:{number}: {match.group(0)}")

if problems:
    print("network audit failed:")
    print("\n".join(problems))
    raise SystemExit(1)
print(f"network audit passed ({len(files)} files)")
PY
