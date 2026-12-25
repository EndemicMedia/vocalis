# Vocalis iPad Ticket Board

Ticket set for the native iPad app: V0 to V8 (MVP plan) and V9 (conversation assistant and release, the current work, see `../16-production-plan.md`).

## Board Rules

- **Status values:** Todo, In Progress, Review, Blocked, Done, Done-Pending-Human. Live status is in `state.json` (written only by A0); `tickets.json` is generated from these files by `scripts/swarm/tickets.py build`.
- **Human gates:** tickets marked `needs_human` in `tickets.json` end as `Done-Pending-Human`, which satisfies downstream dependencies (see `../14-human-gates.md`).
- **Gate override:** any gate-ticket text that requires a physical-iPad or manual-audit step (Lane B2, Lane C) is a human gate. The swarm completes everything automatable, records the step in the human queue, and sets `Done-Pending-Human`. Tags follow `../14-human-gates.md`.
- **Paths:** short paths in tickets map to `ios/` package targets per `../13-repo-and-toolchain.md`.
- **Owners:** A0 Integrator, A1 UI/Accessibility, A2 AI Runtime, A3 Data/ModelManager/Privacy, A4 QA/E2E.
- **Max parallel coding agents:** 4 code writers + 1 QA (see `../10-agent-execution-plan.md`).
- **Version gate:** a version closes when its tickets are Done or Done-Pending-Human, all automated levels (L0 to L5, Lane B1) pass, and A0 tags it. Physical-iPad and manual items (Lane B2, Lane C) are human gates that must all be closed before the `v1.0.0-mvp` tag.
- **Requirement trace:** every ticket lists requirement IDs from `../02-requirements.md` or `N/A` for setup chores.
- **Do not skip tests:** skipped or disabled E2E tests do not count as passing.
- **No network:** except model download/update and user-initiated export.

## Ticket Files

| Version | File | Theme |
|---|---|---|
| V0 | [V0-empty-xcode.md](V0-empty-xcode.md) | Empty Xcode app, test targets, CI |
| V1 | [V1-shell.md](V1-shell.md) | App shell, navigation, placeholder screens |
| V2 | [V2-local-data.md](V2-local-data.md) | Local data, phrase bank, history foundation |
| V3 | [V3-tts-speak.md](V3-tts-speak.md) | Local TTS, direct phrase speak, history |
| V4 | [V4-text-expansion.md](V4-text-expansion.md) | Local LLM text expansion + candidates |
| V5 | [V5-personalization-ptbr.md](V5-personalization-ptbr.md) | Styles, urgency, context, pt-BR text MVP |
| V6 | [V6-speech-stt.md](V6-speech-stt.md) | Mic capture, VAD, local STT, pt-BR STT |
| V7 | [V7-model-manager-offline.md](V7-model-manager-offline.md) | Download, verify, delete, offline readiness |
| V8 | [V8-mvp-hardening.md](V8-mvp-hardening.md) | Privacy, export/import, accessibility, full MVP gate |
| V9 | [V9-conversation-assistant.md](V9-conversation-assistant.md) | One ticket per step of plan 16 |

## Dependency Spine

```
V0
 -> V1
 -> V2
 -> V3
 -> V4
 -> V5
 -> V6
 -> V7
 -> V8 (MVP)
```

Parallel work inside each version is defined by each ticket's `Parallel group` and `Depends on` fields.

## Version Status

Output of `tickets.py report` (2026-12-25):

```
V0: 6 tickets (Done=5, Done-Pending-Human=1)
V1: 12 tickets (Done=11, Done-Pending-Human=1)
V2: 12 tickets (Done=11, Done-Pending-Human=1)
V3: 14 tickets (Done=13, Done-Pending-Human=1)
V4: 13 tickets (Done=11, Done-Pending-Human=1, In Progress=1)
V5: 13 tickets (Review=2, Todo=11)
V6: 15 tickets (Review=1, Todo=14)
V7: 15 tickets (Review=1, Todo=14)
V8: 15 tickets (In Progress=1, Todo=14)
V9: 47 tickets (In Progress=8, Review=12, Todo=27)
```

Milestone tags (plan D24): `beta-a`, `beta-b`, `v1.0.0`. No further `v0.x` tags.

## E2E Test Mapping

Every version reruns all prior E2E IDs; skipped or disabled tests do not count as passing. Sub-IDs listed below are distinct required IDs.

| Ticket version | Required E2E IDs introduced/required |
|---|---|
| V0 | E2E-00 |
| V1 | E2E-01 (plus E2E-00) |
| V2 | + E2E-02, E2E-02b |
| V3 | + E2E-03, E2E-03b, E2E-03c |
| V4 | + E2E-04, E2E-04b, E2E-04c, E2E-04d |
| V5 | + E2E-05, E2E-05b, E2E-05c, E2E-05d |
| V6 | + E2E-06, E2E-06b, E2E-06c, E2E-06d, E2E-06e |
| V7 | + E2E-07, E2E-07b, E2E-07c, E2E-07d, E2E-07e, E2E-07f |
| V8 | + E2E-08, E2E-08b, E2E-08c, E2E-08d, E2E-08e, E2E-08f, E2E-08g (full regression suite) |

## Not In These Tickets

Post-MVP P1 (public-launch): es/de/it localization, FR-060 quick-swipe candidate switching, FR-075 bundled tiny fallback, and FR-029 dysarthric fine-tune pilot/decision. Post-MVP P2: Qwen3-ASR expansion, dedicated external switch/eye-gaze accessories beyond OS-level accessibility, pictogram input, care-team sharing, FR-088 passphrase-encrypted export, personalized TTS / voice preservation with explicit consent (no voice cloning), automatic learned ranking, optional peer-to-peer sync. Tracked in [POST-MVP-backlog.md](POST-MVP-backlog.md).
