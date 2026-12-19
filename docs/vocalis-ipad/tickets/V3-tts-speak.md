# V3 — Local TTS, Direct Phrase Speak, History Tickets

Goal: deliver fully offline local text-to-speech so the user can tap a stored phrase and hear it spoken immediately, see a large readable output card with speaking state and stop/replay controls, and have every direct phrase speak recorded in history with delete/clear and save-as-phrase actions. The flow must work with no AI models installed (no LLM, no STT), using only system `AVSpeechSynthesizer` voices, with pt-BR voice availability checked and a safe fallback (visible text + retry) on any TTS error — never a blank screen.

Parallel execution: V3 runs the maximum of 4 code-writing agents — A0 (Integrator/Tech Lead), A1 (UI + Accessibility), A2 (AI Runtime, TTS adapter), A3 (Data/History persistence) — plus A4 QA (tests only, no production deliverables). A0 first freezes the `TTSService` contract and the output/history wiring contracts in `Vocalis/Core/Contracts/`; after the freeze, A2 builds the TTS adapter (G3A), A1 builds the output/TTS UI (G3B), A3 wires history persistence and save-as-phrase (G3C), and A4 builds the deterministic fake TTS adapter and tests (G3D), all in parallel. A2 and A3 have no file overlap; A0 owns merges, CI, and the version gate.

## V3-T01 — Freeze TTSService and output/history wiring contracts

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V2-T12
- **Requirements:** NFR-043, NFR-044, FR-056, FR-063
- **Parallel group:** G3 (pre-freeze, serial)
- **Deliverables:** Frozen `TTSService` protocol in `Vocalis/Core/Contracts/` (speak, stop, replay, speaking-state observation, voice/rate/pitch parameters, error reporting); frozen `HistoryRecording` wiring contract (inputSource `phraseBank`, selectedText, spokenAt, model metadata not applicable); frozen `PhraseSaveSource` contract (`savedFromUtterance`); frozen `TTSVoiceCatalog` protocol for system voice enumeration/selection; contract doc note that UI depends only on protocols, never `AVSpeechSynthesizer`/SwiftData types.
- **Acceptance:** Contracts reviewed and frozen; A1/A2/A3/A4 notified; no downstream ticket starts before freeze lands; protocols mockable for deterministic tests.
- **Tests:** A4 contract-conformance compile checks with fake adapters; unit test that fake TTS satisfies `TTSService`.

## V3-T02 — AVSpeechSynthesizer TTS adapter

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T01
- **Requirements:** FR-056, FR-057, FR-058, NFR-003, NFR-013, NFR-043
- **Parallel group:** G3A
- **Deliverables:** `SystemTTSService` in `Vocalis/Services/TTS/` implementing frozen `TTSService` via `AVSpeechSynthesizer`; play/stop/replay; speaking/idle state published via async stream or observable state; rate/pitch/voice applied from settings; immediate cancel with no stale playback; typed `TTSError` surfaced for fallback; no audio/transcript content in logs; no temporary audio files written (system TTS only, no voice cloning).
- **Acceptance:** Speak starts playback < 300 ms after selection for cached/system voice on target device (measured); stop cancels within one run-loop tick and state returns to idle; replay re-speaks last utterance; errors propagate as typed values, never crash.
- **Tests:** Unit tests with fake delegate/synthesizer seam for state transitions, cancel safety, replay; latency measurement harness (simulator + device note); log-content audit test asserting no utterance text in logs.

## V3-T03 — System voice catalog and pt-BR voice availability check

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T01
- **Requirements:** FR-057, FR-058, NFR-042
- **Parallel group:** G3A
- **Deliverables:** `TTSVoiceCatalog` implementation enumerating system voices; pt-BR voice availability check (verify an offline pt-BR system voice exists on device); if missing, expose a typed `VoiceAvailability` state with plain-language explanation and fallback to any available default voice; voice/rate/pitch settings read through frozen settings contract; no network voice downloads, no voice cloning.
- **Acceptance:** Voice list shows only locally available system voices; pt-BR presence/absence reported accurately on test devices; missing pt-BR yields visible explanation + fallback voice, never a blank or silent state; rate/pitch changes apply to next playback without restart.
- **Tests:** Unit tests for voice filtering, pt-BR detection logic with fixture voice lists, fallback selection; simulator voice-list check plus a physical-iPad check of actual pt-BR offline voice presence (human gate H4); log audit (no content).

## V3-T04 — Output card and speaking state UI

- **Owner:** A1
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V3-T01
- **Requirements:** FR-056, FR-058, FR-059, FR-091, FR-092, FR-096, NFR-030, NFR-034, NFR-036, NFR-041
- **Parallel group:** G3B
- **Deliverables:** Output card in `Vocalis/Features/**` showing large readable spoken text (fills card, portrait/landscape supported); speaking state indicator with visible text/icon (not color alone); stop and replay controls with large hit targets (>= 56 pt primary); view model depending only on `TTSService` protocol; accessibility identifiers for E2E; Dynamic Type support without truncating the spoken text; visual text always present for all spoken output (hearing accessibility).
- **Acceptance:** Tapping a phrase shows the text on the output card and enters speaking state; stop returns to idle immediately; replay re-speaks; card readable at largest accessibility text sizes; VoiceOver labels/hints/focus order complete on all controls.
- **Tests:** Unit tests for output view model state machine (idle -> speaking -> stopped/idle, replay); UI tests for card rendering, stop/replay buttons; accessibility audit (labels, targets, contrast, Dynamic Type); E2E-03 (with A4).

