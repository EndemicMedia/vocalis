# V7 — Model Manager, Download, and Offline Readiness Tickets

Goal: deliver the user-facing model manager so the user can download, verify, update, roll back, and delete local models, see storage and offline readiness, choose a model mode (Fast/Balanced/Accurate), and use the app fully offline after installation. V7 replaces the preloaded/development-installed model artifacts used for V4–V6 device gates with a real download/verify/install pipeline, while CI continues to use deterministic fakes and a local model package fixture with no real internet access.

Parallel execution: A0, A1, A2, and A3 are the code-writing agents (max 4 concurrent code writers) plus A4 QA. A0 freezes the `ModelManager`, `ModelDescriptor`, and `ModelInstallState` contracts first, then owns project/CI/device-build/gate tickets. A3 owns the catalog/registry, storage accounting, download/verify/quarantine/install/rollback/delete engine, and persistence. A2 owns model load/unload hooks and adapter lifecycle integration for LLM/STT/TTS (not download files). A1 owns the Settings/Model Manager, offline readiness, and model mode UI. A4 owns the deterministic fake model manager, local model package fixture, E2E-07 suite, Lane B offline device script, and gate verification reports; A4 writes no production code. Parallel groups G7A (A3 engine), G7B (A2 hooks), G7C (A1 UI), G7D (A4 tests) run concurrently after A0's contract freeze ticket.

## V7-T01 — Freeze ModelManager, ModelDescriptor, ModelInstallState contracts

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** —
- **Requirements:** FR-003, FR-070, NFR-043, NFR-044
- **Parallel group:** G7 (spine)
- **Deliverables:** Frozen protocols/types in `Vocalis/Core/Contracts/`: `ModelManager` (download/pause/resume/cancel/retry, verify, install, rollback, delete, storage/free-space, readiness, model mode), `ModelDescriptor` (id, displayName, role LLM/STT/TTS/VAD, version, runtime, format, quantization, languages, sizeBytes, estimatedMemoryBytes, minOS/minRAMClass, checksum, sourceURL, license, installState, verificationState, installPath, lastUsedAt), `ModelInstallState` enum; contract review note circulated to A1/A2/A3/A4; no changes after freeze without A0 review.
- **Acceptance:** Contracts compile; UI-facing surface depends only on protocols (no MLX/CoreML/AVAudio/SwiftData types); all four agents acknowledge freeze; downstream V7 tickets unblocked.
- **Tests:** Contract compile check; unit test that `ModelDescriptor` decodes a sample manifest fixture; A4 confirms fakes can implement the protocol.

## V7-T02 — Model catalog and approved manifests with license review

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Status note:** deferred past 1.0 (D31, D20)
- **Depends on:** V7-T01
- **Requirements:** FR-070, FR-022, FR-024, FR-025, NFR-048, NFR-024
- **Parallel group:** G7A
- **Deliverables:** Bundled model catalog in `Vocalis/Services/ModelManager/` with manifests for: primary LLM; pt-BR fine-tuned Parakeet CoreML (`neoemu/parakeet-tdt-0.6b-v3-ptBR-coreml` or approved equivalent); base Parakeet TDT 0.6B v3 CoreML (en/es/de/it); Fluid Speech Mini CoreML English option; Whisper Large v3 Turbo CoreML gated by device capability; Moonshine Streaming Tiny CoreML English fallback. Each manifest records role, version, size, languages, checksum, sourceURL, license, estimatedMemoryBytes, minOS/minRAMClass. Manifest validation step (schema + required fields) and license review recorded against OQ-008/OQ-019; no checksum/URL claimed verified until approved manifests are provided and validated.
- **Acceptance:** Catalog loads and validates at runtime; every entry has license and checksum fields; unsupported-device entries (Whisper) carry capability gating metadata; license attribution data available for Settings/legal view; no invented checksums — placeholders flagged pending OQ-008/OQ-019 approval.
- **Tests:** Unit tests for manifest decoding, validation failures (missing checksum/license rejected), role/language routing metadata; A4 review that catalog matches approved model list.

