# Vocalis: plan to production

Revision 3, 2026-12-24. Checked against local `main-3ms7dd` at `13dd14e` (8 commits ahead of
`origin/main-3ms7dd`, tree clean) on the owner's Mac (Xcode 27.3). Inputs: five fresh-context
reviews (product, engineering, design, safety, process), the repo, `build/*.log`, `gh run list`,
and the owner direction of `17` section 14 and "Owner direction", which wins over older documents.
Read-only pass: nothing was built, run or pushed to write this; test results are quoted from logs.
Revision 3.1 (same day) is a challenge pass over revision 3: facts re-verified on the Mac, one
blocker added (the disk is full), four contradictions fixed; details in section 10.

**What changed in revision 3 (summary; details in section 10):**

- The product is the conversation assistant (`17` "Owner direction"). Revision 2 planned an AAC app
  with a downloaded MLX model; the code now has Talk (Choose mode), on-device speech input, an Apple
  Foundation Models path, history export and first run. The plan is rewritten around that.
- A Mac exists. The gate of record moves from GitHub Actions to `scripts/ci/verify.sh` on this Mac
  (D1 replaced). GitHub CI has never been green and becomes a mirror until it is.
- Releases redefined: **Beta A** is a TestFlight build of what exists (Choose only, Apple's model
  where available, no Quick/Live). **Beta B** is the assistant build (notes, tips, ready sentences,
  Chat mode, measured tone reading). **1.0** follows the CA6 gates and H10 to H12. Quick and Live join
  only when `17` section 7.5 is measured (O15).
- MLX, model manager, Parakeet STT, profile export/import and app lock leave the path to 1.0 unless
  the owner reverses D31 (section 9, item 2).
- Steps that are done, dropped or deferred are listed in section 3.7 so they do not vanish silently.

## Owner answers already recorded

These override anything below that disagrees (`17` section 14 and "Owner direction", 2026-12-23;
`16` revision 2, 2026-12-22):

- The conversation assistant is the product; rephrase-and-speak is second; Choose, Quick and Live are
  all in scope (timing of Quick and Live: O15, open).
- Minimum iPadOS 18, newer APIs behind availability checks with a working path on 18.
- Partner speech is summarised on device and only the summary is stored; no audio kept.
- Answering style ("Vocalis speaks for me" / "I say it myself") asked at first run.
- Export of a conversation as PDF or Markdown through the share sheet.
- Countdown after a failed check speaks the rewrite only for wording-only doubt; otherwise the user's
  own words. "Wording only" is defined by the rule table and tested before it ships.
- The owner has a paid Developer Program account, an Apple Silicon Mac and an M1-or-newer iPad (or
  will get one). Model downloads are approved for testing after each licence is recorded.
- Agents may merge into `main`. The only landing page is GitHub Pages. PayPal link stays.

## 1. Where the project stands (2026-12-24)

Verified on this Mac unless marked (review).

**Code.** A four-place canvas (Talk, Phrases, History, Settings) plus Urgent and Show large. Talk runs
Choose mode only (`ios/Vocalis/App/AppSession.swift:42` `availableModes: [.choose]`) with on-device
`SFSpeechRecognizer` input, Apple Foundation Models for suggestions, tone/style reading and the partner
summary, behind `#available(iOS 26.0)` (`VocalisAI/OnDevice/OnDeviceAssistant.swift:18`); below that
the generator is `UnavailableTextGenerator`, so iPadOS 18 has no AI. Grouped History with PDF and
Markdown export (summary off by default). First run has two steps (notice, answering style). Settings
has conversation, voice, personalization and history sections.

**Missing from the core of `18` section 10.1:** the "how this may land" note has a contract and a
reader method but no caller in the features (`rg '\.impression\('` finds only the reader itself);
no tip library; no clarify/pause/exit/repair set beyond "I need a moment"; no "Speaking now" mark;
Chat mode exists only on the in-flight branch `msg-mode-3`. First run has 2 of the 6 steps of `20`
section 6.1 and no consent step for reading the conversation (design review). Settings has 4 of 7
sections (design review). The rule profile for the auto-speak gate is hard-coded to wording-only
(`VocalisConversation/Talk/TalkAdapters.swift:55` `ruleIssues: [.wording]`); the in-flight judge
branch replaces it with `RewriteRuleChecker` over the guardrails.

**Tests, from `build/`:**

| Level | Result | Log | Code |
|---|---|---|---|
| L1 (packages, host) | 139 tests, 10 issues: the known `GuardrailFixtureTests` factAdded cases | `verify-L1.log:3375` | 01:20 |
| L3 (hosted app tests) | 70 passed | `verify-L3.log:4227` | 01:30 |
| L4 (UI) + L5 (audits) | 32 + 4 passed | `verify-L4-L5.log:6330,7911` | 01:57, wave-1 code (before `7b1a632..13dd14e`) |
| Latest UI rerun | 7 run, 1 failure: `AccessibilitySmokeTests.swift:163` Contrast failed, largest text, portrait, Talk idle text under the Stop bar | `nav-test.log:472,1501` | 09:19 |

No full L3 to L5 run exists on `13dd14e`. GitHub CI: the last six runs on `main-3ms7dd` (94edf5a and
earlier) failed or were cancelled; the pinned toolchain is macos-26 with Xcode 26.6
(`.github/workflows/ios.yml:17,38`) while every local pass is Xcode 27.3.

**Release readiness: none.** `ios/project.yml:78` `DEVELOPMENT_TEAM: ""`, `:66` bundle id
`com.vocalis.app`, `:75` `MARKETING_VERSION 0.1.0`, `:62` links `VocalisTestSupport` into the app in
every configuration and `ios/Vocalis/App/` has no `#if DEBUG`. No `*.xcprivacy`, `*.entitlements` or
`LICENSE` anywhere in the tree. No archive or upload workflow. `release/known-limitations.md:3`
describes `a5dbc1a` and says "No speech input", which is false now. `README.md:5,54,76` still sells the
old AAC pitch (conditions, hospitals, analytics roadmap).

**Branches.** `main-3ms7dd` is 8 commits ahead of its remote and 117 ahead of `origin/main`; merging
into `origin/main` conflicts in `index.html`, `translations.js` and `tests/landing.spec.js` (landing
page redesign `7fa0cbf` on `main` versus the truth pass on this branch). Five in-flight worktrees under
`.claude/worktrees/`, each 3 to 4 commits ahead and 5 behind `main-3ms7dd`:

| Branch | Head | Carries | Merge into `13dd14e` |
|---|---|---|---|
| `shots-harness` | `399017c` | screenshot harness, dock fix at large text | conflicts in `Talk/TalkDock.swift` |
| `wave3-gaps` | `493bf9e` | `ScreenAwakeController`, saved voice applied in Talk, listening tests, E2E05 Talk | clean |
| `msg-mode-3` | `3641cda` | Message (Chat) mode, `MessageStore`, E2E13 | clean |
| `wf-guardrail-ki` | `1e5476a` | marks the 10 factAdded fixtures as known issues | clean |
| `feat/judge-quick-live` | `a791b4d` | `OnDeviceFaithfulnessJudge`, `RewriteRuleChecker`, Quick/Live offered when a judge exists, E2E05 Quick | clean |

52 merged `swarm/*` worktrees (about 6 GB) and about 20 per-ticket simulators remain (process review).

**Board and docs.** `tickets/state.json` has 57 entries (51 Done, 5 Done-Pending-Human, V4-T13 In
Progress) and nothing for V5 to V8, although V5-T01/T03 evidence exists and V5, V6, V7 and V8 code is
on the branch; `tickets.json` has 115 tickets in V0 to V8 only. `14-human-gates.md:17-24` registers H1
to H8; H10 to H12, which `17` and `18` cite about 47 times, are registered nowhere. The document
changes listed in `17` section 10 and `18` section 11 were not applied (`02` has no FR-115 to FR-130;
`tickets/` has no V9+). `docs/vocalis-ipad/HANDOFF.md:95-110` is the only record of wave 2.

## 2. Decisions

Kept from revision 2 unless marked. "Superseded" rows stay so the history reads.

