# V8 — MVP Release Candidate: Privacy, Security, Accessibility, Export/Import Tickets

Goal: harden the Vocalis native iPad app into the MVP release candidate. V8 delivers the local export/import bundle, delete-all and retention cleanup, optional app lock, local-only content-free diagnostics, thermal/memory fallback policy, a full accessibility pass, error/empty/offline state completion across all screens, pt-BR + English MVP localization verification, App Store privacy/license attribution prep, and the final performance/thermal baseline. All E2E-00 through E2E-08 must pass continuously in CI, with Lane B real-model device gates and a Lane C manual accessibility/security audit, ending in the `v1.0.0-mvp` tag.

Parallel execution: A0, A1, A2, and A3 are the four code-writing agents working concurrently (max 4 code writers), plus A4 QA who owns tests, fixtures, fakes, E2E scripts, and gate evidence but writes no production code. A0 first freezes the `ExportImportService`, `SecurityService`, and `DiagnosticsService` contracts plus final session/error states in `Vocalis/Core/Contracts/`; after the freeze, A3 (export/import, delete-all, app lock, diagnostics, backup protection), A2 (thermal/memory fallback policy and real-model tuning), and A1 (accessibility remediation, error/empty/offline states, privacy/export/app-lock UI, localization) work in parallel groups G8A/G8B/G8C, with A4 building the E2E-08 suite in G8D. A0 owns CI, release coordination, attribution, and the final gate ticket.

## V8-T01 — Freeze V8 contracts: ExportImportService, SecurityService, DiagnosticsService, final states

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V7-T15
- **Requirements:** FR-083, FR-084, FR-087, FR-089, NFR-043, NFR-045
- **Parallel group:** G8A (blocking for G8B/G8C/G8D)
- **Deliverables:** Frozen protocols in `Vocalis/Core/Contracts/`: `ExportImportService` (export bundle with manifest schemaVersion/appVersion/exportedCategories/checksums; import with validation + preview + confirmation result types), `SecurityService` (app lock enable/disable/authenticate, file protection helpers), `DiagnosticsService` (ring buffer record with timings/errors/device/thermal state/model ID only), and final session/error state enums shared by UI; contract change-notification to A1/A2/A3/A4.
- **Acceptance:** Contracts compile; UI depends only on protocols; no concrete SwiftData/CoreML/AVAudio/LocalAuthentication types leak into UI-facing signatures; all V8 tickets can start in parallel.
- **Tests:** A4 contract conformance smoke with fakes; build check in CI.

## V8-T02 — Local export bundle implementation

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V8-T01
- **Requirements:** FR-008, FR-083, FR-080, NFR-020, NFR-026
- **Parallel group:** G8B
- **Deliverables:** `Vocalis/Services/ExportImport/**` export path: user-initiated local profile bundle for profile, phrase bank, settings, and documented selected data classes only; manifest with schemaVersion, appVersion, exportedCategories, per-file checksums; local file output via Files/document picker/share sheet; no CloudKit sync or network upload; atomic temp-file write then move.
- **Acceptance:** Export produces a valid local profile bundle (FR-008) with correct manifest and checksums; user-initiated through Files/AirDrop only; no network activity; exported temp files land in app-managed location cleaned by retention.
- **Tests:** A4 unit tests for manifest/checksum generation and export reachability via Files/share sheet; A3 unit tests for category selection; E2E-08b (with V8-T04); network-capture check shows no upload.

## V8-T03 — Local import with validation, preview, and safe rejection

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V8-T02
- **Requirements:** FR-008, FR-084, FR-081, NFR-014, NFR-025
- **Parallel group:** G8B
- **Deliverables:** Import path: schema/size/checksum validation before any write; preview of bundle contents; explicit user confirmation before applying; staged apply with atomic transaction so invalid/unsupported/oversized/malformed/malicious/prompt-injection bundles are rejected with no partial corruption; documented rejection reasons surfaced to UI via contract.
- **Acceptance:** Valid local profile bundle imports fully or not at all (FR-008); all rejection classes handled safely; no content from rejected bundles persisted or logged.
- **Tests:** A4 unit tests for each rejection class (bad schema, bad checksum, oversized, malformed, injected prompt strings in fields); E2E-08c; E2E-08b round-trip; confirm-import prompt shown before any write.

