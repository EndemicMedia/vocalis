#!/usr/bin/env python3
"""Ticket tooling for the Vocalis agent swarm.

Spec  : docs/vocalis-ipad/tickets/V*.md  -> tickets.json (generated, committed)
State : docs/vocalis-ipad/tickets/state.json (written only by the dispatcher, A0)

Commands:
  build                 regenerate tickets.json from the Markdown specs
  validate              check specs, dependencies, cycles, and state consistency
  ready [--limit N]     list tickets whose hard dependencies are satisfied
  claim ID AGENT        mark ticket In Progress (dispatcher only)
  set ID STATUS [note]  set status (Todo, In Progress, Review, Blocked, Done,
                        Done-Pending-Human)
  report                per-version progress summary
"""
import json
import re
import sys
from collections import OrderedDict, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TICKETS = ROOT / "docs" / "vocalis-ipad" / "tickets"
SPEC = TICKETS / "tickets.json"
STATE = TICKETS / "state.json"
STATUSES = ["Todo", "In Progress", "Review", "Blocked", "Done", "Done-Pending-Human"]
SATISFIED = {"Done", "Done-Pending-Human"}
FIELDS = ["Owner", "Priority", "Size", "Status", "Depends on", "Requirements",
          "Parallel group", "Deliverables", "Acceptance", "Tests"]
HUMAN_PATTERNS = [r"physical iPad", r"Lane C", r"Lane B", r"signed (development|release) build"]
BUDGET_MIN = {"S": 30, "M": 90, "L": 180}


def parse_specs():
  tickets = OrderedDict()
  for f in sorted(TICKETS.glob("V[0-9]-*.md")):
    text = f.read_text()
    parts = re.split(r"^## (V\d+-T\d+) — (.+)$", text, flags=re.M)
    for i in range(1, len(parts), 3):
      tid, title, body = parts[i], parts[i + 1], parts[i + 2]
      fields = {}
      for line in body.splitlines():
        m = re.match(r"^- \*\*([^*]+):\*\* ?(.*)$", line)
        if m:
          fields[m.group(1)] = m.group(2).strip()
      deps = [] if fields.get("Depends on", "—") == "—" else [
        d.strip() for d in fields["Depends on"].split(",") if d.strip()]
      reqs = [r.strip() for r in fields.get("Requirements", "").split(",") if r.strip()]
      blob = title + " " + fields.get("Deliverables", "")
      human = any(re.search(p, blob) for p in HUMAN_PATTERNS)
      tickets[tid] = {
        "id": tid,
        "version": tid.split("-")[0],
        "title": title,
        "file": f.name,
        "owner": fields.get("Owner"),
        "priority": fields.get("Priority"),
        "size": fields.get("Size"),
        "depends_on": deps,
        "requirements": reqs,
        "group": fields.get("Parallel group"),
        "needs_human": human,
        "budget_minutes": BUDGET_MIN.get(fields.get("Size"), 90),
        "missing_fields": [k for k in FIELDS if not fields.get(k)],
      }
  return tickets


def load_state():
  if STATE.exists():
    return json.loads(STATE.read_text())
  return {}


def save_state(state):
  STATE.write_text(json.dumps(state, indent=2, sort_keys=True) + "\n")


def status_of(state, tid):
  return state.get(tid, {}).get("status", "Todo")


def cmd_build():
  spec = parse_specs()
  SPEC.write_text(json.dumps(list(spec.values()), indent=2) + "\n")
  print(f"wrote {SPEC.relative_to(ROOT)} ({len(spec)} tickets)")


def load_spec():
  return OrderedDict((t["id"], t) for t in json.loads(SPEC.read_text()))


