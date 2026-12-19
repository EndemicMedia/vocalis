# V4 — Local Text Expansion (LLM) and Candidates Tickets

Goal: deliver the core text-expansion loop — typed fragment -> local LLM -> 2–3 candidates -> select/edit/speak/save — with prompt builder, structured parser, meaning-preservation guardrails, deterministic fake LLM for CI, real-model Lane B device gate, and history persistence of input + selected candidate + model metadata. All inference is local; no backend/cloud.

Parallel execution: A0 freezes the `LLMService`, `ExpansionService`, `Candidate`, `GuardrailPolicy`, and candidate/history save contracts first, then A1 (candidate UI against protocols), A2 (LLM adapter, prompt builder, parser, guardrails, ranker — critical path), and A3 (candidate/history/phrase-bank save wiring) work in parallel as the 4 code-writing agents (A0 + A1 + A2 + A3), with A4 QA building the fake LLM, fixtures, golden eval scaffolding, E2E tests, and the Lane B device script. Maximum 4 concurrent code writers plus A4 QA; A4 writes no production code.

## V4-T01 — Freeze V4 contracts: LLMService, ExpansionService, Candidate, GuardrailPolicy, save wiring

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V3-T14
- **Requirements:** NFR-043, NFR-044
- **Parallel group:** G4A
- **Deliverables:** Frozen protocols in `Vocalis/Core/Contracts/`: `LLMService` (async generate with cancellation, timeout, model metadata), `ExpansionService` (fragment -> candidates orchestration), `Candidate` value type (text, source model, edited flag, user-authored flag), `GuardrailPolicy` (validation rules), and candidate/history/phrase save wiring contract for A3. Document contract semantics for A1/A2/A3/A4; notify all agents on freeze.
- **Acceptance:** Contracts compile; UI-facing types reference no MLX/CoreML/AVAudio/SwiftData concrete types; all four agents confirm dependency needs met; contract changes thereafter require A0 review.
- **Tests:** Contract compile check in CI; unit test that fake conformances satisfy protocols (A4 test support).

## V4-T02 — Local LLM runtime adapter (MLX Swift prototype or confirmed CoreML-LLM path)

- **Owner:** A2
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V4-T01
- **Requirements:** FR-031, FR-033, NFR-001, NFR-004, NFR-043
- **Parallel group:** G4B
- **Deliverables:** One local LLM runtime adapter in `Vocalis/Services/AI/` implementing `LLMService` per ADR-003/OQ-003 decision (MLX Swift prototype or confirmed CoreML-LLM path); streaming/one-shot generation with cancellation token and timeout; model artifact loading from preinstalled/development-installed location (no user-facing download in V4; V7 delivers ModelManager UX); memory-conscious load/unload; model metadata (name, version, quantization) exposed via contract; no network inference path.
- **Acceptance:** Adapter loads a real local model artifact on a development iPad and generates text offline; cancellation stops generation promptly; UI depends only on `LLMService` protocol; airplane-mode generation works.
- **Tests:** Unit tests with fake runtime for cancellation/timeout semantics; integration test adapter produces non-empty output for fixture prompt (device/skipped-in-CI allowed for real model); no-network audit test; memory ceiling measurement recorded for NFR-004.

## V4-T03 — Prompt builder with bounded context and structured output contract

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T01
- **Requirements:** FR-031, FR-033, FR-038, FR-045
- **Parallel group:** G4B
- **Deliverables:** Prompt builder in `Vocalis/Prompts/`: assembles fragment, language, style summary, top phrase-bank matches, custom vocabulary, optional context preset, and mode into a bounded prompt with hard token/character budget; structured output contract (e.g., delimited candidate list with per-candidate metadata) the parser can validate; prompt budget enforcement (truncation rules deterministic, never dropping the fragment itself); language-aware prompt variant (pt-BR prompt for pt-BR input).
- **Acceptance:** Prompt size stays within budget for worst-case inputs; fragment always present verbatim; structured format documented and stable for parser and golden evals.
- **Tests:** Unit tests for prompt budget bounds, fragment preservation, deterministic assembly from fixture inputs, pt-BR variant selection; golden prompt snapshots in fixtures.

## V4-T04 — Structured candidate parser and candidate ranker/diversity

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T03
- **Requirements:** FR-031, FR-033, FR-039
- **Parallel group:** G4B
- **Deliverables:** Candidate parser in `Vocalis/Services/AI/` validating raw model output against the structured contract; rejects malformed/empty output; extracts 2–3 candidates; candidate ranker with diversity scoring (distinct phrasing, meaning overlap check) so candidates differ meaningfully; partial-malformed handling (salvage valid candidates, reject the rest, surface partial state).
- **Acceptance:** Parser accepts only schema-valid output; malformed output yields zero candidates plus error state, never garbage text; ranker returns 2–3 distinct candidates when model permits; retry produces new candidates without losing the fragment.
- **Tests:** Unit tests: schema-valid/invalid/partial fixtures, empty output, ranker diversity thresholds, retry determinism with fake LLM; parser golden fixtures from A4.

