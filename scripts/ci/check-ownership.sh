#!/usr/bin/env bash
# Usage: check-ownership.sh [base-or-swarm-branch]
set -euo pipefail

if [ "${SKIP_OWNERSHIP:-0}" = "1" ]; then
  echo "ownership check skipped"
  exit 0
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

BRANCH_ARG="${1:-}"
TARGET_BRANCH=""
if [[ "$BRANCH_ARG" =~ ^swarm/ ]]; then
  TARGET_BRANCH="$BRANCH_ARG"
  if [[ "$BRANCH_ARG" =~ ^swarm/(V[0-9]+)- ]]; then
    VERSION="$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:upper:]' '[:lower:]')"
    BASE="integration/$VERSION"
  else
    BASE="integration/v0"
  fi
else
  BASE="${BRANCH_ARG:-}"
  if [ -z "$BASE" ]; then
    CURRENT="$(git branch --show-current 2>/dev/null || true)"
    if [[ "$CURRENT" =~ ^swarm/(V[0-9]+)- ]]; then
      VERSION="$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:upper:]' '[:lower:]')"
      BASE="integration/$VERSION"
    else
      BASE="integration/v0"
    fi
  fi
fi

if ! git rev-parse --verify "$BASE" >/dev/null 2>&1; then
  echo "base branch not found: $BASE" >&2
  exit 2
fi

if [ -n "$TARGET_BRANCH" ]; then
  CHANGED="$(git diff --no-renames --name-only "$BASE"...$TARGET_BRANCH 2>/dev/null)" || {
    echo "failed to diff $TARGET_BRANCH against $BASE" >&2
    exit 2
  }
else
  CHANGED="$(git diff --no-renames --name-only "$BASE"...HEAD 2>/dev/null)" || {
    echo "failed to diff against $BASE" >&2
    exit 2
  }
fi

TICKET="${TICKET:-}"
if [ -z "$TICKET" ] && [ -n "${GITHUB_HEAD_REF:-}" ] && [[ "$GITHUB_HEAD_REF" =~ ^swarm/(.+)$ ]]; then
  TICKET="${BASH_REMATCH[1]}"
fi
if [ -z "$TICKET" ]; then
  if [[ "$TARGET_BRANCH" =~ ^swarm/(.+)$ ]]; then
    TICKET="${BASH_REMATCH[1]}"
  else
    CURRENT="$(git branch --show-current 2>/dev/null || true)"
    if [[ "$CURRENT" =~ ^swarm/(.+)$ ]]; then
      TICKET="${BASH_REMATCH[1]}"
    fi
  fi
fi

python3 - "$CHANGED" "$TICKET" <<'PY'
import fnmatch
import json
import sys

changed = [line for line in sys.argv[1].splitlines() if line.strip()]
ticket = sys.argv[2].strip()
owners = json.load(open("scripts/ci/ownership.json"))
tickets = json.load(open("docs/vocalis-ipad/tickets/tickets.json"))
ticket_owner = None
if ticket:
    matches = [item for item in tickets if item["id"] == ticket]
    if not matches:
        print("unknown ticket: " + ticket, file=sys.stderr)
        raise SystemExit(2)
    ticket_owner = matches[0]["owner"]

if ticket_owner:
    allowed_owners = [owner for owner in owners if owner["owner"] == ticket_owner]
else:
    allowed_owners = owners

def allowed(path):
    if path.startswith("docs/vocalis-ipad/evidence/"):
        if ticket and ticket_owner and ticket_owner != "A0":
            return path == "docs/vocalis-ipad/evidence/%s.md" % ticket
        return True
    return any(
        fnmatch.fnmatch(path, pattern)
        for owner in allowed_owners
        for pattern in owner["paths"]
    )

bad = [path for path in changed if not allowed(path)]
if bad:
    print("ownership check failed:")
    for path in bad:
        print("  " + path)
    raise SystemExit(1)
print("ownership check passed (%d changed files)" % len(changed))
PY