## V7-T03 — Model registry and atomic install layout

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Status note:** deferred past 1.0 (D31, D20)
- **Depends on:** V7-T01, V7-T02
- **Requirements:** FR-070, FR-074, NFR-014, NFR-025
- **Parallel group:** G7A
- **Deliverables:** Model registry in `Vocalis/Services/ModelManager/` persisted via `Vocalis/Persistence/`: installed model records (id, version, installPath, verificationState, lastUsedAt, previous verified version pointer); atomic install under `Application Support/models/<id>/<version>/` with staging directory and rename-on-success; rollback keeps last-known-good version directory until new version verified; delete removes model files and registry entries while leaving user data (phrase bank, history, profile) intact.
- **Acceptance:** Install is atomic (interrupted install leaves no partial active model); registry survives app restart; rollback pointer retained; delete never touches user data stores; paths excluded from iCloud backup where applicable.
- **Tests:** Unit tests: atomic install under simulated interruption, registry round-trip, rollback pointer retention, delete leaves user data; integration test with fake artifact files.

## V7-T04 — Download engine: HTTPS, resumable, pause/resume/cancel/retry

- **Owner:** A3
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Status note:** deferred past 1.0 (D31, D20)
- **Depends on:** V7-T01, V7-T03
- **Requirements:** FR-003, FR-073, NFR-024
- **Parallel group:** G7A
- **Deliverables:** Download engine in `Vocalis/Services/ModelManager/`: HTTPS-only from approved `sourceURL` in catalog; resumable background download with progress reporting via `ModelManager` contract; pause/resume/cancel/retry APIs; free-space check before and during download that blocks insufficient-space downloads with clear error and never deletes user data; no arbitrary executable code fetched or executed from model repos (artifact files only, validated by extension/metadata); progress state exposed for UI.
- **Acceptance:** Downloads only from catalog-approved URLs; pause/resume continues from partial data; cancel cleans staging files; retry after failure works; insufficient space blocks with guidance and no data deletion; no code execution from downloaded artifacts.
- **Tests:** Unit tests: URL allow-list enforcement (non-approved or non-HTTPS URL rejected), progress math, pause/resume state machine, cancel cleanup, free-space guard with mocked volume stats; security review checklist for NFR-024; A4 integration tests through a fake transport or injected test-only transport allowance for a local fixture server, with production allow-list remaining HTTPS-only.

## V7-T05 — Checksum verification, quarantine, and last-known-good retention

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Status note:** deferred past 1.0 (D31, D20)
- **Depends on:** V7-T03, V7-T04
- **Requirements:** FR-003, FR-070, FR-071, NFR-015, NFR-024
- **Parallel group:** G7A
- **Deliverables:** Verification pipeline in `Vocalis/Services/ModelManager/`: checksum + metadata (size, format, version) validation before install; corrupt/truncated/wrong-hash artifacts moved to quarantine directory and marked `verificationState = quarantined`; re-download offer surfaced through contract; last-known-good installed version remains active and loadable while a new version is quarantined; verification re-run before every load (NFR-015).
- **Acceptance:** Corrupt artifact never becomes active; quarantined state visible to UI; last-known-good still loads after quarantine event; re-download path offered; verification runs before each load.
- **Tests:** Unit tests: hash mismatch, truncated file, metadata mismatch, quarantine directory behavior, last-known-good retention, verify-before-load; A4 E2E-07b coverage coordination.

## V7-T06 — Storage accounting and free-space display

- **Owner:** A3
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Status note:** deferred past 1.0 (D31, D20)
- **Depends on:** V7-T03
- **Requirements:** FR-073, NFR-008
- **Parallel group:** G7A
- **Deliverables:** Storage accounting in `Vocalis/Services/ModelManager/`: per-model and total model footprint, app data footprint, device free space; API exposed via `ModelManager` contract for Settings display and download guard; values computed from actual file sizes, not estimates.
- **Acceptance:** Displayed sizes match on-disk footprint within tolerance; free-space check integrated with download guard (V7-T04); no user data deleted to make space.
- **Tests:** Unit tests with fixture files for size computation and free-space thresholds; A4 E2E-07d coordination.

## V7-T07 — Model load/unload hooks and adapter lifecycle integration

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V7-T01
- **Requirements:** FR-003, FR-070, FR-071, NFR-012, NFR-043
- **Parallel group:** G7B
- **Deliverables:** In `Vocalis/Services/AI/`, `Vocalis/Services/Speech/`, `Vocalis/Services/TTS/`: adapter-facing load/unload hooks bound to `ModelManager` contract events; adapters resolve active verified model path per role (LLM/STT/TTS/VAD) at load time; unload releases memory when model deleted/rolled back; failed/missing/corrupt model load triggers fallback or usable manual path, never blank screen (NFR-012); no download/filesystem code in A2-owned files (A3 owns engine).
- **Acceptance:** Adapters load only verified installed models; rollback or delete triggers correct unload/reload; missing model degrades to text/phrase path with visible status; UI never sees concrete runtime types.
- **Tests:** Unit tests with fake model manager: load verified model, refuse quarantined model, unload on delete, reload on rollback; integration test with deterministic fake adapters in CI.