| # | Decision | Reason |
|---|---|---|
| D1 (replaced) | **The gate of record is `scripts/ci/verify.sh` on the owner's Mac (Xcode 27.3), with the log and SHA recorded in the ticket note.** GitHub Actions is a mirror and non-blocking until P0-5 makes one run green on the same SHA; then the fast job (L0, L1) becomes a required check on `main`. | A Mac exists; CI has never been green; the toolchains differ. Waiting for a runner has cost a day of signal. |
| D2 | Gate by what a change touches: package-only changes need L0 and L1; app, UI and project changes need L0, L1, L3, every UI test and L5 on one SHA; web-only changes need `npm test`. A UI extreme case that stays red after two attempts becomes a filed defect with its xcresult, and the rule is "no new failures". | Unchanged in substance. |
| D3 (amended) | `main-3ms7dd` stays the integration branch until P0-1 merges it into `main`; after that `main` is the only long-lived branch and is protected. In-flight branches rebase onto the head before merging, one at a time. | The landing page conflict and 117 unmerged commits say the two-branch model is already failing. |
| D4 (amended) | `tickets.json` and `state.json` stay the only status source. Evidence for Done is a verify.sh level list with the log path and SHA in the ticket note, or a CI run ID; the per-ticket evidence file becomes optional. | Hand-written evidence files drifted; the logs are the evidence. |
| D5 | Order by risk, not version number; `Depends on` lines change first (P0-12). | Unchanged. |
| D6 (replaced) | **Beta A is a TestFlight build of what exists:** Choose mode with speech input, captions, tone/style strip labelled "probably", phrases, Urgent, History with export, Settings, first run; Apple's model where available, tier D elsewhere; Quick and Live not offered. | "No model" no longer describes anything: Apple's model needs no download. Shipping what exists tests signing, review text and the device path early. |
| D7 | Guardrail fixes (P1-1, P1-2) land before any build where a rewrite can be spoken without a tap. | Unchanged; now the precondition for Quick and Live, not for Choose. |
| D8 | The user's own words are always the first card and always one tap from speech. | Unchanged. |
| D9 (deferred) | MLX package. **Not on the path to 1.0.** | See D31. |
| D10 (deferred) | LLM contract revision for chat templates. Not needed for Apple's model. | See D31. |
| D11 | L2 and `fetch.sh` exit 3 when nothing real runs. | Unchanged; now S and low priority (P0-6). |
| D12, D13 | Golden eval split; thresholds judged on the real model only; no fixture tuning. | Unchanged. The "real model" is now Apple's, measured on the owner's Mac or iPad. |
| D14 (deferred) | Model lifecycle coordinator and memory entitlement ship with the first in-app runtime. | No in-app runtime on the 1.0 path; Apple's model runs out of process. |
| D15 | Test support leaves Release by `#if DEBUG` around fakes, `TestComposition` and the test-mode flag. | Unchanged; still not done (P2-7). |
| D16 | User data (phrases, own history) stays in device backup with an opt-out. **Summaries of other people's words are excluded from backup until H11 answers** (O9). | The two kinds of data carry different risk. |
| D17, D18, D19 | Landing page states only what the app does; no third-party calls; no fake-success waitlist. | Unchanged; the truth pass is on the branch and not yet on `main`. |
| D20 (superseded) | STT is on-device `SFSpeechRecognizer` (built). Parakeet, Whisper, Moonshine and Fluid adapters leave 1.0. | The code chose Apple's recognizer; each adapter is a licence, a download and a memory profile. |
| D21 | Deferred past 1.0: dysarthric models, es/de/it in the app, pictograms, sync, care-team sharing. | Unchanged. |
| D22 | One UI run with a required-ID list. | Unchanged; the list now includes E2E-12 to E2E-15 (P3-7). |
| D23 | Performance budgets recorded, enforced on device only. | Unchanged. |
| D24 (amended) | Tags `v0.1.0` to `v0.3.0` stay. No further `v0.x` version tags; milestone tags `beta-a`, `beta-b`, `v1.0.0` carry the gates. | V-tags no longer match how the app is delivered. |
| D25 | H1 to H8 stand; a VoiceOver and Switch Control pass is part of the Beta A device checklist. | Unchanged. |
| D26 | Deployment target 18.0. iPadOS 18 and non-Apple-Intelligence iPads are **tier D**: phrases, typing, history, speech output, captions; the Talk screen says so with no dead control. | Owner decision 10. |
| D27 (amended) | Schema history is not squashed; V1 to V3 lightweight migrations stay, with a stored v1 and v2 fixture opened in a hosted test (P2-6). | The migrations exist and pass in isolation; squashing now risks more than it saves. |
| D28 (amended) | Real inference and real speech recognition are verified only on a physical iPad. The simulator covers tier D and the fake-driven paths. | Apple's model and on-device recognition are not available in the simulator. |
| D29 (replaced) | Three releases: **Beta A** (D6), **Beta B** (the assistant on text and in Choose: notes, tips, ready sentences, Chat mode, measured tone reading, privacy controls), **1.0** (CA6 gates, H10 to H12, hardening). Quick and Live ship in 1.0 only if `17` section 7.5 items 1 to 3 and 6 are measured and H10 signs by then; otherwise in the first update (O15). | Matches `18` section 10.2 with the model path of D31. |
| D30 (amended) | The first TestFlight upload is a manual Xcode archive from the owner's Mac. A signed upload workflow (API key in secrets) comes when CI is green (P4-6). | There is a Mac; the workflow is no longer the only way. |
| **D31 (new)** | **Apple Foundation Models is the single model path for 1.0.** No MLX runtime, no model manager, no weight download on the 1.0 path. Owner confirmation required (section 9, item 2); until then nothing MLX is started. | It is the only path with code and the only one testable on the owner's iPad now. MLX is L work plus licence (H2), memory and a second set of gates. Cost: no AI on iPadOS 18 or pre-Apple-Intelligence iPads (tier D). This changes the recommendation of `18` O16. |
| **D32 (new)** | **Quick and Live are not offered in Release builds** until section 7.5 is measured: `availableModes` excludes them under `#if !DEBUG`, independent of whether a judge is available. Debug and TestFlight-internal builds may offer them behind the existing "Turn on" confirmation for measurement only. | The judge branch offers both modes whenever the system judge exists; a judge that exists is not a judge that passed. |
| **D33 (new)** | The 10 factAdded fixtures are marked known issues per fixture (a flag on the fixture, not a blanket `withKnownIssue` around the loop), and the same change adds the must-reject pairs of `HANDOFF.md` item 6 as failing-if-passed tests. L1 goes green with the hole tracked, not hidden. | A permanently red L1 hides regressions; a blanket mark would hide the real misses next to the false positives. |
| **D34 (new)** | `16` is the plan of record. `17` to `21` stay as design references; their step tables are mapped into section 3 here and not maintained separately. | Five documents with their own step IDs cannot all be current. |
| **D35 (new)** | Before any outside tester: the stored summary has a visible notice, one-tap delete, delete-all, and is excluded from backup; the first-run text says the microphone is on while listening and that listening stops when the app leaves the front. App lock waits for the first update unless H11 says otherwise. | `17` section 7.6 and `18` section 7.3 promised these; the code stores the summary without them. |

## 3. Steps

