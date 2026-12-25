# V6 — Local Speech Input and STT Tickets

Goal: deliver local speech fragment capture to local transcript to expansion. The user presses push-to-talk, audio is captured via AVAudioEngine, converted to model format, segmented by VAD, transcribed locally by the STT router (pt-BR fine-tuned Parakeet CoreML primary; base Parakeet TDT 0.6B v3 CoreML for en/es/de/it; Fluid Speech Mini CoreML English-only fast option; Whisper Large v3 Turbo CoreML accuracy fallback gated by device memory; Moonshine Streaming Tiny CoreML English-only tiny fallback), edited if needed, and fed into the V4 expansion pipeline. No audio ever leaves the device; temp audio is cleaned up deterministically; mic permission is requested only on first speech use with clear denied guidance and text/phrase fallback.

Parallel execution: A0 freezes the STT/audio/VAD/session contracts first, then A1 (UI + Accessibility), A2 (AI Runtime — critical path for capture, VAD, router, adapters), and A3 (STT model manifest metadata only) work in parallel, with A4 (QA + E2E) building fake audio/STT fixtures and the E2E suite concurrently. Maximum 3 production code writers (A0, A1, A2) plus A3 metadata and A4 QA, within the 4 code writers + QA cap. A0 owns project/CI/gate tickets; A4 owns all test deliverables and gate verification and is never assigned production code.

## V6-T01 — Freeze STT, audio, VAD, and session contracts

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** —
- **Requirements:** NFR-043, NFR-044, FR-013, FR-021
- **Parallel group:** G6A
- **Deliverables:** Frozen protocols in `Vocalis/Core/Contracts/`: `STTService`, `AudioCaptureService`, `VADService`, `STTRouter`, `STTResult` value type (transcript text, modelID/version, fallback reason, confidence/uncertainty only when the model provides it — never fabricated), and session state extensions for capturing/transcribing on the existing session state contract. Document each protocol's threading/cancellation semantics (cancel must immediately release buffers and tasks).
- **Acceptance:** Contracts reviewed and frozen; UI can be written against protocols only with zero MLX/CoreML/AVAudio concrete types; A1/A2/A4 notified; contract change rule documented.
- **Tests:** A4 adds contract conformance smoke tests with fake implementations; compile-time check that UI layer imports no AVAudio/CoreML symbols.

## V6-T02 — STT model manifest metadata and registry seed

- **Owner:** A3
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Status note:** deferred past 1.0 (D31, D20)
- **Depends on:** V6-T01
- **Requirements:** FR-022, FR-024, FR-025, FR-070, NFR-048
- **Parallel group:** G6A
- **Deliverables:** STT-only model manifest metadata in `Vocalis/Resources/ModelManifests/` and registry seed entries: pt-BR fine-tuned Parakeet CoreML (`neoemu/parakeet-tdt-0.6b-v3-ptBR-coreml` or approved equivalent), base Parakeet TDT 0.6B v3 CoreML, Fluid Speech Mini CoreML (English-only), Whisper Large v3 Turbo CoreML (device-gated), Moonshine Streaming Tiny CoreML (English-only). Each entry: modelID, version, language coverage, max window seconds, memory class, checksum metadata, license attribution. No download UI, no model manager UI — that is V7. Models are preinstalled/development-installed real artifacts for device gates.
- **Acceptance:** Manifest metadata loads without network; router can query language coverage, max window, and memory class from registry; licenses recorded for attribution.
- **Tests:** Unit tests for manifest parsing and language/memory-class lookup; A4 verifies no download code paths are exercised.

## V6-T03 — Microphone permission flow and denied guidance

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T01
- **Requirements:** FR-020, FR-023A, NFR-022, FR-097, NFR-033
- **Parallel group:** G6B
- **Deliverables:** Mic permission UX in `Vocalis/Features/`: permission requested only on first speech use (never at launch); pre-permission explainer; denied state with plain-language guidance linking to Settings and immediate fallback to text input and phrase bank; localized strings for MVP en + pt-BR (es/de/it deferred post-MVP P1); accessibility labels/hints and >= 56 pt primary targets.
- **Acceptance:** No permission prompt at launch; first speech tap triggers system prompt; denied path shows guidance + working text/phrase fallback; VoiceOver can complete the fallback path.
- **Tests:** Unit tests for permission state machine; E2E-06b (mic denied -> guidance + text fallback); accessibility audit of denied screen; NFR-022 check that no other permissions are requested.