## V7-T08 — Model mode (Fast/Balanced/Accurate) and capability/thermal gating

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V7-T01, V7-T07
- **Requirements:** FR-025, FR-077, FR-078, NFR-004, NFR-005
- **Parallel group:** G7B
- **Deliverables:** Model mode selection (Fast/Balanced/Accurate) in `Vocalis/Services/AI/` routing to model variants per role where catalog provides them; device capability/RAM gating (Whisper Large v3 Turbo disabled on unsupported devices); thermal/battery state reporting hook with suggestion to switch to lighter model; manual-update mode support — no automatic model updates (FR-078), persisted preference via settings repository contract.
- **Acceptance:** Mode changes take effect at next load without restart; Whisper unavailable on unsupported device and not offered; thermal suggestion surfaced via contract; no auto-update ever triggers a download.
- **Tests:** Unit tests: mode-to-model routing, device gating matrix, thermal suggestion logic, manual-update persistence; memory ceiling check per mode on the Mac host (Lane B1) and on device (human gate H4).

## V7-T09 — Offline readiness evaluation and indicator state

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V7-T03, V7-T05
- **Requirements:** FR-004, FR-072, FR-097, NFR-010
- **Parallel group:** G7A
- **Deliverables:** Offline readiness computation in `Vocalis/Services/ModelManager/`: Ready only when required LLM + STT (per selected language) + TTS voice + phrase data are locally present and verified; per-role missing/unverified breakdown exposed via contract; app remains usable offline after install — phrase bank, typed text, and history work regardless of model state (FR-097); no network calls in any core flow after install.
- **Acceptance:** Indicator state matches actual verified availability; missing any required component shows Not Ready with reasons; phrase bank/text path works with zero models installed; airplane-mode core flows function.
- **Tests:** Unit tests for readiness matrix (all combinations of missing roles); A4 E2E-07 and airplane-mode audit; network-audit test confirming no outbound requests in core flows.

## V7-T10 — Settings/Model Manager UI: list, progress, actions, storage

- **Owner:** A1
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V7-T01
- **Requirements:** FR-003, FR-070, FR-073, FR-091, NFR-008, NFR-033
- **Parallel group:** G7C
- **Deliverables:** Model Manager screens in `Vocalis/Features/` (view models over `ModelManager` protocol only): installed/available model list with role, version, size, language, license attribution, status; download with progress, pause/resume/cancel/retry controls; verify/quarantine state display with re-download offer; delete with confirmation dialog; rollback to previous verified version action; storage usage and free-space display; empty state (no models), error states (download failed, insufficient space, quarantined), offline state; accessibility labels, hints, roles, focus order, accessibility identifiers for E2E; externalized strings for MVP en + pt-BR (es/de/it deferred post-MVP P1).
- **Acceptance:** All FR-003 actions operable via UI; delete requires confirmation; quarantined model clearly explained in plain language; VoiceOver can complete download, pause/resume, delete, rollback; Dynamic Type does not truncate critical status; no concrete runtime types in views.
- **Tests:** A4 UI/E2E coverage (E2E-07, 07b, 07c, 07d, 07e, 07f) against accessibility identifiers; A1 unit tests for view model state mapping; accessibility audit of Model Manager screens.

## V7-T11 — Offline readiness summary and model mode UI

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V7-T01
- **Requirements:** FR-004, FR-072, FR-077, FR-078, FR-091, FR-097, NFR-034, NFR-036
- **Parallel group:** G7C
- **Deliverables:** Offline readiness summary in Settings and a compact indicator on the main screen (Ready/Not Ready with per-role reasons, text + icon, never color alone); model mode selector (Fast/Balanced/Accurate) with plain-language descriptions; thermal/battery suggestion presentation; manual-update toggle (no auto-update); safe fallback messaging when AI unavailable — phrase bank and typed output remain usable; accessibility identifiers and localized strings.
- **Acceptance:** Indicator shows Ready only when readiness contract says Ready; reasons readable by VoiceOver; mode change persists and applies at next generation; fallback messaging present when models missing; status never conveyed by color alone.
- **Tests:** A4 UI tests for indicator states and mode selection; accessibility audit; unit tests for view model mapping from readiness contract.