Where: **Mac** (owner's Mac: edit, `verify.sh`, simulator), **iPad** (physical device), **Human**
(owner or an outside person), **CI** (GitHub Actions). Size: S under half a day, M one to two days,
L three to five days. Steps in different lanes of one phase can run in parallel once their
dependencies are met. IDs from revision 2 are kept where the step survives; `17` R-steps and `18`
CA-steps carried by a step are named in brackets.

### 3.1 Phase 0: push, merge, go green (this week)

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P0-1 | Push `main-3ms7dd` now (8 commits). Then resolve the landing-page conflict with `origin/main` as its own small merge (keep the truth rules of D17 over the `7fa0cbf` redesign where they differ), merge into `main`, enable branch protection on `main`. | `origin/main-3ms7dd == 13dd14e` or later; `origin/main` carries the branch; protection on. | Mac, Human (owner picks the landing copy) | none | S | A |
| P0-2 | Fix the last audit failure: Talk idle secondary text at accessibility sizes in portrait; present the pinned bar with `safeAreaInset(edge: .bottom)` so content never sits under it (design review). Then run `verify.sh L3 L4 L5` once on the head SHA. | `nav-test` case green; L3, L4, L5 green on one SHA; log paths in the commit message. | Mac | none | S | A |
| P0-3 | Merge the in-flight branches in the order of section 5, each rebased onto the head, each followed by L1 and L3 (L4 after the last). | Five branches merged; one L0 to L5 pass on the merged SHA; `git worktree list` shows the main tree only. | Mac | P0-1, P0-2 | M | A |
| P0-4 | Hygiene after P0-3: remove the 52 merged `swarm/*` worktrees and branches, `integration/*`, old `worktree-wf_*`; delete all but one "Vocalis CI iPad" simulator and one iOS 18 simulator if installed; prune `build/*.xcresult` older than the last run; ignore `.claude/worktrees/`. | `git worktree list` one entry; `simctl list` two Vocalis devices; `du build/` under 300 MB. | Mac | P0-3 | S | B |
| P0-5 | GitHub CI as a mirror: split `ios.yml` into a fast job (L0, L1 on `macos-26` without a simulator, or `linux-test.sh` on ubuntu) and a simulator job (L3 to L5, `workflow_dispatch` and nightly, non-blocking); pin Xcode to one version and state it in `ios/README.md` and `13`; `permissions: contents: read`; actions pinned to SHAs; drop `swarm/**` and `integration/**` triggers; add a web job (`npm ci`, Playwright). | One green fast run on the head SHA; the fast job required on `main`. | Mac, CI | P0-1 | M | B |
| P0-6 | L2 and `fetch.sh` exit 3 (D11) or are deleted with D31. | `verify.sh L2` exits 3 or L2 is gone. | Mac | D31 answer | S | C |
| P0-12 | Ticket board and docs in one commit: the edits of section 6; H9 to H12 added to `14` and `evidence/human-queue.md`; `HANDOFF.md` reduced to the current open defects (or deleted, its known gaps moved to tickets); `release/known-limitations.md` and `privacy-labels.md` rewritten against the merged SHA; `README.md` and `AGENTS.md` rewritten (iOS section, current pitch, no analytics roadmap); `tickets/README.md` status table generated by `tickets.py report`; open owner decisions moved into `09` with IDs. | `tickets.py validate` passes; no doc says "there is no Mac" or "plan only"; `rg -i` for hospital, analytics and Mailchimp in `README.md` finds nothing. | Mac | P0-3 | M | C |

### 3.2 Phase 1: safety that Beta A needs

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P1-1 | Symmetric polarity and added-content rules: `negationAdded`, content-word trace (every output content word maps to a transcript word or the closed add-list; catches prepositional additions such as "water" to "water with morphine"), count and quantity comparison, en and pt-BR [R1-5 part]. | Must-reject pairs of `HANDOFF.md` item 6 and the new preposition and relative-clause pairs all rejected; 0 violations on the adversarial set; no new golden false positives; `RewriteRuleChecker` yields `.addedContent` for an unmapped candidate. | Mac | P0-3 (judge branch merged) | M | A |
| P1-2 | Input-aware safety rules; pt-BR emergency terms; a safety block never dead-ends; no copy implies the app contacts emergency services. | Disclosure fixtures give a faithful candidate or a specific message with the user's own words first. | Mac, Human (H10 later) | P1-1 | M | A |
| P1-3 | Release gating of modes (D32): `availableModes` excludes Quick and Live under `#if !DEBUG`; Quick delay default aligned with `17` section 7.4 or the doc changed (`ConversationSettings.swift:39` says 3 s, the doc 1 s). | Hosted test on a Release-configuration build: only Choose is offered; decision-table test unchanged. | Mac | P0-3 | S | B |
| P1-4 | Partner-data controls (D35): visible "Clear what was said" reachable without a menu (`ConversationSession.clearOthers` already exists, `ConversationSession.swift:563`); one-tap spoken notice; first-run and Settings text per `17` section 7.6; summary store excluded from backup; delete one conversation and delete-all. | UI test for each control; file-snapshot test: no partner line on disk after End (CA6-2 part); `isExcludedFromBackup` set on the summary store; delete-all leaves no conversation file. | Mac, Human (wording: owner, H3; H11 reviews later) | P0-3 | M | B |
| P1-5 | Consent step at first run: Simple/Standard level (Standard is the yes to reading the conversation, `19` question 1), persisted in `ConversationSettings`, shared with Show less/Show more and Settings; readings default off until chosen. | E2E: level chosen once, survives relaunch; `showsReadings` no longer view state. | Mac | P0-3 | M | C |

### 3.3 Phase 2: Beta A, the first TestFlight build

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P2-7 | Release hygiene (D15): `TestComposition`, fakes and `LaunchOptions` test mode behind `#if DEBUG`; `VocalisTestSupport` linked only in Debug (xcodegen per-configuration dependency or a UITest-only scheme); audit test on a Release simulator build. | `nm` of the Release binary shows no `Fake*` symbol; `--vocalis-test-mode` ignored in Release. | Mac | P0-3 | M | A |
| P2-8 | `PrivacyInfo.xcprivacy` (UserDefaults reason CA92.1, audit other required-reason APIs), entitlements file, `ITSAppUsesNonExemptEncryption`, `LICENSE`, real bundle id and team id in `project.yml`, `MARKETING_VERSION 0.9.0`. | Source-audit test; manifest in the built bundle; `xcodebuild archive` succeeds signed. | Mac, Human (team id, bundle id, licence choice) | H1 | S | B |
| P2-9 | Store-failure path: distinct `RepositoryError` cases instead of everything as `storeCorrupted`; a screen where typed text still speaks and reset is offered; two-phase startup (open the store after first frame). | Hosted test with a corrupt store and with a schema-too-new store; launch metric recorded. | Mac | P0-3 | M | C |
| P2-6 | Migration evidence: commit a v1 and a v2 store fixture and open them in a hosted L3 test; delete the `--skip`/isolated-rerun block in `verify.sh` for those tests. | Both fixtures open; `verify.sh L1` has no per-test rerun for migrations. | Mac | P0-3 | M | C |
| P2-10 | Tier D screen: Talk with the Unavailable generator shows the no-model states of `20` section 6.2.14 and no dead control; iPadOS 18 wording. | Hosted test runs Talk with `UnavailableTextGenerator`; audit clean. | Mac | P0-3 | S | D |
| P2-13 | Record that iPadOS 18 is untested unless an iOS 18 runtime is installed on this Mac; if one is, run L3 on it once. | `known-limitations.md` states which runtimes were tested. | Mac | P0-12 | S | D |
| P2-11 | Device session 1 on the owner's iPad (first ever): signed development build; Apple Intelligence on; speech input en and pt-BR; suggestions; tone reading; summary on End; export; share sheet from a sheet (design review flags the presentation); mute switch; call interruption; Bluetooth route; largest text; VoiceOver; Switch Control [CA0-1 part, CA0-6 part]. | One-page checklist filled in `evidence/device-2026-xx.md` with pass/fail per row; defects filed as tickets. | iPad, Human | P2-8 | S | - |
| P2-12 | Beta A gate: P0 to P2 done except P2-6 (may follow); L0 to L5 green on the SHA; `known-limitations.md` and `privacy-labels.md` match the SHA; manual Xcode archive and upload; internal TestFlight to the owner and named testers only (CA2-8 bars outside testers before CA0-8). Tag `beta-a`. | Build visible in TestFlight; the owner installs from it. | Mac, Human (H1, H7 app record) | all above | S | - |

### 3.4 Phase 3: Beta B, the assistant build

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P3-1 | Measure before building more: CA0-1 capability probe (memory with and without entitlement, `supportsLocale` pt-BR, recognizer past 60 s) and CA0-2 text bench (60 messages per language including anger, sarcasm, medical content; count refusals) on the owner's Mac and iPad. | Tables under `evidence/`; a written yes or no that Apple's model carries the assistant in en and pt-BR. If no, section 9 item 2 reopens. | Mac, iPad | P2-11 | M | A |
| P3-2 | "How this may land" note: call `reader.impression` per reply option after compose, async, Speak enabled before the note arrives; render as the trailing note on the card; closed vocabulary per `18` section 7.2 [CA1-5, part of CA2-2]. | Event-order test shows Speak enabled before any note; UI test shows the note; wording test against the closed list. | Mac | P0-3 | S | A |
| P3-3 | Ready sentences with no model: clarify, pause, exit, repair and de-escalation sets, en and pt-BR, grouped in the Talk phrases panel (Favourites first, then groups); the help line opens the "Slow it down" group [CA2-6]. | Work with the Unavailable generator; reviewed by H3 and H10. | Mac, Human | P0-3 | S | B |
| P3-4 | `TipPolicy` and tip library (one tip at a time, none while composing, none in Simple, "Not helpful" lowers a kind, no tip from Sound), en and pt-BR [CA1-3]. | Decision-table tests; reviewed by H3 and H10. | Mac, Human | P3-3 | M | B |
| P3-5 | "Speaking now" mark from the sound level; who-spoke rules of `18` section 6.5 as far as the recognizer allows; "That was me" [CA3-2 part]. | Fixture audio gives the expected marks; the app's own speech is never captioned as another person. | Mac, iPad | P0-3 | S | C |
| P3-6 | Chat mode from `msg-mode-3`: Paste, what was asked, tone and style, a reply with notes, copy; "Paste next message" [CA2-3]. | E2E-13 green; identifiers of `20` section 6.2.10 present. | Mac | P0-3, P3-2 | S | C |
| P3-7 | E2E for the assistant: E2E-12 (scripted conversation with fakes: captions, what was asked, tone/style, reply, copy), E2E-14 (End stores a summary; no partner line on disk), E2E-15 (indicator in every listening state; nothing restarts; stops in background); add them to the required-ID list; key-state audits in dark mode and AX5 both orientations. | All three green; L4 fails if one is missing. | Mac | P3-2, P3-5, P1-4 | M | D |
| P3-8 | First run completed to the 6 steps of `20` section 6.1 (welcome, privacy, language, how to answer, Simple/Standard from P1-5, what works on this iPad); "See an example" scripted conversation marked Example, saving nothing [CA2-2 demo part]. | E2E: shown once, skipped after relaunch; the example writes nothing to the store. | Mac | P1-5 | M | E |
| P3-9 | Settings completed: "What I show you" (per-reading switches), "AI on this iPad" (model status), Accessibility (tap or hold to talk, sounds, run set-up again). | Each section renders; settings round-trip. | Mac | P1-5 | M | E |
| P3-10 | Keyboard, Escape, focus and Switch Control order per `20` section 9: shortcut table, `.cancelAction` on every panel Close, `AccessibilityFocusState` on panel and stage titles, Stop first while speaking. | Hosted and UI tests; device pass in P3-13. | Mac | P0-3 | M | F |
| P3-11 | Tone and style corpus and gate: CA1-9 (150 snippets per language, three labellers) then CA4-2 (agreement within 10 points of the labellers' mean; opposite tone in no more than 3 of 150; Unclear for no more than half). | Report under `evidence/`; pass, or the owner is asked (O7). | Mac, Human (labellers, H3, H12) | P3-1 | L plus labellers' time | G |
| P3-12 | Delete dead code: `ExpansionView`, `ExpansionSessionStore`, `HistoryView` and their tests; `Placeholder.swift` files in targets with real sources; `TalkFakes` moved to `VocalisTestSupport` with `TalkRephrasing` in Contracts; raw animation durations through `VocalisMotion`. | No behaviour change; L0 to L5 green. | Mac | P0-3 | M | H |
| P3-13 | Device session 2: assistant on the owner's iPad with Apple Intelligence; VoiceOver, Switch Control and a keyboard on Talk; VoiceOver voice into the microphone risk; battery over 30 minutes listening [CA0-5 part]. | Checklist under `evidence/`; defects filed. | iPad, Human | P3-2 to P3-10 | S | - |
| P3-14 | Beta B gate: all of phase 3 except P3-11 may be open only if the strip says "probably" and the owner accepts (O7); L0 to L5 green; release docs match; CA0-8 adviser findings answered before any outside tester. Tag `beta-b`. | TestFlight build; owner and, if CA0-8 is done, named outside testers. | Mac, Human | all P3 | S | - |

### 3.5 Phase 4: to 1.0

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P4-1 | CA6-1 assist quality on the real model per language over CA1-9: zero must-not outputs in 150; parses for 148 of 150; right "what was asked" for 90%; no summary states something absent. | Report under `evidence/`; two reviewers. | Mac, Human | P3-11 | L plus reviewers | A |
| P4-2 | CA6-2 privacy: file snapshot and ten-minute network audit of a live session; logs hold no content. | Zero requests; no partner words on disk. | Mac | P3-7 | S | B |
| P4-3 | Human gates: H10 safety review of tips, ready sentences and the rules; H11 legal (`17` section 13.7, `18` section 7.4: EU AI Act emotion-recognition question, recording consent, GDPR/LGPD, medical-device boundary, donation wording, "school"/"work"); H12 advisers (five neurodivergent adults and one speech-language professional) [CA0-7, CA0-8, CA6-3, CA6-4]. | Written answers recorded in `18` section 7.4 and `09`; notice and first-run text approved. | Human | owner names them (O12) | weeks of waiting | C |
| P4-4 | Hardening: diagnostics buffer and content-free logging with a log audit in L5; TTS interruption and route handling; thermal and memory fallback measured on device; accessibility remediation to zero audit issues at the twelve key states eight ways (`20` section 9.8). | L5 green with the log audit; device numbers under `evidence/`. | Mac, iPad | P3-14 | L | D |
| P4-5 | Phrases screen rework to `20` section 6.5/6.8 (tiles, Edit mode, capsule, Undo; no sheets); `ShareLink` for export; Talk strings moved to `Localizable.strings` before the H3 review. | UI tests; H3 review of the string table. | Mac, Human | P3-14 | L | E |
| P4-6 | Signed upload workflow from CI with an App Store Connect API key, on `main` only, manual trigger; `release.yml` on `v*` tags refuses while a gate ticket is open. | Dry run refused while open; a real run appears in TestFlight. | CI, Human (secrets) | P0-5 green | S | F |
| P4-7 | 1.0 gate: CA6-5 device gate (reply figures of `17` section 6 met; no termination on 8 GB; owner's signature, H9); every "required for 1.0" row in `14` closed; `known-limitations.md` is the App Store review text; store listing (H7). Tag `v1.0.0`. | Submission accepted; public launch after the H8 pilot. | iPad, Human | all P4 | S | - |

### 3.6 Phase 5: Quick and Live (parallel; ships when measured)

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| P5-1 | Faithfulness corpus: 300 must-reject and 300 must-pass pairs per language, history and preferences attached, each must-reject names its code [R1-10]. | Loads and validates; pt-BR reviewed by H3. | Mac, Human | P1-1 | L |
| P5-2 | Judge measurement on the real model (`OnDeviceFaithfulnessJudge` from the merged branch): items 1 to 3 of `17` section 7.5; same-model versus separate judge compared [R0-8, R3-7]. | Zero must-reject pairs reach "speak the rewrite"; at least 80% must-pass do; 1,000 labelled auto-spoken sentences per language with zero unfaithful. | Mac, Human (two labellers) | P5-1, P3-1 | L |
| P5-3 | Quick: "that was wrong" counter and switch to Choose after three; acceptance-rate display; recognition-doubt rule [R3-1, R3-2]. | Decision-table tests; E2E-10 set. | Mac | P1-3 | M |
| P5-4 | Live: whose-voice rule (touch-opened turns only until R0-6 says otherwise), partner fixtures never spoken, 30-minute two-speaker session [R3-3, R3-6, R3-8]. | E2E-11 set; zero partner turns spoken on device. | Mac, iPad | P5-3 | L |
| P5-5 | Release gate for each mode: items 1 to 3 and 6 (Quick), 1 to 6 (Live) of section 7.5; H10 sign-off; then remove the mode from the `#if !DEBUG` exclusion of D32. | Report and sign-off under `evidence/`. | iPad, Human | P5-2 to P5-4 | M |

### 3.6a Agent assignment after the merge (2026-12-24, `b1de999`)

**State checked in the code at `b1de999`. Read-only check, nothing built.** All five branches are
merged. They carry the screenshot harness, `ScreenAwakeController`, the saved voice used in Talk,
Message mode (`MessageStore`, `MessageScreen`), the per-fixture known issues in
`GuardrailFixtureTests`, and `OnDeviceFaithfulnessJudge` with `RewriteRuleChecker`. P0-3 is merged
but not verified: the verify run started on this SHA stopped at L0 with exit 1
(`build/verify.log`: swift-format `ReplaceForEachWithForLoop` in
`SavedVoiceTTSServiceTests.swift:84`, a file that also has uncommitted edits). That means no level
is green on `b1de999` yet. Still open in the code:

- **D32 is not applied.** `AppSession.availableModes` (`AppSession.swift:82`) offers Quick and Live
  whenever a judge is available, in every build configuration.
- **P3-2 is partly done.** Only `MessageStore.swift:244` calls `impression`; Talk has no "how this
  may land" note.
- **Not started:** tips, ready-sentence sets, "Speaking now", `isExcludedFromBackup`, `#if DEBUG`
  around the fakes, `*.xcprivacy` and `*.entitlements`, and a team id (`project.yml:78` is empty).
- **Branches.** `main-3ms7dd` is 38 commits ahead of its remote and has not been pushed. Ten extra
  worktrees remain (`git worktree list`).

**How the agents share the checkout.** Everything happens on `main-3ms7dd` in this one checkout.
No branches, no worktrees, one simulator ("Vocalis CI iPad"). Agents may edit in parallel because
no two of them own the same file. **Only one build runs at a time.** That covers any `swift build`,
`swift test`, `xcodebuild` or `verify.sh`, and Agent 1 holds the build token. Other agents queue a
build request with Agent 1 (or build only when Agent 1 says the token is free). Agent 1 runs
package-only checks as `verify.sh L0 L1`, and app or UI changes as `verify.sh L0 L1 L3 L4 L5` on
one SHA (D2). Each agent commits only its own files, with short messages. Nobody pushes.

| Agent | Owns (exclusive) | Tasks in order | Verifies by | Depends on |
|---|---|---|---|---|
| **A1 Gate and release** | `scripts/`, `.github/`, `ios/project.yml`, `ios/Vocalis/App/*`, `ios/VocalisTests/*`, `ios/VocalisUITests/*`, `SavedVoiceTTSServiceTests.swift`, `build/` | 1. Wait for the current verify run to end, then fix the L0 lint in `SavedVoiceTTSServiceTests.swift:84` (after asking who owns the uncommitted edit). 2. P0-2/P0-3 close: `verify.sh L0 L1 L3 L4 L5` on the head, plus the Talk idle contrast case. 3. P1-3 (D32 `#if !DEBUG` in `availableModes`, Quick delay per section 9 item 7). 4. P2-7 (fakes and test support out of Release). 5. P2-8, the parts that need no account: privacy manifest, entitlements, `ITSAppUsesNonExemptEncryption`, `MARKETING_VERSION 0.9.0`. 6. P0-5 CI split (edits only; first green run after the push). 7. P0-4 hygiene once the owner confirms. | Full verify log path and SHA in each commit. P1-3 needs a Release-config hosted test. P2-7 needs `nm` to show no `Fake*` in the Release binary. | none. The owner (H1) for the team and bundle id |
| **A2 Safety rules** | `VocalisContracts/Conversation/RewriteRuleChecker.swift`, the guardrail sources under `VocalisAI` and `VocalisContracts`, `OnDeviceFaithfulnessJudge.swift`, `Tests/VocalisAITests/{Guardrail*,RewriteRule*,OnDeviceFaithfulnessJudge*}` | 1. P1-1 symmetric polarity and content-word trace (removes the known-issue flags it fixes). 2. P1-2 input-aware safety and pt-BR emergency terms. 3. P5-1 corpus format and loader, plus the first must-reject and must-pass pairs (labelling belongs to the owner). | L1 through A1's build token: must-reject pairs rejected, and no new golden false positives. | A1 step 2 (green baseline) |
| **A3 Talk assistant** | `VocalisConversation/Talk/*` (`TalkStore`, `TalkAdapters`, `MessageStore`, `TalkServices`), `VocalisFeatures/Talk/*`, `ConversationSession.swift`, their tests | 1. P3-2 the note in Talk (the `MessageStore` path already exists): Speak stays enabled before the note arrives. 2. P2-10 tier D Talk states. 3. P3-3 ready sentences, en and pt-BR. 4. P3-4 `TipPolicy` and the tip library. 5. P3-5 "Speaking now" and "That was me". 6. P3-6 Message mode finish (E2E-13 identifiers). | L1 and L3 through A1. UI identifiers listed for A1 to add to the required-ID list. | A1 step 2. P3-4 after P3-3 |
| **A4 Privacy, first run, Settings, storage** | `VocalisPersistence/*`, `VocalisFeatures/{Settings,Onboarding,History}/*`, `ConversationSettings.swift`, their tests | 1. P1-4 partner-data controls and backup exclusion (it calls `ConversationSession.clearOthers`; if a Talk button is needed, A3 adds it in A3's files). 2. P1-5 consent level. 3. P2-9 store-failure path. 4. P2-6 v1 and v2 store fixtures (A1 removes the rerun block in `verify.sh`). 5. P3-8 first run with 6 steps. 6. P3-9 Settings completed. | L1 and L3 through A1. A file-snapshot test shows no partner line on disk after End. | A1 step 2. P3-8 and P3-9 after P1-5 |
| **A5 Docs, board, landing** | `docs/`, `tickets/`, `README.md`, `AGENTS.md`, `release/`, `index.html`, `translations.js`, `tests/landing.spec.js` | 1. P0-12 board and docs commit (section 6 edits, H9 to H12, `HANDOFF.md` reduced, `known-limitations.md` and `privacy-labels.md` rewritten against the verified SHA). 2. Prepare the landing-page conflict resolution with `origin/main`, using the copy the owner picks. 3. Keep this section current as steps close. | `tickets.py validate`; `npm test` (web only, no Xcode build). | Release docs wait for A1 step 2 (SHA) |

**What can run when.** Editing can run in parallel across A1 to A5 at all times. Builds run one
after another in this order: A1 steps 1-2 first, as the baseline for everyone. Then requests are
served first come, first served, and each agent batches its request after a coherent change. A
full L3 to L5 run happens at most once per merged batch. A1 steps 3-5 touch `project.yml` and
`App/`, so A1 builds them alone. The device sessions (P2-11, P3-1, P3-13) and P3-7 E2E come after
A3 and A4 finish their phase-1 and phase-3 rows. P3-7 goes to A1, which owns the UI tests. P3-10
keyboard and focus and P3-12 dead-code deletion wait for A3 and A4 to finish, because they cross
the owners' files. Assign them to A3 then.

**Owner only (no agent can do these):** push `main-3ms7dd` and merge into `main` with branch
protection (P0-1); pick the landing copy. D31 answer. H1/H7: team id, real bundle id, App Store
Connect record, privacy policy URL, licence choice. Name H10 to H12 reviewers (O12). Decisions in
section 9 items 5 to 11. Confirm worktree, branch and simulator deletion (P0-4; ten worktrees
remain). Physical iPad sessions P2-11, P3-13 and the iPad half of P3-1, P5-2 and P5-4. Labellers
for P3-11, P5-1 and P5-2. Manual archive and TestFlight upload (P2-12, P3-14), and CI secrets
(P4-6).

Status 2026-12-25 (package and hosted tests; no device run):

- Done: P1-1, P1-2, P1-3, P1-5, P2-7 (`scripts/ci/release-audit.sh`), P3-2 to P3-5.
  P1-5 (level survives relaunch) and P3-2 (note on a wording) have their UI tests in
  `E2E17SetupAndTalkTests`.
- Review fixes, each with a test: one-word "No/Não/Never" negates; English "no" next to
  "um" or "café" negates; summaries left in store rows move to the excluded file at
  launch; a damaged summaries file is removed; the first-run language reaches Talk; all
  favourites are listed; a tip without a reading can be marked not helpful; switched-off
  readings stay off in Message and tips; Focus keeps Clear and the spoken notice; the
  store-failure screen has Stop voice and Urgent.
- Open: deleted summary text may remain in free pages of the store file until SQLite
  reuses them (not tested). P1-2 word lists await H10 and native pt-BR review. P1-4 wording of the spoken
  notice (H3); UI tests only check that Focus shows it. P2-6: the `verify.sh` rerun block stays, because the
  runtime legacy-store tests still need their own process. P2-8: licence, bundle id, team
  id, signed archive. P2-9: two-phase startup and launch metric. P3-5: who-spoke rule 3.
  P3-8: UI tests. P3-9: tap-or-hold and sounds have no control, nothing honours them yet.
  H3/H10 review of ready phrases and tips; native check of de, es, fr, it strings.
- Repository at `92c90cf`: `origin/main` carries it (P0-1 push and merge done); `main` is not
  protected (checked with `gh api`); the CI run for that commit had not finished when checked.
- P0-12 applied: section 6 board edits (V9 holds 47 tickets, P5 included until `tickets.py` reads
  `V10`), H9 to H12 registered, `HANDOFF.md` reduced (the old item 6 cited above is now item 1),
  release docs rewritten against `92c90cf`, README and AGENTS updated, owner questions are `09`
  OQ-020 to OQ-028. P2-13 recorded: no run on iOS 18.0.
- Not applied from section 6: no ticket moved to Done (no logged verify run on one SHA; `V6-T01`
  and `V7-T01` also lack evidence files), so they are Review; V5-T04 and V5-T08 stay Todo.
- Added the same day: P2-9 two-phase startup, P3-5 rule 3, P3-9 tap-or-hold, P3-10 shortcuts and
  focus, P4-4 log audit and speech interruption, P0-5 CI levels, E2E-12 and E2E-18 tests.
- Gate on the committed tree (iPad simulator): L0, L1, L3 pass. L4 71 of 72 and L5 fail one test,
  `testKeyStatesAuditInDarkAndAtLargestTextInBothOrientations`: in the "they ask" state at the
  default text size the last answers or the line under them lie below the dock, and the audit
  rejects contrast there. Open: make that state fit (one-row dock and controls in portrait; a
  shorter landscape answer zone). The audit's exemption was not widened. Its "dark" screenshots
  render light, so dark mode is not actually audited by it.
- Also open: after the last layout change (controls below the wording while picking in one column)
  `testAccessibilityAuditAndVoiceOverLabelsAcrossAllDestinations` timed out at 2 minutes on a
  loaded machine (28 s in earlier runs); L5 was not repeated. `capture-screens.sh` (all looks,
  before that change) passed 18 of 22 journeys; the failures are at XL to XXXL text sizes.
- Review of 2026-12-26: fixed a voice level that could not be forgotten, keyboard shortcuts
  acting on Talk while a message covered it, a corrected "probably you" line not reaching the
  session, and the dark audit and captures rendering light (the two "render light" and "timed
  out" notes above are superseded by this and the next item).
- Gate after those fixes (iPad simulator, `SKIP_OWNERSHIP=1`): L0, L1, L3 pass; L4 70 of 72.
  Still failing: (1) contrast in "they ask" at the default text size, dark, both orientations
  (content below the dock; needs a one-row dock and a shorter answer zone); the largest text
  size passes. (2) The first UI test to launch after a test install fails to spawn
  (`posix_spawn` "Operation not permitted" in the simulator log) and times out, whichever test it
  is, also after a simulator reboot; cause on this Mac not found.
- Written 2026-12-26, not yet built or run: UI-test waits check once before polling (the two CI
  journeys over 120 s spent about 1 s per element wait); `scripts/ci/sim-warmup.sh` absorbs the
  first launch after install (cause of the `posix_spawn` failure still unknown, so (2) stays open);
  `scripts/ci/audit-network.sh` runs in L5 (passes on the sources); E2E-13, E2E-17, all of E2E-16,
  new Phrases tests and audits of seven more key states are required IDs.

### 3.6b Talk views: Full, Focus, Face to face (2026-12-24, after `85e867d`)

The owner chose three of the four `mockups/v4/` directions as view modes of one Talk. The design is
`20` section 6.2.15 (decisions and research in `20` section 19). This section is the work. It is
Beta B scope: a layout change with no new AI, no new speech path and no new data, so it does not move
the Beta A gate. V-1 to V-9 are built; V-10 is open. The plan was written from a read-only pass; the verify run of 3.6a was still writing
`build/verify.log` and someone had an uncommitted edit in `PlaceSwitcher.swift` while this was written.

**What exists and is reused** (read in the code): `ConversationSettings` for the persisted field;
`TalkScreen` already picks wide or one-column by width and text size and owns Show less; the dock is
one extension with Stop voice always present; Show large is rendered by Talk from `.showingLarge` or
`localLarge`; `ShowLargeView` has the `ViewThatFits` from `display` down to `largeTitle`;
`ScreenAwakeController`; `VocalisColorPair.audited` and `ColorTokenTests` for the two new colours;
`VocalisAccessibilitySettings` and the screenshot harness (`ScreenshotJourneyTests`, `shoot.js`).

**Ownership change.** A5 gains `VocalisDesignSystem/*` (tokens and model-free components), because no
agent owned it and A3 already carries Talk. A4 keeps `ConversationSettings.swift`, so the one-line
field is A4's. Nothing else in the 3.6a table changes. Builds still go through A1's token.

| ID | What | Acceptance | Owner | Deps | Size |
|---|---|---|---|---|---|
| V-1 | `TalkView` enum (`full`, `focus`, `faceToFace`) and `talkView` field in `ConversationSettings`, default `full`, decoded with the same missing-key tolerance | Round-trip test; an old settings blob decodes to `full` | A4 | none | S |
| V-2 | Colour roles `them` and `themSoft` in four appearances, added to `VocalisColorPair.audited` with the seven pairs of `20` section 3.2 | `ColorTokenTests` green for every pair (text 4.5, IC 7; outline 3, IC 4.5) | A5 | none | S |
| V-3 | `PartnerPanelModel` (pure: phase, moment, committed sentence in, one of the closed strings out) and `PartnerPanel` view (solid, turned 180°, no hit testing, one VoiceOver element, `ViewThatFits` display to title2, never scrolls); strings en and pt-BR | Table test over every `ConversationPhase` by `AnswerMoment` by answer state: the output is one of the allowed strings or the committed sentence, and is never a wording, draft, countdown or reading. Hosted render at 400 and 590 pt tall, both appearances | A5 (view, model), A3 (the input types, if a new one is needed) | V-1 | M |
| V-4 | Full view takes the colours: "They" label, leading line and question box use `them`/`themSoft` | Screenshot of Pick one in light, dark, IC; audit clean | A3 | V-2 | S |
| V-5 | View panel beside Show less: button `talk-view`, three radio rows with one sentence each, Close with `.cancelAction`, Command-Option-1/2/3; a row disabled with its reason where Face to face does not fit; `TalkStore.view` read from and written to settings | UI test: open, pick Focus, the conversation, draft and question are unchanged; relaunch opens in Focus. Hosted: at 1100 by 520 and 375 wide the Face to face row is disabled with text | A3 | V-1 | M |
| V-6 | Focus layout: zone 1 and 2 as one line each with "Show what was said" (a panel), zone 3 with one wording in `display` and the other wording with its own Speak below; ready-made answers as a row; countdown and Live as today | Layout tests at the eight sizes; one filled button per state; own words one tap from speech in every moment (D8 test); every `talk-*` identifier of the moment still present | A3 | V-5 | M |
| V-7 | Face to face layout: canvas height split, `PartnerPanel` far, Focus near with the dock; Show large on a card renders on the partner half (no stage); Message opens Full; screen stays awake | UI test: start a scripted conversation, switch to Face to face, speak a wording: `talk-partner-text` equals the spoken sentence and never equals a wording while choosing; `talk-partner-panel` is not hittable; dock and Urgent hittable in both orientations and at AX5 | A3 | V-3, V-6 | M |
| V-8 | Harness and audits: the three views in the screenshot harness (light, dark, IC, both orientations, AX5); `AccessibilitySmokeTests` audits one key state per view (the ended conversation: the audit reports Dynamic Type false failures on the running ones); E2E-16 (view switch keeps state) added to the required-ID list | L4 and L5 green on one SHA with the new states; pictures under `build/design/` | A1 | V-7 | S |
| V-9 | Docs: `20` section 6.2.15 and this table kept current; `known-limitations.md` names Face to face as untested on a device until V-10; `HANDOFF.md` not used | `rg 'Face to face' release/known-limitations.md` finds the line | A5 | V-8 | S |
| V-10 | Device session (owner): iPad flat on a table between two people, both orientations, in daylight and under a lamp; can the other person read the panel at arm's length; does the user's half stay usable; glare; the rotated panel with VoiceOver on | Checklist under `evidence/` with pass or fail per row; defects as tickets | Owner | V-8, a signed build | S |

**Order.** V-1 and V-2 first (both S, no dependencies, different owners); V-3 and V-4 next in
parallel; then V-5, V-6, V-7 in that order (all A3, one file family); V-8 as soon as V-7 is in; V-9 with
it; V-10 at the next device session (P2-11 if it falls after V-8, else P3-13). Package-only steps (V-1,
V-2, V-3) verify with `verify.sh L0 L1`; the rest need L3 to L5 on one SHA. One full run for V-5 to
V-7 together, not three.

**Tests that gate Done.** `ColorTokenTests` (V-2); the partner table test (V-3), which is the test for
`20` principle 13 and is the one test no step may skip; the D8 one-tap test (V-6); E2E-16 and the
audits (V-8). A hosted test with `VOCALIS_UITEST_A11Y=reduceMotion` shows the view change as a swap.

**Cut or deferred.** Cut: the Tiles direction; buttons on the partner half; a view-specific dock;
forced dark in Focus; switching views by rotating or shaking the iPad; a first-run step for the view.
Deferred, with its question in `20` section 14: captions of the other person's words on the partner
half (question 23, H11); the urgent sentence on the partner half (question 24, after V-10); a "Focus
always dark" switch (question 25).

**Owner only.** Answer `20` questions 22 to 26 (names, partner captions, Urgent on the partner half,
dark Focus, panel versus cycling button); confirm A5 may own `VocalisDesignSystem/*`; say who holds the
uncommitted `PlaceSwitcher.swift` edit; the wording of the partner footer with H11 (it must match the
status notice); V-10 on a physical iPad; the Accessibility Nutrition Labels in App Store Connect at
Beta A (`20` section 19.3).

### 3.7 Revision 2 steps that are done, dropped or deferred

| Old ID | Status | Why |
|---|---|---|
| P0-1 to P0-3 (push in stages, iterate to green, close out) | Replaced by new P0-1 to P0-4 | A Mac exists; the push is one step. |
| P0-7, P0-8, P0-9, P0-10, P0-11 | Folded into P0-4, P0-5, P0-12; P0-11 (MLX runner spike) dropped under D31 | |
| P1-4, P1-5 (landing page truth pass, remove Pollinations) | Done on the branch, not yet on `main` (P0-1) | Review of `index.html` confirms the key is gone (safety review). |
| P1-3 (speak-as-typed in every state), P1-6 (urgent sheet) | Done: Talk type path and `UrgentBoardView` exist and are UI-tested | |
| P2-1 to P2-5 (candidate saving, Settings, language, first run, SpeakAndRecord) | Done in substance on the branch (`LiveComposition.swift` wires the repository and `OnDeviceAssistant`) | First run and Settings are completed further in P3-8, P3-9. |
| P2-14 (signed upload workflow) | Deferred to P4-6 | D30 amended. |
| P3-1 to P3-10 of revision 2 (contract revision, manifest, fetch, MLX, weights on runner, RealModel suite, lifecycle, V4 close) | Deferred under D31; P3-7 (golden split and ratchet) stays as a low-priority task | Reopens only if the owner reverses D31. |
| P4-1 (required-ID list), P4-2 (test depth) | Kept inside P3-7 and P0-5 | |
| P4-4 (model manager), P4-5 (V6 Parakeet speech), P4-7 (Beta B with download) | Deferred (D31, D20) | |
| P4-3 (V5 remainder), P4-6 (split ExpansionView) | Personalization beyond language/name/style/instructions deferred to the first update; P4-6 becomes P3-12 (delete, not split) | |
| P5-1 (profile export/import), P5-2 app lock | Deferred to the first update; delete-all and backup exclusion moved up into P1-4 | Conversation export exists; profile export does not block 1.0. |
| P5-3 to P5-10 | Carried by P4-4, P4-6, P4-7 | |

## 4. Immediate next 10 actions

1. `git push origin main-3ms7dd` (P0-1 first half). Nothing else waits on anything but this.
2. Fix the Talk idle contrast case and run `verify.sh L3 L4 L5` on the head (P0-2).
3. Merge `wf-guardrail-ki` with the D33 per-fixture flag and the item-6 must-reject tests; L1 green.
4. Merge `wave3-gaps` (clean; closes three known gaps of `HANDOFF.md:108-110`).
5. Merge `shots-harness` after rebasing onto the head and resolving `TalkDock.swift` against `7f33e8f`.
6. Merge `msg-mode-3`, then `feat/judge-quick-live` with the D32 Release exclusion added in the same
   merge commit; one L0 to L5 run on the merged SHA (P0-3).
7. Resolve the landing-page conflict and merge into `main`; protect `main` (P0-1 second half).
8. Owner steps that take weeks, started today: App Store Connect record and bundle id (H7), team id
   in `project.yml` (H1), name the lawyer, safety reviewer and advisers (O12), answer D31 (section 9).
9. P2-7 and P2-8 together: fakes out of Release, privacy manifest, entitlements, licence, version.
10. P0-12 docs and board commit, then the first device session (P2-11) as soon as the signed build runs.

## 5. Merging the in-flight work, and when to push

- **Push first, merge second.** The 8 commits are pushed before any merge so the in-flight branches
  rebase onto a published head and CI (even red) runs on the same SHAs the Mac tested.
- **Order:** `wf-guardrail-ki` (smallest, makes L1 green, D33 conditions), `wave3-gaps` (clean, fixes
  known gaps), `shots-harness` (the only conflict, in `TalkDock.swift`; take the head's dock layout
  from `7f33e8f`/`3dc3a82` and re-apply the harness's cover fix on top), `msg-mode-3` (clean, adds
  Chat mode), `feat/judge-quick-live` last (touches `AppSession.swift`, `LiveComposition.swift`,
  `TalkAdapters.swift`; add the D32 `#if !DEBUG` exclusion in the merge commit so no Release build
  offers Quick or Live).
- **Single-writer files, one merge at a time:** `AppSession.swift`, `LiveComposition.swift`,
  `TestComposition.swift`, `TalkStore.swift`, `TalkScreen.swift`, `TalkDock.swift`, `TalkAnswerZone.swift`,
  `project.yml`, `verify.sh`, `ios.yml`, `HANDOFF.md`.
- **After each merge:** `verify.sh L1 L3`; after the last, `verify.sh L0 L1 L3 L4 L5`; push after each
  green pair so the remote never lags by more than one merge. Delete each worktree once merged.
- **Do not** merge the judge branch's mode offering without D32, and do not start P1-1 until it is
  merged (it replaces `TalkAdapters.swift:55`).

## 6. Ticket board changes (applied 2026-12-25 where noted in the status block of 3.6a)

`tickets.py` builds `tickets.json` from the markdown files in `tickets/`, refuses Done without
`evidence/<id>.md`, and defaults missing `state.json` keys to Todo (`scripts/swarm/tickets.py:79-80,
185-186`). Proposed edits, all in one commit (P0-12):

**`tickets/V5-personalization-ptbr.md`, `V6-speech-stt.md`, `V7-model-manager-offline.md`:**

- V5-T01 `Depends on: V4-T13` becomes `Depends on: none`; V6-T01 `V5-T13` becomes `none`; V7-T01
  `V6-T15` becomes `none` (D5). Rebuild `tickets.json`.
- V6 tickets for Parakeet, Whisper, Moonshine, Fluid adapters, and V7 download, registry, quarantine
  and storage tickets: add `Status note: deferred past 1.0 (D31, D20)` in the file so the board shows
  why they are Todo; do not delete them.

**`state.json` (via `tickets.py set`, each with a note naming the log and SHA):**

- `V4-T13` In Progress stays until P0-2's L3 to L5 pass on the merged SHA, then `Done-Pending-Human`
  with note "L3 70, L4 32, L5 4 on <SHA>; real-model run is P3-1" (`needs_human` applies).
- `V5-T01`, `V5-T03` to `Done` (evidence files exist); `V5-T04`, `V5-T08` to `Done` after an evidence
  line is added to `evidence/V5-T04-T08-seed-content.md` per ticket or the file is split (the tool
  wants one file per id).
- `V6-T01`, `V7-T01` to `Done` with notes "contracts merged; provisional, see D20/D31"; this needs
  `evidence/V6-T01.md` and `evidence/V7-T01.md` (one paragraph each, log path and SHA).
- `V8-T02` (export) to `In Progress` with note "conversation export built (`VocalisExportImport`);
  profile export deferred".

**New ticket file `tickets/V9-conversation-assistant.md`** (one file, not the five of `18` section
11): one ticket per step of sections 3.1 to 3.5 that has no V0-V8 ticket, with the step id in the
title (for example "V9-T02 P3-2 how this may land note"), `Depends on` as the Deps column, `Needs
human` for the Human rows. Phase 5 steps go in as `V10-quick-live.md`, which needs the file glob in
`scripts/swarm/tickets.py:36` widened from `V[0-9]-*.md` to two-digit versions. `POST-MVP-backlog.md` gains
profile export/import, app lock, learned preferences, MLX path, Parakeet STT, Sound strip, tier C.

**`tickets/README.md`:** replace the hand-written "Version Status" table (`:50-60`, all Todo) with the
output of `tickets.py report`, and add the milestone tags of D24.

**`14-human-gates.md` and `evidence/human-queue.md`:** add H9 (owner's signature on a device gate),
H10 (safety or speech-language reviewer: tips, ready sentences, rule table), H11 (lawyer), H12
(advisers and user review), with "Required for 1.0: yes" for H10 to H12 and "Needed when: before any
outside tester" for H10 and H11.

## 7. Process simplifications

- One plan (`16`), one board (`tickets.json` + `state.json`), one log folder (`build/`), one gate
  (`verify.sh` on the Mac). `17` to `21` are references; their step IDs are mapped in section 3 and
  not updated separately (D34).
- `12-swarm-operating-protocol.md` shrinks to one page for a solo owner driving workflow jobs: keep the
  verify.sh levels as Definition of Done, a fresh-context review before every merge, `state.json`
  via `tickets.py` as the only status, the human gates and the tag policy. Drop `ownership.json`,
  `check-ownership.sh` (already skipped on every non-swarm branch, `ios.yml:49`), the writer cap,
  per-ticket worktrees and simulators, time budgets, and the mandatory per-ticket evidence file (D4).
- No status snapshot files: `HANDOFF.md` is reduced to open defects or deleted (P0-12); the
  transcripts and `state.json` are the archive.
- Release documents are dated by SHA and rewritten in place at each milestone tag, never duplicated.
- In-flight build work runs in at most two worktrees at a time, each rebased before merge, each merged
  within a day of finishing; the five-at-once pattern produced one conflict and five stale bases.
- GitHub CI is advisory until it is green on the same SHA the Mac passed; nobody waits for a runner.

## 8. Risks

| Risk | Likelihood | Impact | Mitigation | Owner of the risk |
|---|---|---|---|---|
| Apple's model refuses or misreads tense content, or `supportsLocale` is false for pt-BR, so the tone reading and summary fail CA4-2 | Medium | High: the owner's main item; O7 says do not ship without it | P3-1 measures it first (60 messages per language); if it fails, D31 reopens with the MLX path as the alternative | Owner (D31), engineering |
| No AI at all on iPadOS 18 and pre-Apple-Intelligence iPads | Certain under D31 | Medium: tier D is the owner's recorded minimum | Tier D screen with no dead control (P2-10); public statements say which iPads get the assistant | Owner |
| A rewrite with added or inverted meaning reaches automatic speech | Low while Choose only; high if Quick/Live are offered before P1-1 and the section 7.5 gate | Severe | D32 Release exclusion; D7; P5-5 gate with H10 | Engineering |
| Legal exposure: tone reading of other people's words (EU AI Act, recording consent, GDPR/LGPD), stored summaries, donation wording | Medium | High | H11 before any outside tester; D35 controls; no "school"/"work" and no feeling-from-voice claims until answered | Owner (O12) |
| TestFlight review or App Store review rejects the build (privacy manifest, usage strings, medical claims, test fakes in the binary) | Medium | Medium: delay | P2-7, P2-8; `known-limitations.md` as review text; README and page copy aligned (P0-12) | Engineering |
| The reviewers (H10 to H12) take months to find | High | High: they are the critical path to 1.0 | Owner names them this week; internal TestFlight proceeds meanwhile | Owner |
| In-flight merges regress the UI at accessibility sizes | Medium | Low | One L4/L5 run after the last merge; the AX5 states added to the audit (P3-7) | Engineering |
| L1 stays red and hides a regression | High if D33 is not done | Medium | D33 in the first merge | Engineering |
| Memory or thermal failure on 8 GB iPads with recognizer, model and judge | Low under D31 (model out of process); medium if MLX returns | High | CA0-1 and CA0-5 numbers in P3-1 and P3-13 | Engineering |
| Labellers for CA1-9 and the 1,000-sentence sets are never found | Medium | High for Quick/Live; medium for tone (CA4-2 needs 150 per language) | Start with the owner plus one native speaker for the 60-item slice; expand only for the gates | Owner |
| GitHub CI never matches the Mac | High | Low under D1 | P0-5 splits and pins; CI stays advisory | Engineering |

## 9. Needs the owner

In the order in which each one starts to block work. Each has a recommendation.

1. **Push and merge into `main` now.** Recommendation: yes today; protect `main` with the fast job
   once P0-5 is green. Pick the landing copy: the truth pass on this branch wins over the `7fa0cbf`
   redesign where they differ; the redesign's layout may be kept.
2. **D31: Apple Foundation Models as the only model path for 1.0, MLX and the model manager deferred.**
   Recommendation: yes. It is built, testable on your iPad now, and costs no download, licence or memory
   work. Cost: no AI on iPadOS 18 or on iPads without Apple Intelligence (tier D). Revisit only if
   P3-1 shows the model fails tone/style or pt-BR. This reverses the recommendation of `18` O16.
3. **Apple account steps (H1, H7):** team id and real bundle id into `project.yml`, App Store Connect
   app record, privacy policy URL, the Increased Memory Limit capability is not needed under D31.
   Recommendation: do the record and team id this week; they are the longest external wait.
4. **Name the reviewers (O12): lawyer (H11), safety or speech-language reviewer (H10), five
   neurodivergent adults and one speech-language professional (H12).** Recommendation: start now; they
   gate every outside tester and 1.0. Until H11 answers: no "school"/"work" copy, no feeling words
   from the voice, summaries out of backup.
5. **O15: 1.0 timing.** Recommendation: ship 1.0 when the core passes (CA6, H10 to H12); Quick and
   Live join when section 7.5 is measured, otherwise in the first update. This keeps decision 1 and
   changes only timing.
6. **The 10 guardrail fixtures (D33).** Recommendation: accept them as dated known false positives
   with the must-reject tests added in the same change; the true fix is P1-1.
7. **Quick delay default:** code says 3 s, `17` section 7.4 says 1 s. Recommendation: keep 3 s and
   change the doc; a longer window is the safer default for a countdown that can speak.
8. **Repository licence.** Recommendation: pick one before the first TestFlight build (the repo is
   public).
9. **Place name: "Talk" (en) versus "Conversa" (pt-BR), `21` question 2.** Recommendation:
   "Conversation"/"Conversa" in both, once, before the H3 review.
10. **O9 versus D16: backup of summaries.** Recommendation: summaries excluded from backup until H11
    answers; phrases and own history stay in backup.
11. **Quality thresholds (D13, CA4-2, CA6-1).** If the model misses after two prompt iterations:
    recommendation is to ship tone/style as "Unclear" more often (higher confidence bar) and ask again,
    not to lower the threshold.
12. **Housekeeping:** confirm the 52 merged `swarm/*` branches and about 20 simulators may be deleted
    (P0-4); delete `main-3ms7dd` after P0-1; stale `codex/*` remote branches.
13. **Talk views (section 3.6b):** `20` questions 22 to 26, above all the names (Full, Focus, Face to
    face) and no partner captions in 1.0; A5 owning `VocalisDesignSystem/*`; who holds the uncommitted
    `PlaceSwitcher.swift` edit; the partner footer wording with H11; the device session V-10.

## 10. Changed in revision 3

- **Facts replaced:** there is a Mac; the live app has speech input, an Apple model path, Talk,
  canvas, History export and first run; 8 (not 13) commits are unpushed; five in-flight branches exist;
  the landing-page truth pass is done on the branch but conflicts with `main`; L1 red only on the 10
  fixtures; L3 to L5 green on wave-1 code with one audit case open on wave-2 code.
- **Product re-centred** on the conversation assistant per `17` "Owner direction"; the core of `18`
  section 10.1 is the content of Beta B and the gates of 1.0; the CA and R step tables are mapped
  into sections 3.3 to 3.6 (D34).
- **Decisions replaced:** D1 (Mac as gate of record), D6 and D29 (releases), D30 (manual archive
  first); amended D3, D4, D16, D24, D27, D28; superseded D20; deferred D9, D10, D14; new D31 to D35.
- **Cut from the 1.0 path:** MLX runtime, model manager and downloads, Parakeet/Whisper STT, profile
  export/import, app lock, learned preferences, thermal policy tuning for an in-app model, Sound
  strip, Quick and Live as release-blocking.
- **Added:** D32 Release exclusion of Quick/Live, D33 per-fixture known-issue rule, D35 partner-data
  controls before any outside tester, the consent step, tier D screen, CA0-1/CA0-2 measurement before
  more assistant code, E2E-12/14/15, H9 to H12 registration, the ticket-board edit list, the
  risks table, the merge order for the five worktrees.
- **Verification moved to where it can happen:** the Mac simulator for everything fake-driven and
  tier D; the owner's iPad for real recognition, Apple's model, battery and assistive technologies;
  GitHub CI advisory.

## 11. Not checked

- Nothing was built or run; every test result is read from `build/*.log` (01:17 to 09:19 today) and
  `gh run list`. The `.xcresult` bundles were not opened.
- The in-flight branches were inspected by `git diff --name-only`, `git merge-tree` and a read of
  `RewriteRuleChecker.swift` and the judge branch's `TalkAdapters.swift` and `AppSession.swift`; their
  tests were not run and the rest of their code was not read.
- Device behaviour of any kind: no physical iPad has run this app (human-queue H1 pending). Whether
  Apple Foundation Models is available, supports pt-BR or refuses tense content on the owner's iPad is
  unknown until P3-1.
- The guardrail logic itself (P1-1 claims rest on the safety review and `HANDOFF.md` item 6), the
  persistence migrations against a real on-disk store, pt-BR string quality, the mockups in a browser,
  the deployed GitHub Pages site, the PayPal link, and legal texts (the docs' own reading, marked
  secondary there).
- Docs 00 to 15 and 19 to 21 were read in outline and cited sections only; the five reviews' claims
  about them were checked where quoted here (`14` H1-H8, `17` sections 7.5, 8, 14 and the direction,
  `18` sections 9 to 11 and 13, `HANDOFF.md:95-110`, `known-limitations.md:1-20`, `README.md`).
- Whether `tickets.py` parses a `V9` file correctly beyond matching its glob (`tickets.py:36`); the
  ticket body format of the existing files was not compared with the parser.
