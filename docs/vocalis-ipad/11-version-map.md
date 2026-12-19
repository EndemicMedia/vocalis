# 11 — Version Map: Empty Xcode App to MVP

## 1. Version Strategy

Each version is a vertical, testable increment. A version is done only when:
1. Features listed are implemented.
2. All E2E tests assigned to that version pass in CI deterministic lane.
3. Required real-model gates pass on the Mac host (Lane B1) for versions that use AI, audio, TTS, or model install.
4. No regression in previous E2E tests.
5. A0 tags the version when all automated gates pass. Physical-iPad (Lane B2) and manual (Lane C) items are human gates tracked in `14-human-gates.md`; all must close before `v1.0.0-mvp`.

**MVP boundary: V8.** V8 includes basic daily-use features and all P0 E2E tests passing. P1/P2 enhancements remain later.

## 2. Test Lanes

### Lane A — CI deterministic E2E
- Runs on iPad simulator.
- Uses fake adapters for LLM, STT, TTS, model manager, and audio fixtures.
- No network, no large model downloads.
- Every version must pass all E2E tests from V0 through current version.

### Lane B1 — Mac host real-model gate (autonomous)
- Runs on the Apple Silicon Mac with real models via `xcodebuild test -scheme VocalisKit-Package -destination 'platform=macOS'` (MLX needs Xcode's Metal build); checks correctness, pt-BR quality, guardrails, and wiring without an iPad.
- Required from V4 (LLM) and V6 (STT); results go to `evidence/Vn/`.

### Lane B — Physical iPad real-model gate (Lane B2, human gate H4)
- Runs on iPad M1/M2 with real models and real microphone/TTS.
- Human gate H4. Required starting V4 (LLM), V6 (STT), V7 (model manager), V8 (full MVP), recorded as pending until you run it.
- V4–V6 real-device gates use preinstalled/development-installed model artifacts; V7 delivers the user-facing download/verify/rollback/offline-readiness model manager.
- Verifies latency, memory, thermal, offline, model integrity, pt-BR behavior.
- Not a substitute for Lane A; both required.

### Lane C — Manual accessibility/security/pilot gate
- V8 MVP RC: manual VoiceOver, Switch Control, keyboard, Dynamic Type, high contrast, and reduce-motion audit plus security/privacy checklist.
- Network capture/no upload, delete-all, app lock, and logs inspection.
- Post-V8 public launch: AAC user/SLP pilot feedback before public release.

## 3. E2E Test IDs

| ID | Test file (proposed) | Covers |
|---|---|---|
| E2E-00 | `E2E00LaunchTests.swift` | Build, launch, placeholder/ready screen |
| E2E-01 | `E2E01NavigationTests.swift` | Sidebar/tabs, all destinations including Personalize placeholder, return navigation |
| E2E-02 | `E2E02PhraseBankTests.swift` | Add/edit/favorite/delete phrase, undo, relaunch persistence |
| E2E-02b | `E2E02bHistoryTests.swift` | History store/read/delete; history-off mode persists no text |
| E2E-03 | `E2E03SpeakHistoryTests.swift` | Phrase speak, TTS state, stop/replay, history entry |
| E2E-03b | `E2E03bHistoryPhraseTests.swift` | Save history utterance as phrase, delete/clear history, relaunch persistence |
| E2E-03c | `E2E03cNoModelsSpeakTests.swift` | Phrase bank direct speak works with no AI models installed |
| E2E-04 | `E2E04TextExpansionTests.swift` | Fragment -> candidates -> select -> TTS -> history |
| E2E-04b | `E2E04bEditCandidateTests.swift` | Edit candidate -> speak edited text, user-authored marking |
| E2E-04c | `E2E04cCancelFallbackTests.swift` | Retry/cancel/timeout -> safe fallback, no stale results |
| E2E-04d | `E2E04dInputValidationTests.swift` | Empty input no-op; malformed model output rejected |
| E2E-05 | `E2E05PersonalizationTests.swift` | Style change -> next expansion; persistence after relaunch |
| E2E-05b | `E2E05bUrgentTests.swift` | Urgent curated phrases speak without LLM |
| E2E-05c | `E2E05cPtbrFlowTests.swift` | pt-BR onboarding -> communicate -> phrase -> TTS in Portuguese |
| E2E-05d | `E2E05dContextFeedbackResetTests.swift` | Context/vocab/feedback persistence; learned prefs; reset leaves history |
| E2E-06 | `E2E06SpeechInputTests.swift` | Mic allowed, fixture audio -> transcript -> candidates -> speak |
| E2E-06b | `E2E06bMicDeniedTests.swift` | Mic denied -> guidance + text/phrase fallback |
| E2E-06c | `E2E06cLowConfidenceTests.swift` | Low confidence -> edit/retry/fallback |
| E2E-06d | `E2E06dCancelSpeechTests.swift` | Cancel mid-recording/transcription -> clean idle |
| E2E-06e | `E2E06eOfflineSpeechTests.swift` | No network during speech flow |
| E2E-07 | `E2E07ModelManagerTests.swift` | Install from local fixture -> ready -> offline text/speech flow |
| E2E-07b | `E2E07bCorruptModelTests.swift` | Corrupt checksum -> quarantine, re-download offer, last good retained |
| E2E-07c | `E2E07cDownloadControlsTests.swift` | Pause/resume/cancel download |
| E2E-07d | `E2E07dStorageTests.swift` | Insufficient space blocks download, no user data deletion |
| E2E-07e | `E2E07eDeleteModelTests.swift` | Delete model -> UI updates, phrase bank works |
| E2E-07f | `E2E07fRollbackTests.swift` | Rollback -> previous verified version loads |
| E2E-08 | `E2E08MvpFlowTests.swift` | Full MVP flow: text + speech + phrase + style + TTS + history offline |
| E2E-08b | `E2E08bExportImportTests.swift` | Export -> delete-all -> import round-trip |
| E2E-08c | `E2E08cInvalidImportTests.swift` | Invalid/unsupported/malformed import rejected safely |
| E2E-08d | `E2E08dDeleteAllTests.swift` | Delete-all clears DB/files/temp audio; no content in logs |
| E2E-08e | `E2E08eAppLockTests.swift` | App lock enable/auth/disable |
| E2E-08f | `E2E08fAccessibilityTests.swift` | Accessibility smoke: labels/focus, large text, switch/keyboard identifiers |
| E2E-08g | `E2E08gOfflineTests.swift` | Full offline end-to-end after install, zero network requests |

## 4. Version Details

### V0 — Empty Xcode App

Goal: buildable native iPad skeleton with test targets and CI.

Features:
- SwiftUI app target `Vocalis`, iPad-only, deployment target iPadOS 18+ (confirm in Phase 0).
- Placeholder screen showing `Vocalis`.
- Unit test target and UI test target configured.
- No third-party dependencies unless required by test harness.
- Basic bundle identifier, app icon placeholder, launch screen.
- CI builds app and runs smoke test.

Agents: A0 only.

E2E:
- E2E-00: app launches; `Vocalis` placeholder visible; no crash.

Exit gate:
- Clean build and E2E-00 on the headless iPad simulator; signed device build is human gate H1.
- CI green.
- A0 tags `v0.0.0-empty`.

### V1 — App Shell and Navigation

Goal: stable UI shell and accessibility identifiers for all future flows.

Features:
- Navigation with Communicate, Phrases, History, Personalize (placeholder for V5), Settings.
- Placeholder content for each destination.
- Design tokens, typography, spacing, color semantics.
- Accessibility identifiers for root screens and tabs.
- App environment injection seam for test doubles.
- Basic error/status component.
- Externalized localized-string scaffolding for en + pt-BR (es/de/it post-MVP P1).

Agents: A0, A1, A4 (max 2 code + QA).

E2E:
- E2E-00 launch.
- E2E-01 navigate every top-level screen and return.
- Landscape/portrait smoke.

Exit gate:
- All V0–V1 E2E pass.
- No UI-thread warnings.
- A0 tags `v0.1.0-shell`.

### V2 — Local Data, Phrase Bank, History Foundation

Goal: persistent local data works offline with no AI.

Features:
- SwiftData/SQLite schema for phrase bank, history, settings, profile basics.
- Repositories with migration version.
- Seed phrase bank including English and Brazilian Portuguese starter phrases.
- Phrases UI: list, search, add, edit, favorite, delete, undo.
- History persistence foundation (entries written/read; UI minimal).
- History disable setting.
- No network calls.
- App data protection baseline.

Agents: A0, A1, A3, A4 (max 3 code + QA).

E2E:
- E2E-02 add/edit/favorite/delete phrase; data survives relaunch.
- E2E-02b history store/read/delete; history-off mode.
- Offline check: no network needed.

Exit gate:
- All V0–V2 E2E pass.
- Unit tests for repositories, validation, migrations.
- A0 tags `v0.2.0-data`.

### V3 — Local TTS, Direct Phrase Speak, History

Goal: user can speak stored phrases and see history, fully offline.

Features:
- `AVSpeechSynthesizer` adapter.
- Tap phrase -> speak; output card; stop/replay.
- Speaking state and TTS error fallback.
- pt-BR voice availability check.
- History records phrase speak; delete single/clear.
- Save history utterance as phrase.
- Works with no AI models installed.

Agents: A0, A1, A2, A3, A4 (max 4 code + QA).

E2E:
- E2E-03 tap phrase -> speaking state -> stop/replay; history entry created.
- E2E-03b history save-as-phrase; delete history; relaunch persistence.
- E2E-03c phrase bank works with models uninstalled.

Exit gate:
- All V0–V3 E2E pass.
- TTS start latency measured/targeted; offline works.
- No content logs.
- A0 tags `v0.3.0-speak`.

### V4 — Local Text Expansion (LLM) + Candidates

Goal: text fragment -> local LLM candidates -> select/edit/speak.

Features:
- `LLMService` protocol + one local runtime adapter (MLX Swift or confirmed CoreML-LLM path).
- Preinstalled model fixture for CI; real model on device.
- Prompt builder with bounded context.
- Structured candidate parser.
- Guardrails: non-empty, length, meaning preservation checks.
- Candidate UI: original fragment, 2–3 candidates, speak/edit/save/retry.
- History stores input + selected candidate + model metadata.
- Cancel/retry/timeout handling.
- Fake LLM adapter for deterministic CI.

Agents: A0, A1, A2, A3, A4 (max 4 code + QA).

E2E (Lane A):
- E2E-04 type fragment -> candidates shown -> select -> TTS state -> history.
- E2E-04b edit candidate -> speak edited text.
- E2E-04c retry/cancel/timeout -> safe fallback.
- E2E-04d empty input no-op; malformed model output rejected.
- Phrase-bank fallback when LLM fails.

Lane B device gate:
- Real local model loads on M1/M2 iPad.
- 2–3 valid candidates within latency budget.
- No OOM; cancellation works.
- pt-BR fragment produces pt-BR candidate in real-model smoke.

Exit gate:
- All V0–V4 E2E Lane A pass.
- Lane B real-model baseline report recorded.
- Guardrail/golden eval baseline report.
- A0 tags `v0.4.0-text-expand`.

### V5 — Personalization, Styles, Urgent Mode, pt-BR Text MVP

Goal: daily-use text communication with style and Brazilian Portuguese first-class.

Features:
- First-run onboarding in pt-BR + English: local-only privacy explanation, language choice, accessibility setup, display name/communication preferences, storage/model-setup explanation (full download UI arrives in V7).
- Style presets (casual, formal, warm, concise, witty, custom) + editor.
- Context presets (home, school, work, clinic, restaurant).
- Custom vocabulary and pronunciation hints.
- Explicit local feedback (good/bad/edit/accepted) with visible, editable learned-preferences view and resettable personalization independent of history.
- Urgent mode: curated urgent phrase sheet works without LLM; short direct expansion when available.
- Quick Wit/expressive controls (basic) and tone/mood hints (text + icon, never color-only).
- pt-BR UI/localization for MVP flows; pt-BR seeded phrase bank and TTS voice check.
- LLM prompt variants evaluated on pt-BR fragments.
- History search/tag basics.

Agents: A0, A1, A2, A3, A4.

E2E:
- E2E-05 change style -> next expansion request reflects style (fake LLM assertion) and UI persists after relaunch.
- E2E-05b urgent mode opens curated phrases and speaks without LLM.
- E2E-05c pt-BR locale: onboarding/communicate/phrase/TTS flow in Portuguese.
- E2E-05d context/vocabulary/feedback persistence; learned preferences visible/editable; reset personalization leaves history intact.

Exit gate:
- All V0–V5 E2E pass.
- pt-BR text flow passes on device with real model.
- MVP text-only communication usable end-to-end.
- A0 tags `v0.5.0-personalized`.

### V6 — Local Speech Input and STT

Goal: local speech fragment capture -> local transcript -> expansion.

Features:
- Microphone permission flow (request on first use).
- AVAudioEngine capture + AVAudioConverter to model format.
- Push-to-talk control (hold or toggle).
- VAD/segmentation for short clips and long audio.
- STT router:
  - `pt-BR` -> pt-BR fine-tuned Parakeet CoreML primary.
  - en/es/de/it -> base Parakeet v3 CoreML (es/de/it UI localization is post-MVP P1).
  - English-only fast option -> Fluid Speech Mini CoreML.
  - fallback -> Whisper Large v3 Turbo CoreML gated by device; Moonshine tiny fallback.
- Transcript edit UI.
- Low-confidence state with retry/fallback/edit.
- Audio capture test fixture injection for CI.
- No audio upload; temp audio cleanup.

Agents: A0, A1, A2, A4 (+A3 model metadata only).

E2E (Lane A with fake audio/STT):
- E2E-06 mic permission allowed -> fixture audio -> transcript -> candidates -> speak.
- E2E-06b mic denied -> guidance + text fallback.
- E2E-06c low confidence -> edit/retry/fallback.
- E2E-06d cancel mid-recording/transcription -> clean idle state.
- E2E-06e no network during speech flow.

Lane B device gate:
- Real push-to-talk with real mic.
- pt-BR fine-tune loads/transcribes pt-BR fixture/live speech.
- Base Parakeet works for second language smoke.
- Fallback policy triggers on model failure.
- Audio cleanup verified.

Exit gate:
- All V0–V6 E2E Lane A pass.
- Lane B speech gate report.
- No OOM on target iPad.
- A0 tags `v0.6.0-speech`.

### V7 — Model Manager, Download, Offline Readiness

Goal: user can install/verify/remove models and use app fully offline.

Features:
- Model catalog with manifests: role, version, size, language, checksum, license, memory estimate.
- Download progress, pause/resume, cancel, retry.
- Checksum verification + quarantine on failure.
- Installed models list; delete; rollback previous verified version.
- Free-space/storage display and guard.
- Offline readiness summary.
- Model mode: Fast/Balanced/Accurate.
- App works offline after installation.
- Test model package fixture for CI (no real internet download).

Agents: A0, A1, A2, A3, A4.

E2E:
- E2E-07 install model from local fixture -> offline-ready state -> airplane mode text/speech flow.
- E2E-07b corrupt checksum -> quarantine + re-download offer; last good model retained.
- E2E-07c pause/resume/cancel.
- E2E-07d insufficient space -> block download, no data deletion.
- E2E-07e delete model -> UI reflects; phrase bank still works.
- E2E-07f rollback -> previous verified version loads.

Exit gate:
- All V0–V7 E2E pass.
- Real device offline gate with real downloaded models passes.
- A0 tags `v0.7.0-offline`.

### V8 — MVP Release Candidate: Privacy, Security, Accessibility, Export/Import

Goal: MVP with basic features and all E2E tests passing.

Features:
- Local export/import bundle for profile/phrase bank/settings with schema validation.
- Delete all data; delete models separately; retention cleanup.
- Optional app lock via device authentication.
- Local-only diagnostics ring buffer; content-free logs.
- Thermal/memory fallback behavior.
- Full accessibility pass: VoiceOver, Switch Control, keyboard, Dynamic Type, high contrast, reduce motion.
- Error/empty/offline state completion.
- pt-BR + English MVP localization; other landing languages P1.
- App Store privacy/license attribution prep.
- Final performance/thermal baseline documented.

Agents: all (A0 + A1 + A2 + A3 + A4).

E2E:
- E2E-08 full MVP flow: text + speech + phrase + style + TTS + history offline.
- E2E-08b export -> delete all -> import round-trip.
- E2E-08c invalid import rejected safely.
- E2E-08d delete-all clears DB/files/temp audio; no content logs.
- E2E-08e app lock enable/auth/disable.
- E2E-08f accessibility smoke: VoiceOver labels/focus, large text, switch/keyboard identifiers.
- E2E-08g full offline end-to-end after models installed, no network requests.

Lane B/C gates:
- Real-model M1/M2 iPad 30-minute mixed soak: no OOM/crash; thermal policy works.
- Network capture: no content upload.
- Manual VoiceOver/Switch Control audit by accessibility owner.
- pt-BR real model end-to-end gate.
- Security/privacy checklist pass.

Exit gate — MVP:
- All E2E-00 through E2E-08 pass continuously in Lane A.
- Required Lane B device gates pass.
- Lane C accessibility/security gate pass.
- No open P0 requirement defect.
- Known limitations documented.
- A0 tags `v1.0.0-mvp` after release review.

## 5. Version Summary

| Version | Theme | Primary features | E2E added | MVP? |
|---|---|---|---|---|
| V0 | Empty app | Xcode, SwiftUI, CI | E2E-00 | foundation |
| V1 | Shell | Navigation, placeholders, IDs | E2E-01 | foundation |
| V2 | Local data | Phrase bank, history, persistence | E2E-02 | foundation |
| V3 | Speak | TTS, direct phrases, history | E2E-03 | foundation |
| V4 | Text AI | Local LLM expansion, candidates, edit/save | E2E-04 | core |
| V5 | Personal | Styles, urgent, pt-BR text MVP | E2E-05 | core |
| V6 | Speech AI | Mic, VAD, STT router, pt-BR STT, fallback | E2E-06 | core |
| V7 | Offline | Model manager, verify, rollback, offline | E2E-07 | core |
| V8 | Hardening | Export/import, delete, lock, accessibility, full offline | E2E-08 | MVP |

## 6. What Does Not Count as Done

- E2E passing only with fake adapters for an AI feature without required Lane B real-model gate.
- Model works on macOS but not tested on M1/M2 iPad.
- pt-BR UI translated but STT/LLM/TTS not evaluated in pt-BR.
- VoiceOver labels added but P0 flows not completed with VoiceOver on.
- Offline works only before app relaunch or only with models preinstalled secretly.
- No unit tests or gate evidence for new code.
- Skipped tests or disabled E2E checks to pass CI.

## 7. What Remains After This Planning Set

Already written:
- Product definition, glossary, requirements, system architecture, AI model architecture, privacy/security, UX/accessibility, testing strategy, roadmap, ADRs, multi-agent execution plan, version map.

Not yet written (next execution artifacts):
- Actual Xcode project and source files.
- Swift protocols/contracts file and fake adapters.
- Concrete test fixtures and pt-BR/audio/model fixture assets.
- CI workflow file and device test scripts.
- Seed phrase bank data and localization strings.
- Real-model benchmark reports on M1/M2 iPad.
- Model license/attribution file for chosen SHAs.

These are implementation outputs, not planning gaps.