## V4-T05 — Guardrails: non-empty, length, meaning preservation, safety policy

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T01, V4-T04
- **Requirements:** FR-038, FR-045, FR-099, NFR-051, NFR-054
- **Parallel group:** G4B
- **Deliverables:** `GuardrailPolicy` implementation in `Vocalis/Services/AI/`: non-empty check; max length per mode; meaning-preservation checks (negation, names, numbers, key nouns preserved from fragment); rejection of added facts/commitments/medical claims; unsafe/empty/malformed output rejection with safe fallback message; guardrail verdicts surfaced for diagnostics (no content logged); user-authored/edited text never re-guarded or silently altered.
- **Acceptance:** Guardrail eval set shows no added facts/commitments on representative fragments; violations rejected with visible safe fallback; edited user text passes through untouched and marked user-authored.
- **Tests:** Unit tests: negation/name/number preservation, length limits per mode, injected unsafe outputs, malformed/empty rejection, edited-text passthrough; guardrail golden eval baseline fixtures (with A4).

## V4-T06 — ExpansionService orchestration: cancel/retry/timeout and fallback routing

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T02, V4-T03, V4-T04, V4-T05
- **Requirements:** FR-012, FR-031, FR-039, FR-045, FR-097, NFR-012, NFR-013
- **Parallel group:** G4B
- **Deliverables:** `ExpansionService` implementation wiring prompt builder -> LLM adapter -> parser -> guardrails -> ranker; cancellation propagation (no stale results after cancel); timeout handling; retry/regenerate without losing the fragment; LLM-unavailable state that routes UI to phrase-bank/manual fallback; loading/partial/error state emission via view model protocol.
- **Acceptance:** Cancel mid-generation leaves consistent state with no stale candidate; timeout produces error state with retry and fallback; empty input is a no-op; LLM failure never yields blank screen — manual path always available.
- **Tests:** Unit/integration tests with fake LLM: cancel safety, timeout, retry, empty input, malformed output, partial output, fallback routing; cancellation-safety test asserting no stale result delivery.

## V4-T07 — Deterministic fake LLM adapter and expansion fixtures

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T01
- **Requirements:** NFR-044
- **Parallel group:** G4C
- **Deliverables:** Fake LLM adapter in `VocalisTestSupport/` conforming to `LLMService` with scripted valid/invalid/malformed/partial/timeout/cancel scenarios; fixture corpus in `TestFixtures/` (fragments, expected candidates, guardrail eval set, pt-BR fragments); golden prompt/output snapshots; deterministic seeds so CI runs are reproducible.
- **Acceptance:** All V4 CI tests run against the fake adapter with zero real-model dependency; fixtures cover every failure state (empty, malformed, timeout, cancel, unsafe).
- **Tests:** Test-support unit tests verifying fake adapter determinism and scenario coverage; fixtures consumed by V4-T04/T05/T06 tests and E2E.

## V4-T08 — Candidate UI: input, candidates, select/edit/speak, retry/cancel, states

- **Owner:** A1
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V4-T01
- **Requirements:** FR-010, FR-012, FR-031, FR-032, FR-033, FR-034, FR-035, FR-039, FR-045, FR-091, FR-092, FR-097, NFR-054
- **Parallel group:** G4D
- **Deliverables:** Candidate screen in `Vocalis/Features/`: fragment input field with submit (keyboard button/return/explicit action); original fragment/transcript always visible alongside candidates; 2–3 candidate cards with select-to-speak (via `TTSService` protocol), edit-before-speaking sheet, save-to-phrase-bank action (via A3 contract), optional copy; retry/regenerate and cancel controls; loading/error/timeout/partial-malformed/empty states; empty input no-op; phrase-bank/manual fallback surface when LLM unavailable; AI-generated vs user-authored visual distinction (icon+text, not color alone); accessibility identifiers for E2E; localized strings (en, pt-BR minimum).
- **Acceptance:** Full flow operable with VoiceOver and keyboard focus; primary targets >= 56 pt; Dynamic Type does not truncate critical content; edited candidate spoken as edited and marked user-authored; all states reachable and testable via fake LLM.
- **Tests:** UI tests for state rendering with fake adapters; accessibility audit (labels, roles, hints, focus order, contrast); E2E-04, E2E-04b, E2E-04c, E2E-04d exercised by A4 (V4-T12); unit tests for view model state transitions.

## V4-T09 — Candidate/history/phrase-bank persistence wiring

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T01
- **Requirements:** FR-035, FR-063, FR-064, FR-067, FR-099, FR-100, NFR-014
- **Parallel group:** G4D
- **Deliverables:** Persistence wiring in `Vocalis/Persistence/` per frozen contract: history entry stores input fragment + selected/edited candidate + style/model metadata + timestamps; edited content persisted as user-authored and never silently altered; save-candidate-to-phrase-bank repository call; local feedback hook storage prepared (full feedback UI may be V5); local activity/audit record of model actions (selected model, timestamp, failure status) with no content in logs; atomic writes.
- **Acceptance:** History shows input + selected candidate + model metadata, ordered by time; saved candidates appear in phrase bank; user-authored flag survives persistence; force-quit mid-write causes no corruption.
- **Tests:** Unit tests for repository round-trips, user-authored flag, atomicity/force-quit integrity; integration test with fake LLM flow persisting a full record; no-content-in-logs check.