## V8-T04 — Delete all data, model deletion separation, and retention cleanup

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V8-T01
- **Requirements:** FR-081, FR-090, FR-076, NFR-025, NFR-014, NFR-023
- **Parallel group:** G8B
- **Deliverables:** Delete-all in `Vocalis/Persistence/**` + `Vocalis/Services/ModelManager/**`: removes DB rows, caches, temp audio, exported temp files, diagnostics records; clears history, phrase bank, profile, settings as documented; models deleted separately by explicit user choice; retention cleanup on launch and session end for temp audio/transcript buffers; no content written to logs during deletion.
- **Acceptance:** Delete-all leaves no user data residue (verified by file/DB inspection); models remain unless separately deleted; retention cleanup runs on launch and session end; logs contain no content.
- **Tests:** A4 unit tests for cleanup completeness; E2E-08d (DB/files/temp audio cleared, no content in logs); E2E-08b round-trip.

## V8-T05 — App lock via device authentication and file/backup protection

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V8-T01
- **Requirements:** FR-087, NFR-021, NFR-022
- **Parallel group:** G8B
- **Deliverables:** `Vocalis/Services/Security/**`: `SecurityService` implementation using LocalAuthentication; enabling requires device passcode/biometric availability and disabling requires successful auth; app lock gates UI access on launch/foreground; background snapshot privacy (sensitive content hidden in app switcher); data protection classes for local files; Keychain usage for lock state; backup/file protection documented.
- **Acceptance:** Lock enabled gates all UI behind auth; disable requires auth; snapshots show no content; protection classes applied to sensitive stores; works offline.
- **Tests:** A3 unit tests for lock state transitions with LA fake; A4 E2E-08e (enable/auth/disable); security checklist item for file protection.

## V8-T06 — Local-only diagnostics ring buffer and content-free logging

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V8-T01
- **Requirements:** FR-089, FR-100, NFR-023, NFR-045, NFR-027
- **Parallel group:** G8B
- **Deliverables:** `DiagnosticsService` implementation: bounded ring buffer storing timings, error codes, device/thermal state, model ID only; never raw audio, transcripts, profile, or candidate content; user-initiated export only; no analytics or crash SDK; audit of all logging call sites to guarantee content-free logs; local activity view data (selected model, timestamp, failure status) per FR-100.
- **Acceptance:** Ring buffer bounded and content-free by construction and by audit; export only via explicit user action; no telemetry SDK in dependency graph.
- **Tests:** A4 unit tests asserting no content fields in records; log-inspection test scanning output for fixture content strings; network capture verification shows no content upload; E2E-08d log check.

## V8-T07 — Thermal/memory/battery fallback policy and real-model tuning

- **Owner:** A2
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V8-T01
- **Requirements:** FR-077, FR-023, FR-025, NFR-004, NFR-005, NFR-006, NFR-012
- **Parallel group:** G8C
- **Deliverables:** In `Vocalis/Services/AI/**`, `Vocalis/Services/Speech/**`, `Vocalis/Services/TTS/**`: fast/balanced/accurate fallback policy driven by thermal/memory state; idle model unload under memory/thermal pressure via V7 load/unload hooks; guarantee STT and LLM never run simultaneously unless measured safe on target device; user-visible thermal/fallback suggestion state exposed through contracts; real-model tuning of fallback thresholds on M1/M2 iPad; documented battery measurement method.
- **Acceptance:** Policy switches models/unloads under simulated pressure; no concurrent STT+LLM unless measured safe and documented; fallback suggestion visible in UI; thresholds tuned against Lane B1 measurements and confirmed on iPad (human gate H4).
- **Tests:** A2 unit tests for policy decisions with fake thermal/memory states; A4 pressure-simulation integration tests; Lane B 30-minute soak (V8-T12) validates no OOM/crash.

## V8-T08 — Full accessibility remediation pass

- **Owner:** A1
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V8-T01
- **Requirements:** FR-091, FR-092, FR-093, FR-094, FR-095, FR-096, NFR-030, NFR-031, NFR-032, NFR-033, NFR-034, NFR-035, NFR-036, NFR-047
- **Parallel group:** G8C
- **Deliverables:** In `Vocalis/Features/**`, `Vocalis/DesignSystem/**`, `Vocalis/Accessibility/**`: VoiceOver labels/roles/hints/focus order/announcements on all P0 flows; Switch Control + full keyboard-only operability; Dynamic Type up to largest accessibility sizes without blocking primary actions or truncating critical content; high contrast support; Reduce Motion honored; target sizes >= 44 pt with primary communication actions >= 56 pt; no color-only status (icon/text accompany color cues); large-text face-to-face presentation accessible; accessible states for export/import, app lock, diagnostics, privacy summary, and model manager screens.
- **Acceptance:** All P0 flows operable via VoiceOver, Switch Control, and keyboard; largest Dynamic Type sizes keep primary actions reachable; contrast and motion checks pass; audit-ready.
- **Tests:** A4 E2E-08f accessibility smoke (labels/focus, large text, switch/keyboard identifiers); A1 automated accessibility audit in CI; Lane C manual VoiceOver/Switch Control audit (V8-T13).