## V6-T04 — Push-to-talk capture UI and listening state

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T01, V6-T03
- **Requirements:** FR-013, FR-012, FR-091, FR-092, NFR-032, NFR-034
- **Parallel group:** G6B
- **Deliverables:** Push-to-talk control supporting both hold and toggle modes; clear listening/recording state with visible stop and cancel controls; audio level indicator and recording timer present but never the sole status indicator (text/icon status always accompanies them); capturing/transcribing session states wired to the frozen session contract; accessibility identifiers for E2E; Dynamic Type and Switch Control operability.
- **Acceptance:** Hold and toggle both record; stop ends capture and starts transcription; cancel returns to clean idle; status is never color/animation-only; VoiceOver announces state changes.
- **Tests:** UI unit tests for hold/toggle state machine; E2E-06 and E2E-06d exercise the controls; accessibility audit (labels, focus order, 44 pt minimum, primary >= 56 pt).

## V6-T05 — AVAudioEngine capture and format conversion

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T01
- **Requirements:** FR-013, FR-021, FR-030, NFR-002, NFR-013
- **Parallel group:** G6C
- **Deliverables:** `AudioCaptureService` implementation in `Vocalis/Services/Speech/`: AVAudioEngine input tap, AVAudioConverter to model-required 16 kHz mono PCM, buffer accumulation, immediate cancel that stops the engine and releases all buffers/tasks, no UI-thread blocking, no audio leaving the process. Audio session configuration for recording with interruption handling.
- **Acceptance:** Captured audio is 16 kHz mono PCM as required by STT adapters; cancel mid-capture leaves consistent idle state; UI remains responsive during capture; zero network activity.
- **Tests:** Unit tests for converter output format and cancel semantics using injected buffers; integration test with fake capture adapter; NFR-030 UI responsiveness check during capture; network audit shows no audio transmission (FR-021).

## V6-T06 — VAD and deterministic segmentation

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T01, V6-T05
- **Requirements:** FR-014, FR-028, NFR-013
- **Parallel group:** G6C
- **Deliverables:** `VADService` in `Vocalis/Services/Speech/`: silence trimming, minimum speech segment ~0.3 s, per-model max window segmentation (e.g., 15 s for Parakeet) read from registry metadata, deterministic overlap/stitch for audio longer than the max window, immediate cancel releasing all pending segments/tasks.
- **Acceptance:** Short clips pass through unsegmented; long audio is split at model max window with deterministic stitch order (same input -> same output every run); sub-0.3 s noise segments dropped; cancel mid-segmentation is clean.
- **Tests:** Unit tests with synthetic PCM fixtures for trim/min-segment/window-split/stitch determinism; integration test with fake STT adapter counting segments; cancel-safety test.

## V6-T07 — STT router policy and language routing

- **Owner:** A2
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V6-T01, V6-T02, V6-T06
- **Requirements:** FR-016, FR-022, FR-023, FR-023A, FR-024, FR-025, FR-026, FR-030, NFR-012, NFR-043
- **Parallel group:** G6C
- **Deliverables:** `STTRouter` in `Vocalis/Services/Speech/`: selected pt-BR -> pt-BR fine-tuned Parakeet CoreML primary; en/es/de/it -> base Parakeet TDT 0.6B v3 CoreML; English-only fast option -> Fluid Speech Mini CoreML when installed; accuracy fallback -> Whisper Large v3 Turbo CoreML only if device memory check allows and not disabled; tiny fallback -> Moonshine Streaming Tiny CoreML (English only); no usable model -> manual text/phrase fallback path. Never silently accept wrong-language drift: mismatch surfaces an explicit state. `STTResult` carries modelID, model version, fallback reason, and confidence/uncertainty only when the model provides it. All inference off the UI thread; cancellation propagates.
- **Acceptance:** Routing table matches policy for every language/option combination including pt-BR first-class routing; memory gate blocks Whisper on insufficient devices and is disableable; fallback chain is user-visible, never silent; no fabricated confidence values; UI thread never blocked.
- **Tests:** Unit tests for routing table (including pt-BR), memory gate, fallback ordering, and wrong-language handling with fake adapters; integration test of full fallback chain; NFR-012 test that missing/corrupt model yields fallback or manual path, never blank screen.