def cmd_validate():
  spec = parse_specs()
  errors = []
  if SPEC.exists():
    committed = json.loads(SPEC.read_text())
    if committed != list(spec.values()):
      errors.append("tickets.json is stale; run `tickets.py build`")
  else:
    errors.append("tickets.json missing; run `tickets.py build`")
  for tid, t in spec.items():
    if t["missing_fields"]:
      errors.append(f"{tid}: missing fields {t['missing_fields']}")
    for d in t["depends_on"]:
      if d not in spec:
        errors.append(f"{tid}: unknown dependency {d}")
  seen, stack = {}, []

  def dfs(n):
    seen[n] = 1
    for d in spec[n]["depends_on"]:
      if d not in spec:
        continue
      if seen.get(d) == 1:
        errors.append(f"cycle: {' -> '.join(stack + [n, d])}")
      elif d not in seen:
        stack.append(n)
        dfs(d)
        stack.pop()
    seen[n] = 2

  for tid in spec:
    if tid not in seen:
      dfs(tid)
  state = load_state()
  for tid, s in state.items():
    if tid not in spec:
      errors.append(f"state has unknown ticket {tid}")
    elif s.get("status") not in STATUSES:
      errors.append(f"{tid}: bad status {s.get('status')}")
  for tid, s in state.items():
    if s.get("status") in SATISFIED and tid in spec:
      for d in spec[tid]["depends_on"]:
        if status_of(state, d) not in SATISFIED:
          errors.append(f"{tid} is {s['status']} but dependency {d} is {status_of(state, d)}")
  if errors:
    print("\n".join(errors))
    sys.exit(1)
  print(f"ok: {len(spec)} tickets")


def ready(spec, state):
  out = []
  for tid, t in spec.items():
    if status_of(state, tid) != "Todo":
      continue
    if all(status_of(state, d) in SATISFIED for d in t["depends_on"]):
      out.append(t)
  return out


def cmd_ready(limit):
  spec, state = load_spec(), load_state()
  items = ready(spec, state)
  if limit:
    items = items[:limit]
  for t in items:
    flag = " [human-gate]" if t["needs_human"] else ""
    print(f"{t['id']}\t{t['owner']}\t{t['size']}\t{t['group']}\t{t['title']}{flag}")
  if not items:
    print("no ready tickets")


def cmd_claim(tid, agent):
  spec, state = load_spec(), load_state()
  if tid not in spec:
    sys.exit(f"unknown ticket {tid}")
  if status_of(state, tid) != "Todo":
    sys.exit(f"{tid} is {status_of(state, tid)}, not Todo")
  missing = [d for d in spec[tid]["depends_on"] if status_of(state, d) not in SATISFIED]
  if missing:
    sys.exit(f"{tid} blocked by {missing}")
  state[tid] = {"status": "In Progress", "agent": agent, "attempts": state.get(tid, {}).get("attempts", 0) + 1}
  save_state(state)
  print(f"claimed {tid} by {agent}")


def cmd_set(tid, status, note):
  spec, state = load_spec(), load_state()
  if tid not in spec:
    sys.exit(f"unknown ticket {tid}")
  if status not in STATUSES:
    sys.exit(f"status must be one of {STATUSES}")
  if status in ("Done", "Done-Pending-Human") and not (ROOT / "docs" / "vocalis-ipad" / "evidence" / f"{tid}.md").exists():
    sys.exit(f"{tid}: missing handoff docs/vocalis-ipad/evidence/{tid}.md")
  if status == "Done" and spec[tid]["needs_human"]:
    sys.exit(f"{tid} has a human gate; use Done-Pending-Human")
  entry = state.get(tid, {})
  entry["status"] = status
  if note:
    entry["note"] = note
  state[tid] = entry
  save_state(state)
  print(f"{tid} -> {status}")


def cmd_report():
  spec, state = load_spec(), load_state()
  by = defaultdict(lambda: defaultdict(int))
  for tid, t in spec.items():
    by[t["version"]][status_of(state, tid)] += 1
  for v in sorted(by):
    total = sum(by[v].values())
    parts = ", ".join(f"{k}={n}" for k, n in sorted(by[v].items()))
    print(f"{v}: {total} tickets ({parts})")


def main(argv):
  if len(argv) < 2:
    print(__doc__)
    return
  c = argv[1]
  if c == "build":
    cmd_build()
  elif c == "validate":
    cmd_validate()
  elif c == "ready":
    cmd_ready(int(argv[3]) if len(argv) > 3 and argv[2] == "--limit" else 0)
  elif c == "claim":
    cmd_claim(argv[2], argv[3])
  elif c == "set":
    cmd_set(argv[2], argv[3], " ".join(argv[4:]))
  elif c == "report":
    cmd_report()
  else:
    print(__doc__)


main(sys.argv)