## V3-T05 — Phrase tap -> immediate speak pipeline and TTS error fallback

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T01, V3-T04
- **Requirements:** FR-011, FR-012, FR-056, FR-058, FR-097, NFR-012, NFR-013
- **Parallel group:** G3B
- **Deliverables:** Phrase bank tap handler that speaks immediately via `TTSService` protocol (no AI models involved); full pipeline state integration: phrase tap -> speaking state -> stop/replay -> idle; cancel safety (tapping another phrase or stop cancels cleanly, no stale playback); TTS error fallback UI showing the text plus a retry action — never a blank screen; works with zero AI models installed (LLM/STT absent).
- **Acceptance:** Phrase tap speaks within latency budget; rapid re-taps and stop/replay leave consistent state; simulated TTS failure shows text + retry, app remains usable; flow verified with no AI model artifacts present.
- **Tests:** Unit tests for pipeline state machine including cancel-during-speak and error paths; UI test injecting failing fake TTS to verify fallback; E2E-03 and E2E-03c (with A4); cancel-safety unit tests (NFR-013).

## V3-T06 — TTS settings UI (rate, pitch, voice selection)

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T01, V3-T03
- **Requirements:** FR-057, FR-091, FR-092, NFR-030, NFR-036
- **Parallel group:** G3B
- **Deliverables:** Settings screen section for TTS: voice picker from `TTSVoiceCatalog` (system voices only), rate and pitch sliders with accessible labels and values; pt-BR availability explanation/fallback message when offline pt-BR voice is missing; settings persist via frozen settings repository contract and apply to next playback; externalized UI strings (en + pt-BR).
- **Acceptance:** Voice/rate/pitch changes persist across relaunch and apply to playback; missing pt-BR voice shows plain-language explanation and fallback; all controls accessible with VoiceOver and meet target sizes; no color-only status.
- **Tests:** Unit tests for settings view model persistence and application; UI tests for picker/slider interaction; accessibility audit on settings section; pt-BR string spot check.

## V3-T07 — History persistence for direct phrase speaks

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T01
- **Requirements:** FR-063, FR-064, FR-011, NFR-014, NFR-023
- **Parallel group:** G3C
- **Deliverables:** History recording wiring in `Vocalis/Persistence/**` per frozen contract: each direct phrase speak creates a history entry with inputSource `phraseBank`, selectedText, spokenAt timestamp, and model metadata marked not applicable; atomic writes (no corruption after force quit); no utterance text in logs; retention per existing history policy.
- **Acceptance:** Every phrase speak produces exactly one ordered history entry; entries survive relaunch; force-quit during write leaves store consistent; log audit shows no transcript/utterance content.
- **Tests:** Unit tests for repository write/read ordering, atomicity (force-quit simulation), inputSource field correctness; integration test with fake TTS event stream; log-content audit test; E2E-03 history-entry assertion (with A4).

## V3-T08 — History delete single, clear all, and save utterance as phrase

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T07
- **Requirements:** FR-064, FR-065, FR-067, FR-068, FR-047, NFR-014
- **Parallel group:** G3C
- **Deliverables:** Repository operations: delete single history entry (with confirmation hook), clear all history, and save a history utterance as a phrase bank item with source `savedFromUtterance` (appears in phrase bank); undo support for accidental phrase deletion during session; searchable local history (text query).
- **Acceptance:** Single delete removes exactly one entry; clear-all removes all after confirmation; saved utterance appears in phrase bank and is immediately speakable; undo restores deleted phrase; search returns local matches quickly.
- **Tests:** Unit tests for delete/clear/save-as-phrase/undo/search operations and persistence across relaunch; integration tests with seeded history; E2E-03b (with A4).

## V3-T09 — History UI: list, delete, clear, save-as-phrase actions

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T01, V3-T04
- **Requirements:** FR-063, FR-064, FR-065, FR-067, FR-091, FR-092, FR-096, NFR-034
- **Parallel group:** G3B
- **Deliverables:** History list UI (time-ordered, locally searchable) in `Vocalis/Features/**` using view models over frozen repository protocols; per-entry actions: speak again, save as phrase, delete; clear-all with confirmation; empty state with guidance; accessibility identifiers, VoiceOver labels, large targets; visual text for all states.
- **Acceptance:** User can view, search, delete single entries, clear all, and save an utterance as a phrase entirely through accessible UI; empty history shows a friendly empty state, not a blank screen; all actions confirmed where destructive.
- **Tests:** UI tests for list, delete, clear, save-as-phrase flows; accessibility audit; E2E-03b (with A4); empty-state UI test.

