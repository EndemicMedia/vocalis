# 12 — Swarm Operating Protocol

How the agents run the plan with no human in the loop. Companion docs: `10-agent-execution-plan.md` (roles, ownership), `13-repo-and-toolchain.md` (layout, tests), `14-human-gates.md` (what needs a person).

## 1. Roles

| Role | Writes code? | Counts toward 4-writer cap | Job |
|---|---|---|---|
| **A0 Dispatcher/Integrator** | Project config, contracts, merges only | Yes | Runs the dispatch loop, owns `state.json`, `Package.swift`, `project.yml`, merges, tags |
| **A1, A2, A3** | Yes, in owned package targets | Yes | Implement tickets |
| **A4 QA** | Tests, fakes, fixtures, scripts | No | Writes tests and gate evidence; never production code |
| **R Reviewer** | No (read-only) | No | Fresh-context review before every merge, so no agent approves its own work |

## 2. Dispatch Loop (A0)

Repeat until `tickets.py ready` is empty and no ticket is In Progress:

1. `python3 scripts/swarm/tickets.py ready` lists tickets whose dependencies are `Done` or `Done-Pending-Human`.
2. Pick tickets by: version order, then critical path (L before M before S, contract freezes first), then parallel group. Never exceed 4 code-writing tickets at once; A4 tickets are extra. Never run two tickets that own the same package target.
3. For each pick: `tickets.py claim ID AGENT`, create a worktree and branch (`swarm/<ID>`, from the version integration branch `integration/vN`), and spawn the agent with the prompt template in section 7.
4. When an agent returns a handoff (section 5), run `scripts/ci/verify.sh` at the ticket's required level (section 4). Then spawn R.
5. R approves or returns findings. On approval A0 merges to `integration/vN`, runs L0 to L1 again, and sets the ticket `Done` (or `Done-Pending-Human` if `needs_human`). On failure the ticket goes back to the owner with the failing command output (attempt counter +1).
6. When all tickets of a version are satisfied and the version gate ticket's automated checks pass, A0 merges `integration/vN` to `main` and tags (tag policy in `14-human-gates.md`).
7. Regenerate `evidence/human-queue.md` and commit `state.json` with each state change (`chore(swarm): V2-T08 Done`).

Only A0 writes `state.json`. Agents never edit it.

## 3. Statuses

`Todo` → `In Progress` → `Review` → `Done`, or `Blocked`, or `Done-Pending-Human` (automated part complete, human gate open). Markdown `Status:` lines in ticket files stay as written templates; the real state is `state.json`.

## 4. Definition of Done per ticket

A ticket is Done only when all hold, shown by commands, not claims:
1. `scripts/ci/verify.sh L0` and `L1` pass for the touched package targets.
2. Levels required by the ticket: UI tickets also pass L4 and L5 for their flow; AI tickets with real models also pass L2; data and security tickets pass L3.
3. The ticket's acceptance and tests fields are each mapped to a test name in the handoff.
4. No edit outside owned paths (checked by `scripts/ci/check-ownership.sh <branch>`, which diffs the branch against the owner's path list).
5. No new network call, no content in logs (L1 privacy tests).
6. Required E2E IDs for the version are green, and no test is skipped or disabled.
7. R approved.

## 5. Handoff Format

Every agent finishes with `docs/vocalis-ipad/evidence/<ticket>.md` on its branch:

```
# <ticket id> handoff
Branch/commit:
Summary (3 lines max):
Acceptance -> test mapping: (one line per acceptance item with test name)
Commands run and result: (verify.sh levels, exit codes)
Files touched: (grouped by package target)
Contract or config requests for A0: (new target, dependency, protocol change)
Open risks / follow-ups:
Human items touched: (H-ids from 14-human-gates.md, or none)
```

A0 rejects a handoff with a missing section.

## 6. Failure, Retry, and Budget

| Situation | Rule |
|---|---|
| Verification fails | Return to owner with command output; max 3 attempts per ticket |
| 3 attempts fail | A0 re-plans: split the ticket, change approach, or add a missing contract; logs a decision note |
| A0 re-plan fails twice | Set `Blocked`; only then use the human escalation in `14-human-gates.md` |
| Per-ticket time budget | S 30 min, M 90 min, L 180 min of agent wall-clock; exceeding it triggers a re-plan, not silent continuation |
| Flaky test | Passing only on retry counts as failing; the owner fixes the root cause before Done |
| Bad merge breaks `integration/vN` | A0 reverts the merge commit immediately, reopens the ticket (attempts +1), and files the failing test |
| Toolchain or CI-only failure | A0 fixes the toolchain; does not charge the ticket |
| Stuck detection | If an agent shows no commits or command runs for 15 minutes, A0 interrupts and re-dispatches |
| Version budget | Default cap of 3x the sum of ticket budgets; hitting it pauses the swarm and writes a status report |

## 7. Agent Prompt Template

Every spawned agent receives exactly:

```
You are <ROLE> on the Vocalis iPad swarm. Ticket: <ID>.
Read: docs/vocalis-ipad/tickets/<file> (section <ID>), 10-agent-execution-plan.md,
12-swarm-operating-protocol.md, 13-repo-and-toolchain.md, and the docs the ticket cites.
Work only in worktree <path> on branch swarm/<ID>. Edit only these owned paths: <paths>.
Do not edit Package.swift, project.yml, state.json, or another agent's paths; request changes in the handoff.
Follow the Definition of Done (protocol section 4) and finish with the handoff file (section 5).
Rules: Swift 6 strict concurrency, two-space indent, no force unwraps, no network calls from app code or tests, no user content in logs.
Run `scripts/ci/verify.sh <level>` yourself; do not claim a result you did not see.
If blocked by a missing contract or fixture, write the request in the handoff and stop; do not invent contracts.
```

Reviewer template: read-only, input is the diff plus the handoff; checks ownership, acceptance mapping, privacy rules, contract leakage (no concrete MLX/CoreML/AVAudio types in UI), accessibility, and test honesty (no skipped tests, no assertions weakened). Output `APPROVE` or a numbered findings list.

## 8. Contracts

A0's freeze ticket writes real Swift protocols and value types in `VocalisContracts`, plus a fake for each in `VocalisTestSupport` (A4), and a compile-only test. Draft signatures are listed in each freeze ticket's deliverables; the freeze commit is the contract. Changes after freeze: A0 only, with a note appended to the freeze ticket's evidence file and every dependent ticket re-checked by `tickets.py ready`.

## 9. Decisions and Documentation

- Any technical decision that changes an ADR or open question is recorded by A0 in `09-decisions-open-questions.md` in the same merge.
- When code diverges from the docs, the agent that found it files a "doc drift" note in its handoff and A0 fixes the doc in the next merge.
- `tickets.py validate` runs in L0; it fails if the plan has stale `tickets.json`, cycles, or inconsistent state.

## 10. Bootstrap (first run)

1. A0 runs `tickets.py build`, `validate`, creates branch `integration/v0`.
2. V0 runs serially by A0: `ios/Brewfile` and tool install, `project.yml`, `Package.swift` skeleton with all targets, `verify.sh`, `sim-setup.sh`, `run-e2e.sh`, `check-ownership.sh`, `.swift-format`, `.github/workflows/ios.yml`. V0-T01 to T05 deliverables are extended accordingly (see tickets).
3. From V1 on, the dispatch loop in section 2 runs with parallel agents.