## V6-T08 — CoreML STT adapters (pt-BR Parakeet, base Parakeet, Fluid Speech Mini, Whisper, Moonshine)

- **Owner:** A2
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Status note:** deferred past 1.0 (D31, D20)
- **Depends on:** V6-T01, V6-T02, V6-T07
- **Requirements:** FR-022, FR-023, FR-024, FR-025, FR-030, NFR-002, NFR-004, NFR-043
- **Parallel group:** G6C
- **Deliverables:** `STTService` conforming CoreML adapters in `Vocalis/Services/Speech/` for: pt-BR fine-tuned Parakeet (`neoemu/parakeet-tdt-0.6b-v3-ptBR-coreml` or approved equivalent), base Parakeet TDT 0.6B v3, Fluid Speech Mini (English-only), Whisper Large v3 Turbo (device-gated), Moonshine Streaming Tiny (English-only). Each adapter: loads preinstalled/development-installed artifacts, reports load failure cleanly for router fallback, respects max window from manifest, runs off main thread, supports cancellation, exposes only available confidence/uncertainty signals.
- **Acceptance:** Each adapter loads its real artifact on target iPad and transcribes its language fixtures; load failure triggers router fallback rather than crash; short utterance (<10 s) transcription ready < 1 s after release on target device (NFR-002); no OOM within device budget (NFR-004).
- **Tests:** Adapter unit tests against protocol with small real-artifact smoke on the Mac host (Lane B1) and on device (human gate H4); load-failure injection tests; latency measurement script for device gate; memory ceiling measurement per model.

## V6-T09 — Transcript edit UI and low-confidence state

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T01, V6-T04
- **Requirements:** FR-015, FR-023A, FR-027, FR-091, FR-099, NFR-032, NFR-036
- **Parallel group:** G6B
- **Deliverables:** Transcript review/edit screen shown before expansion: editable transcript, model attribution (modelID/version, fallback reason when applicable), low-confidence warning state offering edit/retry/fallback actions, retry re-runs STT, fallback triggers next router model or manual text entry. Edited transcript is used for expansion and marked as user-authored (FR-099). Transcript feeds the V4 expansion pipeline; history entry stores `inputSource: speech` plus STT metadata (modelID, fallback reason) via existing history contract; pt-BR localized transcript review/edit path (FR-023A).
- **Acceptance:** Transcript always editable before expansion in en and pt-BR; low-confidence state shows warning with all three actions; edited text flows to expansion and history correctly; user edits never silently regenerated; VoiceOver/Dynamic Type pass.
- **Tests:** UI unit tests for edit/retry/fallback state machine; E2E-06c (low confidence -> edit/retry/fallback); integration test that history stores inputSource and STT metadata; accessibility audit.

## V6-T10 — Temp audio storage, TTL, and cleanup

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T01, V6-T05
- **Requirements:** FR-076, FR-021, FR-080, NFR-020, NFR-023, NFR-025
- **Parallel group:** G6C
- **Deliverables:** Temp audio handling in `Vocalis/Services/Speech/`: buffers written only to the protected app container with a short TTL; deletion after STT result, on cancel, on error, and launch-time cleanup of stale files; no audio upload paths anywhere; no audio or transcript content in logs (log only non-content events).
- **Acceptance:** No temp audio file remains after result/cancel/error; launch cleanup removes stale files; network audit shows zero audio transmission; log inspection shows no content.
- **Tests:** Unit tests for TTL deletion and launch cleanup; integration tests for delete-on-result/cancel/error; security audit: no audio content in logs; network capture during full speech flow (feeds E2E-06e).

## V6-T11 — Fake audio capture and fake STT fixtures for CI

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T01
- **Requirements:** NFR-044, FR-021
- **Parallel group:** G6B
- **Deliverables:** In `VocalisTestSupport/` and `TestFixtures/`: fake `AudioCaptureService` replaying bundled PCM fixtures (short clip, long audio, silence-only, sub-0.3 s blip), fake `STTService` adapters returning scripted transcript/confidence/fallback/timeout/failure results, fake `VADService` with deterministic segment boundaries, launch-argument wiring to inject fakes in CI. No real mic or real models required in CI.
- **Acceptance:** All V6 Lane A E2E tests run deterministically on simulator with fakes; fixture set covers success, low-confidence, failure, timeout, and cancel paths.
- **Tests:** Fake adapter unit tests for determinism; CI run of full V6 suite green with zero real-model dependencies.