## V8-T09 — Error/empty/offline state completion across all screens

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V8-T01
- **Requirements:** FR-097, FR-098, FR-020, FR-023, FR-027, NFR-010, NFR-012, NFR-013, NFR-033
- **Parallel group:** G8C
- **Deliverables:** Complete error/empty/offline states in `Vocalis/Features/**` for: model missing/corrupt, mic denied, low STT confidence, LLM timeout, TTS failure, thermal warning, storage full, offline with and without model ready, empty history/phrase bank/search results; safe fallbacks keep phrase bank, typed output, and curated urgent phrases usable without AI; consistent plain-language copy; no blank screens.
- **Acceptance:** Every listed state has a designed, accessible screen with a recovery path; urgent phrase path works with no model loaded; states reachable in tests via fakes.
- **Tests:** A4 UI tests driving each state via fake adapters; E2E-08 and E2E-08g cover offline paths; unit tests for state mapping via contracts.

## V8-T10 — Export/import/app lock/diagnostics/privacy UI and pt-BR + English localization verification

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V8-T01
- **Requirements:** FR-008, FR-083, FR-084, FR-086, FR-087, FR-089, FR-100, NFR-026, NFR-042
- **Parallel group:** G8C
- **Deliverables:** In `Vocalis/Features/**` and UI strings: export flow (category selection, share sheet) for local profile bundle, import flow (preview + explicit confirmation + rejection reasons), app lock settings (enable/disable with auth states), diagnostics viewer + user-initiated export, plain-language privacy summary (permissions, storage, network behavior, local-only), delete-all confirmation with model-deletion separation; verify pt-BR + English MVP localization of all V8 strings; es/de/it remain P1 post-MVP (documented); accessible per V8-T08 standards.
- **Acceptance:** All V8 flows complete in both pt-BR and English; local profile export/import is user-initiated and explicit; privacy summary accurate; import confirmation explicit; no untranslated MVP strings.
- **Tests:** A4 E2E-08b/08c/08e/08g localized runs; pt-BR Lane B end-to-end gate (V8-T12); UI snapshot checks for both locales.

## V8-T11 — E2E-08 suite, security/network/log tests, and fixtures

- **Owner:** A4
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V8-T01, V8-T02, V8-T03, V8-T04, V8-T05, V8-T06, V8-T08, V8-T09, V8-T10
- **Requirements:** FR-005, FR-008, FR-080, FR-081, FR-082, FR-083, FR-084, FR-087, FR-089, FR-091, NFR-010, NFR-020, NFR-023, NFR-025, NFR-047
- **Parallel group:** G8D
- **Deliverables:** In `VocalisUITests/**`, `VocalisTests/**`, `VocalisTestSupport/**`, `TestFixtures/**`, `scripts/e2e/**`: E2E-08 full MVP flow (text + speech + phrase + style + TTS + history offline); E2E-08b local profile export -> delete all -> import round-trip; E2E-08c invalid import rejected safely; E2E-08d delete-all clears DB/files/temp audio with no content in logs; E2E-08e app lock enable/auth/disable; E2E-08f accessibility smoke; E2E-08g full offline end-to-end with no network requests; no-account first-launch check proving core access without login/email/phone/server (FR-005, FR-082); fixtures for valid/invalid/malicious bundles; network-capture and log-inspection scripts; ensure skipped/disabled E2E tests do not count as passing in CI reporting.
- **Acceptance:** All E2E-08, E2E-08b–E2E-08g tests run deterministically in CI with fakes; network capture shows zero content upload; log scan finds no fixture content; no-account/offline launch reaches the input screen without any account or server; CI fails on any skip/disable of required E2E IDs.
- **Tests:** E2E-08, E2E-08b, E2E-08c, E2E-08d, E2E-08e, E2E-08f, E2E-08g; no-account airplane-mode launch assertion; plus all E2E-00 through E2E-07 regression runs in Lane A.

## V8-T12 — Lane B real-model device gates: 30-minute soak, pt-BR end-to-end, offline, network capture

- **Owner:** A4
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V8-T07, V8-T11
- **Requirements:** FR-022, FR-072, FR-077, NFR-004, NFR-005, NFR-006, NFR-010, NFR-020, NFR-040
- **Parallel group:** G8D
- **Deliverables:** `scripts/e2e/**` device scripts and reports: 30-minute mixed soak on M1/M2 iPad (speech + LLM + TTS + history) with low-power, background/foreground, and interruption scenarios; pt-BR real-model end-to-end using the pt-BR fine-tuned Parakeet CoreML (`neoemu/parakeet-tdt-0.6b-v3-ptBR-coreml` or approved equivalent); full offline run after models installed; network capture proving no content upload; documented final performance/thermal/battery baseline (per-model memory ceiling, %/hour battery, latency figures vs NFR-001/002/003).
- **Acceptance:** Soak completes with no OOM/crash and thermal fallback policy demonstrably engages; pt-BR flow passes end-to-end; offline run makes zero network requests; baseline document committed under `docs/vocalis-ipad/`. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Lane B soak script report; E2E-08g on device with network monitor; pt-BR gate checklist; A2 threshold validation against soak data.