## V3-T10 — Deterministic fake TTS adapter and test fixtures

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T01
- **Requirements:** NFR-044, NFR-013
- **Parallel group:** G3D
- **Deliverables:** `FakeTTSService` in `VocalisTestSupport/**` conforming to frozen `TTSService`, recording speak/stop/replay events in order with configurable latency, success, and error scenarios; fixture phrase/history seed data for tests; launch-argument test mode wiring documented for CI (no real audio needed in CI).
- **Acceptance:** Fake adapter is deterministic across runs; supports error and cancel injection; used by all V3 unit/UI tests in CI; no production files modified.
- **Tests:** Unit tests asserting fake records events correctly; verification that all V3 CI tests run against fakes (no device audio dependency).

## V3-T11 — V3 unit, integration, and UI test suite

- **Owner:** A4
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V3-T10
- **Requirements:** FR-056, FR-057, FR-058, FR-063, FR-064, FR-065, FR-067, FR-091, FR-092, NFR-013, NFR-023, NFR-044
- **Parallel group:** G3D
- **Deliverables:** Test suite in `VocalisTests/**` and `VocalisUITests/**`: TTS state machine, cancel safety, error fallback, settings persistence, history CRUD/save-as-phrase/undo, no-models-installed behavior, log-content audit, offline behavior (airplane-mode simulation, zero network assertions); accessibility smoke tests for output card, controls, and history actions.
- **Acceptance:** All V3 tests pass in CI on iPad simulator; no test is skipped or disabled (skipped/disabled tests do not count as passing); failures reported with test IDs, never hidden.
- **Tests:** Full unit + UI suite; network-off launch assertion; log audit test; accessibility automated checks.

## V3-T12 — E2E-03, E2E-03b, E2E-03c flows

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T10, V3-T11
- **Requirements:** FR-011, FR-056, FR-058, FR-063, FR-064, FR-065, FR-067, FR-097, NFR-010, NFR-013
- **Parallel group:** G3D
- **Deliverables:** XCUITest E2E flows in `VocalisUITests/**` and scripts in `scripts/e2e/**`: E2E-03 (tap phrase -> speaking state -> stop/replay -> history entry created); E2E-03b (save history utterance as phrase, delete single history entry, clear history, relaunch persistence check); E2E-03c (phrase bank direct speak works with all AI model artifacts uninstalled/absent).
- **Acceptance:** All three E2E flows pass in CI against fake TTS; E2E-03c verified with no model artifacts installed (physical-iPad repeat is human gate H4); no skipped/disabled E2E counts as passing; relaunch persistence asserted in E2E-03b.
- **Tests:** E2E-03, E2E-03b, E2E-03c (CI + device evidence for 03c); offline/airplane-mode variant of E2E-03.

## V3-T13 — V3 integration merge and CI updates

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T02, V3-T03, V3-T04, V3-T05, V3-T06, V3-T07, V3-T08, V3-T09
- **Requirements:** NFR-043, NFR-044
- **Parallel group:** G3 (integration, serial)
- **Deliverables:** Merge order: contracts -> A3 history wiring -> A2 TTS adapter/voice catalog -> A1 UI -> A4 tests; project file updates for new files; CI job runs full V0–V3 unit + UI + E2E suite on iPad simulator; environment composition wires real `TTSService` in app, fakes in tests.
- **Acceptance:** All merges land without cross-agent file conflicts; CI green on integration branch; app build composes real TTS adapter while tests use fakes through the same protocol.
- **Tests:** Full CI run (unit, UI, E2E-00 through E2E-03c); conflict-free merge verification.

## V3-T14 — V3 device gate and version release gate

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V3-T01, V3-T02, V3-T03, V3-T04, V3-T05, V3-T06, V3-T07, V3-T08, V3-T09, V3-T10, V3-T11, V3-T12, V3-T13
- **Requirements:** FR-056, FR-057, FR-063, FR-072, NFR-003, NFR-010, NFR-013, NFR-023, NFR-030, NFR-034, NFR-036, NFR-043, NFR-044, NFR-054
- **Parallel group:** G3 (gate, serial)
- **Deliverables:** Physical iPad (M1/M2) gate: signed development build; TTS start latency measured against < 300 ms target with system voice; pt-BR voice availability verified on device with documented result; offline verification (airplane mode: phrase speak, history, save-as-phrase all work); log audit confirming no audio/transcript/utterance content in logs and no temporary artifacts; transparency check that direct phrase speaks are labeled as authored phrases, not AI-generated (NFR-054); gate report; tag `v0.3.0-speak`.
- **Acceptance:** All V0–V3 E2E tests pass continuously in CI (no skipped/disabled tests counted); required physical-iPad Lane B/C gate for this version passes; no open P0 defects; no regressions vs `v0.2.0`; offline works with no AI models installed; no content in logs; tag `v0.3.0-speak` created only after gate passes. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** E2E-00, E2E-01, E2E-02, E2E-02b, E2E-03, E2E-03b, E2E-03c green in CI; device latency measurement report; airplane-mode device checklist; log/network audit; A4 gate verification sign-off.