## V6-T12 — V6 E2E suite (Lane A)

- **Owner:** A4
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V6-T03, V6-T04, V6-T07, V6-T09, V6-T11
- **Requirements:** FR-012, FR-013, FR-015, FR-020, FR-021, FR-027, NFR-010, NFR-013, NFR-020
- **Parallel group:** G6D
- **Deliverables:** XCUITest flows in `VocalisUITests/`: E2E-06 (permission allowed -> fixture audio -> transcript -> candidates -> speak), E2E-06b (mic denied -> guidance + text fallback), E2E-06c (low confidence -> edit/retry/fallback), E2E-06d (cancel mid-recording and mid-transcription -> clean idle state, no stale result), E2E-06e (airplane mode / network blocked during full speech flow — everything still works, zero network attempts). Skipped or disabled tests do not count as passing.
- **Acceptance:** All five E2E IDs pass deterministically in CI on simulator with fakes; failures reported with logs, never skipped to green the build.
- **Tests:** The E2E suite itself; accessibility smoke on speech screens; network monitor assertion of zero outbound requests in E2E-06e.

## V6-T13 — V6 unit and integration test coverage

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T05, V6-T06, V6-T07, V6-T08, V6-T10
- **Requirements:** NFR-004, NFR-010, NFR-012, NFR-013, NFR-023, NFR-044
- **Parallel group:** G6D
- **Deliverables:** Integration tests in `VocalisTests/` covering: capture -> VAD -> router -> adapter pipeline with fakes; fallback chain on load failure/OOM simulation; cancel at every pipeline stage; cleanup verification after each terminal state; log-content audit test asserting no transcript/audio strings appear in captured logs; offline operation of the full speech path.
- **Acceptance:** Pipeline integration tests green; cancel-safety matrix complete; log audit passes; all tests deterministic in CI.
- **Tests:** The suite itself; CI run included in per-merge validation.

## V6-T14 — Lane B real-device speech gate script and report

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T08, V6-T10, V6-T12, V6-T13
- **Requirements:** FR-013, FR-021, FR-022, FR-023, FR-023A, FR-028, NFR-002, NFR-004, NFR-005
- **Parallel group:** G6D
- **Deliverables:** Device test script and checklist in `scripts/e2e/` run on physical iPad M1/M2 with development-installed real model artifacts: real mic push-to-talk (hold and toggle), pt-BR fine-tuned Parakeet loads and transcribes pt-BR fixture and live speech, base Parakeet second-language smoke (en/es/de/it fixture), fallback policy triggers on simulated model failure, temp audio cleanup verified on device, 30-minute mixed-session thermal/memory check with no OOM/jetsam, STT latency measurement (< 1 s for <10 s utterance). Produces written gate report.
- **Acceptance:** All checklist items pass on target device; pt-BR first-class speech flow passes with local UI/voice; report records model versions, latency, memory ceiling, thermal state; any failure blocks the version tag. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Device gate script execution; E2E-06 family re-verified on device where feasible; cleanup verification via container inspection.

## V6-T15 — V6 gate: integration, full CI, device gate, tag `v0.6.0-speech`

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V6-T01, V6-T02, V6-T03, V6-T04, V6-T05, V6-T06, V6-T07, V6-T08, V6-T09, V6-T10, V6-T11, V6-T12, V6-T13, V6-T14
- **Requirements:** FR-021, FR-076, FR-023A, NFR-010, NFR-011, NFR-020, NFR-023, NFR-044
- **Parallel group:** G6D
- **Deliverables:** Merge order A0 contracts -> A3 metadata -> A2 services -> A1 UI -> A4 tests; full CI run; signed device build; verify all V0 through V6 Lane A E2E tests pass continuously in CI (skipped/disabled tests do not count as passing); Lane B speech gate report accepted with pt-BR first-class flow; no open P0 defects; no regressions in V0–V5 E2E; no content in logs; no OOM on target iPad; tag `v0.6.0-speech`.
- **Acceptance:** CI green across the full V0–V6 E2E set; Lane B gate report signed off; zero P0 defects; log and network audits clean; tag created and pushed. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Full CI suite (all versions) including E2E-06, E2E-06b, E2E-06c, E2E-06d, E2E-06e green; Lane B device gate; final log/network audit; regression diff against V5 tag.