## V4-T10 — Golden eval harness and guardrail baseline report

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T05, V4-T07
- **Requirements:** FR-038, NFR-051
- **Parallel group:** G4C
- **Deliverables:** Golden eval harness in `VocalisTests/` + `scripts/e2e/`: runs fixture fragment corpus through prompt builder -> parser -> guardrails with fake LLM and (on device) real model; measures meaning-preservation violations, malformed-output rejection rate, candidate diversity; produces guardrail/golden eval baseline report artifact for the exit gate.
- **Acceptance:** Eval runs deterministically in CI with fake LLM; baseline report generated and stored as gate evidence; violations tracked, not hidden.
- **Tests:** Eval harness self-tests; baseline report produced in CI artifact; skipped/disabled eval cases do not count as passing.

## V4-T11 — Lane B device gate script: real local model smoke

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T02, V4-T06, V4-T07
- **Requirements:** FR-031, FR-033, NFR-001, NFR-004, NFR-013
- **Parallel group:** G4C
- **Deliverables:** Device test script in `scripts/e2e/` for M1/M2 iPad with development-installed real local LLM artifact: loads model, generates 2–3 valid candidates within latency budget (first token < 800 ms, complete candidates < 2.5 s warm), no OOM/jetsam, cancellation works mid-generation, pt-BR fragment produces pt-BR candidate; records latency/memory measurements into the Lane B baseline report.
- **Acceptance:** Script passes on the Mac host with the real model (Lane B1, run by the swarm) and is ready to run on a physical iPad (Lane B2, human gate H4); report includes latency, memory ceiling, cancellation evidence, pt-BR smoke result; failures block the version gate. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Device smoke suite (not CI-simulated); report artifact attached to gate; skipped device steps do not count as passing.

## V4-T12 — E2E-04, 04b, 04c, 04d and expansion E2E suite

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T07, V4-T08, V4-T09
- **Requirements:** FR-010, FR-012, FR-031, FR-032, FR-033, FR-034, FR-035, FR-039, FR-045, FR-063, FR-064, FR-097, FR-099
- **Parallel group:** G4C
- **Deliverables:** XCUITest flows in `VocalisUITests/`: E2E-04 (type fragment -> candidates shown -> select -> TTS state -> history entry with input + candidate + metadata); E2E-04b (edit candidate -> speak edited text -> user-authored marking); E2E-04c (retry/cancel/timeout -> safe fallback, no stale results); E2E-04d (empty input no-op; malformed model output rejected with error state); phrase-bank fallback flow when LLM unavailable; all driven by deterministic fake LLM in CI.
- **Acceptance:** All four E2E IDs pass on iPad simulator in CI; skipped or disabled E2E tests do not count as passing; flows cover accessibility identifiers from V4-T08.
- **Tests:** E2E-04, E2E-04b, E2E-04c, E2E-04d green in CI; offline/airplane-mode variant of E2E-04; no-network assertion during expansion flow.

## V4-T13 — V4 integration, privacy audit, and version gate

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T01, V4-T02, V4-T03, V4-T04, V4-T05, V4-T06, V4-T07, V4-T08, V4-T09, V4-T10, V4-T11, V4-T12
- **Requirements:** FR-031, FR-033, FR-038, FR-045, FR-091, FR-097, FR-099, FR-100, NFR-001, NFR-004, NFR-010, NFR-012, NFR-013, NFR-023, NFR-043, NFR-044, NFR-051, NFR-054
- **Parallel group:** G4A
- **Deliverables:** Merge integration in dependency order (contracts -> A3 wiring -> A2 services -> A1 UI -> A4 tests); full CI run; privacy/network audit (no content in logs, no outbound requests during expansion); collect Lane B real-model baseline report and guardrail/golden eval baseline report; verify no open P0 defects and no regressions in V0–V3 E2E; tag `v0.4.0-text-expand`.
- **Acceptance:** All V0–V4 E2E Lane A tests pass continuously in CI (skipped/disabled tests do not count); Lane B1 gate passed on the Mac host with the real local model (2–3 valid candidates, cancellation works, pt-BR smoke passes), and the Lane B2 iPad latency/OOM run is recorded as human gate H4; guardrail/golden eval baseline report recorded; no open P0 defects; no content in logs; tag created. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Full CI suite (unit + integration + UI/E2E V0–V4); E2E-04, E2E-04b, E2E-04c, E2E-04d and all prior V0–V3 E2E IDs green in CI; device gate checklist per V4-T11; log-content audit; offline audit.