## V7-T12 — Deterministic fake model manager and local model package fixture

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V7-T01
- **Requirements:** NFR-044, NFR-010
- **Parallel group:** G7D
- **Deliverables:** In `VocalisTestSupport/` and `TestFixtures/`: deterministic `FakeModelManager` implementing the frozen contract (scriptable download progress, pause/resume/cancel, verify success/failure, quarantine, rollback, delete, readiness states, storage values); local model package fixture (small artifact files with valid checksums, plus deliberately corrupt/truncated variants) so CI installs "models" from disk with no real internet; fixture manifest generation script in `scripts/e2e/`.
- **Acceptance:** Fakes drive all E2E-07 flows deterministically in CI; no network access required or attempted; corrupt fixture reliably fails checksum; fixture checksums are generated, not invented.
- **Tests:** Unit tests of fake behavior itself; CI run of E2E-07 suite entirely offline (network disabled job).

## V7-T13 — E2E-07 suite: install, offline-ready, corrupt, pause/resume, space, delete, rollback

- **Owner:** A4
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V7-T04, V7-T05, V7-T06, V7-T07, V7-T09, V7-T10, V7-T11, V7-T12
- **Requirements:** FR-003, FR-004, FR-070, FR-071, FR-072, FR-073, FR-074, NFR-010, NFR-015, NFR-025
- **Parallel group:** G7D
- **Deliverables:** XCUITest flows in `VocalisUITests/`: E2E-07 install model from local fixture → offline-ready state → airplane-mode text/speech flow; E2E-07b corrupt checksum → quarantine + re-download offer, last-known-good retained; E2E-07c pause/resume/cancel; E2E-07d insufficient space → download blocked, no user data deleted; E2E-07e delete model → UI reflects removal, phrase bank still works; E2E-07f rollback → previous verified version loads. Skipped or disabled E2E tests do not count as passing.
- **Acceptance:** All six E2E IDs pass deterministically in CI with fakes/fixture; failure output includes failing test ID and logs; no test skipped to achieve green.
- **Tests:** The E2E-07 suite itself; CI offline job (network disabled) green; accessibility identifiers stable.

## V7-T14 — Lane B real-device offline gate script and report

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V7-T13
- **Requirements:** FR-003, FR-004, FR-071, FR-072, FR-074, NFR-004, NFR-005, NFR-010, NFR-015
- **Parallel group:** G7D
- **Deliverables:** Device test script and checklist in `scripts/e2e/`: real download of approved model artifacts on physical iPad M1/M2; airplane-mode text + speech flow after install; corrupt-checksum quarantine and re-download; rollback to previous verified version; delete model; memory/OOM check (no jetsam crash, NFR-004) and thermal observation during install/load (NFR-005); gate report template with pass/fail evidence per step.
- **Acceptance:** Lane B gate passes on target device with real approved models; report records device model, OS, model versions, checksums, memory peaks; any failure blocks the version tag with logs. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Lane B script execution; E2E-07 flows repeated on device; manual checklist sign-off attached to gate report.

## V7-T15 — V7 gate: offline readiness, full E2E, device gate, tag v0.7.0-offline

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V7-T01, V7-T02, V7-T03, V7-T04, V7-T05, V7-T06, V7-T07, V7-T08, V7-T09, V7-T10, V7-T11, V7-T12, V7-T13, V7-T14
- **Requirements:** FR-003, FR-004, FR-070, FR-071, FR-072, FR-073, FR-074, FR-078, FR-089, FR-091, FR-097, NFR-010, NFR-015, NFR-024, NFR-044, NFR-048
- **Parallel group:** G7 (spine)
- **Deliverables:** Final merge integration; full CI run; gate checklist; tag `v0.7.0-offline`. Gate requires: all V0–V7 E2E tests pass continuously in CI (skipped/disabled tests do not count as passing); Lane B real-device offline gate with real downloaded approved models passes (E2E-07 flows on device, corrupt checksum, rollback, delete, no OOM); no open P0 defects; no regressions in V0–V6 E2E; no user content (audio, transcripts, personal data) in logs (FR-089, NFR-023); network audit confirms no outbound traffic in core offline flows (NFR-020); license attribution present for all shipped models (NFR-048).
- **Acceptance:** CI green across full test plan; Lane B gate report attached; zero P0 defects; tag `v0.7.0-offline` created on passing commit. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Full V0–V7 E2E suite in CI with E2E-07, E2E-07b, E2E-07c, E2E-07d, E2E-07e, E2E-07f green; Lane B device gate report; log-content audit; network audit; final gate checklist sign-off.