## V8-T13 — Lane C manual accessibility audit and security/privacy checklist

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V8-T05, V8-T06, V8-T08, V8-T09, V8-T10
- **Requirements:** FR-091, FR-092, FR-094, FR-095, FR-096, FR-086, NFR-021, NFR-022, NFR-023, NFR-026, NFR-027, NFR-030, NFR-031, NFR-032, NFR-047
- **Parallel group:** G8D
- **Deliverables:** Audit evidence pack: manual VoiceOver and Switch Control audit of all P0 flows performed with A1 (accessibility owner) sign-off; security/privacy checklist (permissions least-privilege, file protection classes, no telemetry SDK, content-free logs, privacy summary accuracy, delete-all completeness, app lock behavior); defect list with severities routed to owning agents.
- **Acceptance:** Audit passes with no open P0 accessibility or security findings; checklist signed; evidence attached to gate ticket. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Manual audit checklists; E2E-08f; E2E-08d/08e/08g as automated backing evidence.

## V8-T14 — App Store privacy/license attribution prep and known limitations

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V8-T06, V8-T10
- **Requirements:** FR-086, NFR-026, NFR-027, NFR-048, NFR-050, NFR-054, NFR-055
- **Parallel group:** G8A
- **Deliverables:** App Store privacy nutrition-label inputs matching actual behavior (no data collection, local-only); model license/attribution file covering all shipped model artifacts in the V7 catalog and any bundled default — chosen local LLM artifact, pt-BR fine-tuned Parakeet CoreML, base Parakeet TDT 0.6B v3 CoreML, Fluid Speech Mini CoreML English option, Whisper Large v3 Turbo CoreML fallback, Moonshine Streaming Tiny CoreML English fallback, and VAD model if bundled — with redistribution terms verified; note that Apple system TTS voices are OS-provided; known-limitations document (non-diagnostic positioning, no voice cloning in MVP, device gating for Whisper fallback, es/de/it post-MVP); AI-generated vs authored transparency statement per NFR-054.
- **Acceptance:** Attribution file lists all shipped models/artifacts with licenses matching manifests, including the LLM artifact and Fluid Speech Mini; nutrition labels match network-capture and telemetry findings; limitations reviewed by product owner.
- **Tests:** A4 verification that attribution content matches every shipped model manifest (LLM, STT including Fluid Speech Mini, VAD if shipped); privacy summary cross-check against E2E-08g network capture.

## V8-T15 — V8 MVP release gate

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V8-T01, V8-T02, V8-T03, V8-T04, V8-T05, V8-T06, V8-T07, V8-T08, V8-T09, V8-T10, V8-T11, V8-T12, V8-T13, V8-T14
- **Requirements:** FR-005, FR-008, FR-082, NFR-005, NFR-010, NFR-011, NFR-020, NFR-025, NFR-030, NFR-047, NFR-048
- **Parallel group:** G8A
- **Deliverables:** Final gate checklist and release review: all E2E-00 through E2E-08 pass continuously in Lane A CI with no skipped/disabled required tests; Lane B gates pass (30-minute soak, pt-BR end-to-end, offline with zero network requests, network capture); Lane C gates pass (manual VoiceOver/Switch Control audit, security/privacy checklist); no-account first launch and server-free operation verified (FR-005, FR-082); local profile export/import round-trip verified (FR-008); no open P0 requirement defect; no regressions vs prior version tags; no content in logs verified; known limitations documented; performance/thermal/battery baseline published; attribution complete for all shipped models including LLM artifact and Fluid Speech Mini; signed release build; tag `v1.0.0-mvp` after release review.
- **Acceptance:** No-account/offline launch reaches core input with zero login/email/phone/server; local profile export/import round-trip passes; attribution covers all shipped models; every gate item green with evidence links; A0 creates `v1.0.0-mvp` tag; release review recorded. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Full E2E-00 through E2E-08 suite in CI including E2E-08, E2E-08b, E2E-08c, E2E-08d, E2E-08e, E2E-08f, E2E-08g green; no-account launch assertion; E2E-08b local export/import round-trip; Lanes B device gate reports; Lane C audit evidence; log-inspection, network-capture, and attribution-manifest cross-check reports.
