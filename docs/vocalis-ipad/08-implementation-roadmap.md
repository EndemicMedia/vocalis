# 08 — Implementation Roadmap

## 1. Delivery Philosophy

Build vertical, testable slices that prove the riskiest user value earliest and keep every version usable without a backend:
1. Persistent local phrase bank, history, and direct local TTS (V1–V3).
2. Local text expansion with candidates and guardrails (V4), then personalization and first-class pt-BR text (V5).
3. Local speech input with STT routing and fallbacks (V6).
4. User-facing model manager and offline readiness (V7).
5. MVP hardening, accessibility/security audit, and release candidate (V8).
6. Post-V8 pilot validation, dysarthric decision, P1/P2 enhancements, and public launch.

No backend work. Every phase ends with CI evidence and the applicable physical-iPad gate; V8 ends at the `v1.0.0-mvp` release candidate, not public launch.

## 2. Phases and Version Mapping (indicative; adjust with team size)

### Phase 0 — Decisions, Benchmarks, and Xcode Baseline (2–3 weeks) → V0 (`v0.0.0-empty`)

Epics:
- Confirm target devices and minimum iPadOS.
- Benchmark LLM runtimes: MLX Swift prototype vs CoreML-LLM production candidate on M1/M2 iPad.
- Benchmark STT: pt-BR fine-tuned Parakeet CoreML, base Parakeet TDT 0.6B v3 CoreML, Fluid Speech Mini, Whisper Turbo, Moonshine on target iPad.
- Confirm model licenses and on-demand distribution method.
- Prototype local data protection/storage and backup-exclusion approach.
- Usability/accessibility discovery with AAC users/SLP advisors.
- Create empty Xcode app, unit/UI test targets, and CI baseline.

Deliverables:
- Decision records updated in `09-decisions-open-questions.md`.
- Model benchmark report: memory, latency, thermal, WER on sample corpus.
- Device support matrix and recommended default models.
- Initial privacy/regulatory review.
- V0 app builds, launches, and passes E2E-00 in CI; tag `v0.0.0-empty`.

Exit criteria:
- One LLM runtime chosen for prototype; production candidate identified.
- Primary STT candidates chosen and load on target iPad.
- Model sizes/licenses/storage plan accepted.
- V0 gate ticket complete and tagged.

### Phase 1 — Shell, Local Data, and Direct TTS (4–6 weeks) → V1–V3 (`v0.1.0-shell`, `v0.2.0-data`, `v0.3.0-speak`)

Epics:
- V1: SwiftUI app shell/navigation, design tokens, accessibility identifiers, localization scaffolding for en + pt-BR (es/de/it post-MVP P1), fake injection seam.
- V2: local persistence schema, repositories, migrations, seeded phrase bank (en + pt-BR), phrases UI, minimal history and history-disable mode, file protection/no-network baseline.
- V3: `TTSService` via `AVSpeechSynthesizer`, direct phrase speak, output card, stop/replay, TTS settings (rate/pitch/voice selection), pt-BR voice availability check, save history utterance as phrase, save-as-phrase persistence.

Deliverables:
- Offline shell with phrase bank and direct TTS usable with zero AI models installed.
- Version tags `v0.1.0-shell`, `v0.2.0-data`, `v0.3.0-speak` with V0–V3 E2E green.

Exit criteria:
- V0–V3 E2E tests (including E2E-02/02b, E2E-03/03b/03c) pass in CI with no skipped tests counted.
- Physical-iPad Lane B/C gate for V3 passes (TTS latency, pt-BR voice check, airplane mode, log audit).
- No content in logs; no network calls.

### Phase 2 — Local LLM Text Expansion (4–6 weeks) → V4 (`v0.4.0-text-expand`)

Epics:
- Local LLM service + prompt builder + structured candidate parser behind frozen contracts.
- Meaning-preservation guardrails, candidate ranking/selection, edit/speak/save flow.
- Communicate text input: fragment -> 2–3 candidates -> select/edit -> TTS -> history.
- Golden eval harness and guardrail baseline; deterministic fake LLM for CI.
- First Lane B LLM device gate using preinstalled/development-installed model artifacts (V7 later delivers user download UI).

Deliverables:
- Working offline text expansion loop on target iPad.
- Golden eval set v1 + initial quality report.
- Unit/integration suite plus E2E-04/04b/04c/04d; tag `v0.4.0-text-expand`.

Exit criteria:
- Fragment expansion works within target latency on M1/M2 iPad with preinstalled local model artifact.
- Candidates preserve meaning on golden set; guardrails reject malformed output.
- Offline text flow works; no content sent over network.
- Phrase bank/direct TTS still work without a model.

### Phase 3 — Personalization and Brazilian Portuguese Text MVP (4–6 weeks) → V5 (`v0.5.0-personalized`)

Epics:
- First-run onboarding (en + pt-BR) with local-only privacy explanation, language choice, accessibility setup, profile basics.
- Style presets/editor; context presets; custom vocabulary and pronunciation hints.
- Explicit local feedback (good/bad/edit/accepted), visible/editable/resettable learned preferences independent of history.
- Urgent mode with curated phrases that work with no LLM plus optional short direct expansion.
- Quick Wit/expressive controls and tone/mood labels (text + icon, never color-only).
- pt-BR first-class text scope: UI strings, seeded phrase bank, prompt variants, TTS voice check, evaluation; history search/tag basics.

Deliverables:
- Personalization eval report and pt-BR prompt review.
- E2E-05/05b/05c/05d passing; V5 Lane B real-model pt-BR text smoke.
- Tag `v0.5.0-personalized`.

Exit criteria:
- P0 personalization/history requirements verified; feedback local and visible/resettable.
- Urgent mode works without LLM and meets latency/safety criteria.
- Style changes apply at next generation without restart; reset preserves history.
- No network transmission; no content in logs.

### Phase 4 — Local Speech Input and STT (5–7 weeks) → V6 (`v0.6.0-speech`)

Epics:
- Microphone permission flow, denied guidance, AVAudioEngine capture, audio conversion.
- VAD/segmentation; push-to-talk UI; transcript review/edit; low-confidence edit/retry/fallback state.
- STT router policy: pt-BR fine-tuned Parakeet CoreML primary for pt-BR; base Parakeet TDT 0.6B v3 CoreML for en/es/de/it; Fluid Speech Mini English fast option; Whisper Large v3 Turbo gated accuracy fallback; Moonshine Streaming Tiny English fallback.
- Deterministic fake audio/STT fixtures and E2E-06 family; temp-audio TTL and cleanup.
- Lane B speech gate with development-installed real model artifacts.

Deliverables:
- End-to-end speech fragment -> transcript -> edit -> candidates -> TTS.
- STT evaluation report by language/sample condition, including pt-BR first-class flow.
- Tag `v0.6.0-speech`.

Exit criteria:
- V0–V6 E2E pass continuously; Lane B speech gate passes including pt-BR routing and memory-gated fallback.
- No OOM/crash on 8 GB target device in 30-minute mixed-session check.
- Temp audio cleanup verified; no content in logs or network.

### Phase 5 — Model Manager and Offline Readiness (4–6 weeks) → V7 (`v0.7.0-offline`)

Epics:
- Bundled model catalog/manifests with version, size, language, checksum, source URL, license, memory/device requirements.
- HTTPS download engine: resumable, pause/resume/cancel/retry, free-space guard, staging cleanup.
- Checksum/metadata verification, quarantine, last-known-good retention, rollback, delete; storage accounting.
- Model load/unload hooks for LLM/STT/TTS adapters; model mode (Fast/Balanced/Accurate) and capability/thermal gating.
- Settings/Model Manager UI, offline readiness indicator, manual-update policy.
- Deterministic fake model manager/local fixture and E2E-07 family.

Deliverables:
- User-facing model lifecycle replacing preloaded/development-installed artifacts.
- V7 Lane B real-device offline gate with real downloaded approved models.
- Tag `v0.7.0-offline`.

Exit criteria:
- Airplane-mode core flows pass after install; zero outbound traffic in offline flows.
- Primary STT + fallback behavior verified; corrupt checksum/quarantine/rollback/delete paths verified.
- No OOM/crash on 8 GB target device in 30-minute mixed-session soak.
- V0–V7 E2E green; no open P0 defects.

### Phase 6 — MVP Hardening and Release Candidate (4–6 weeks) → V8 (`v1.0.0-mvp`)

Epics:
- Local export/import bundle with manifest checks, checksum/size validation, preview, explicit confirmation, atomic apply, safe rejection.
- Delete-all, retention cleanup, model-deletion separation; app lock via device authentication and background snapshot privacy.
- Local-only content-free diagnostics and user-initiated diagnostics export.
- Thermal/memory/battery fallback policy and final real-model tuning.
- Full accessibility remediation and audit (VoiceOver, Switch Control, keyboard, Dynamic Type, contrast, reduced motion, large targets).
- Error/empty/offline state completion; pt-BR + English MVP localization verification.
- App Store privacy nutrition-label inputs, complete license/attribution for every shipped model artifact (including LLM, STT, Fluid Speech Mini, VAD if shipped), known limitations.
- Final Lane B soak/pt-BR/offline/network capture; Lane C manual accessibility/security checklist.

Deliverables:
- MVP release candidate with full E2E-00 through E2E-08 suite passing.
- Release review evidence pack and signed development build.
- Tag `v1.0.0-mvp` after release review.

Exit criteria:
- V8 MVP release-candidate gate in `07-testing-validation.md` satisfied.
- No open P0 requirement defect; no regressions vs prior tags.
- No content in logs; network capture shows no upload; offline launch/operation without account.
- Known limitations and attribution complete.

### Phase 7 — Post-V8 Pilot, Dysarthric Decision, and Public Launch (6–10+ weeks, after MVP RC)

Epics:
- AAC user/SLP pilot validation and usability/accessibility feedback.
- Dysarthric evaluation (Parakeet/Whisper SAP fine-tunes, streaming FastConformer candidate), conversion if selected, ship/no-ship decision (FR-029, OQ-006/OQ-016).
- Clinical/pilot validation and public-launch gate evidence (NFR-052).
- Public-launch P1 candidates as decided: es/de/it localization, FR-060 quick-swipe candidate switching, FR-075 bundled tiny fallback; each requires explicit product/legal decision.
- App Store submission preparation, support/recovery documentation, final legal/license review.
- P2 items (pictogram input, dedicated external switch/eye-gaze accessories, care-team sharing, FR-088 passphrase export, personalized TTS/voice preservation with explicit consent and no voice cloning, automatic ranking, optional peer-to-peer sync) remain future roadmap unless explicitly promoted.

Deliverables:
- Dysarthric model evaluation report by condition.
- Pilot report and prioritized fixes.
- Ship/no-ship recommendation for fine-tuned model.
- Public launch readiness review.

Exit criteria:
- Post-V8 public launch gate in `07-testing-validation.md` satisfied.
- Pilot shows usable, safe, accessible daily communication; P1 scope decided with traceability.
- License/compliance cleared for all shipped models/assets; support/rollback plan ready.

## 3. Requirement-to-Phase Mapping

| Requirement group | Phase / version |
|---|---|
| FR-001–002 onboarding/language | Phase 3 (V5) |
| FR-003–004 model download/offline readiness | Phase 5 (V7) |
| FR-005 no-account/server-free core | Verified Phase 6 (V8); inherent from V1 |
| FR-006–007 profile/preferences/accessibility setup | Phase 3 (V5) |
| FR-008 local profile export/import | Phase 6 (V8) |
| FR-010–020 input | Phase 2 (V4 text), Phase 3 (V5 urgent), Phase 4 (V6 speech), Phase 6 (V8 state completion); pictogram P2 post-V8 |
| FR-021–030 STT | Phase 4 (V6, dev-installed artifacts), Phase 5 (V7 install); FR-029 post-V8 P1 |
| FR-031–045 expansion/candidates | Phase 2 (V4), Phase 3 (V5 styles/urgent/feedback), Phase 6 (V8 thermal fallback tuning); FR-041/042 P2 |
| FR-046–055 personalization | Phase 3 (V5); FR-052/055 P2 |
| FR-056–063 output/TTS | Phase 1 (V3), Phase 3 (V5 urgent); FR-060 post-V8 P1 |
| FR-064–069 history/phrases | Phase 1 (V2–V3), Phase 3 (V5 search/tag), Phase 6 (V8 delete/export) |
| FR-070–079 models/offline | Phase 5 (V7), Phase 6 (V8 tuning); FR-075 post-V8 P1 |
| FR-080–090 privacy/export/delete | Phase 5 (V7 model deletion/license), Phase 6 (V8 export/delete/lock/attribution); FR-085/088 P2 |
| FR-091–100 accessibility/safety | Phase 1 (V1–V3 baseline), Phase 3 (V5), Phase 4 (V6), Phase 5 (V7), Phase 6 (V8 full audit) |
| NFR-001–008 performance/storage | Phase 0, Phase 2 (V4), Phase 4 (V6), Phase 6 (V8 soak) |
| NFR-010–015 reliability | Phase 2–6 (V4–V8) |
| NFR-020–027 security/privacy | Phase 0, Phase 1–2 (V2–V4 no-network), Phase 6 (V8 audit) |
| NFR-030–036 accessibility | Phase 1 (V1), Phase 6 (V8 full) |
| NFR-040–048 compatibility/localization/licenses | Phase 0, Phase 1 (V1), Phase 3 (V5 pt-BR), Phase 4 (V6), Phase 6 (V8 attribution) |
| NFR-050–055 clinical/ethical | Phase 0, Phase 6 (V8 transparency), Phase 7 (post-V8 pilot) |

## 4. Workstreams and Roles

- Product lead: scope, priorities, pilot, requirements.
- A0 Integrator/Tech Lead: Xcode project/CI, contract freeze, integration, gates/tags.
- A1 UI/Accessibility: SwiftUI screens, design system, accessibility, localization.
- A2 AI Runtime: LLM, STT, TTS, prompts, routing, fallback policy.
- A3 Data/ModelManager/Privacy: persistence, export/import, model manager, security/privacy.
- A4 QA/E2E: fakes, fixtures, tests, device/network/log gate evidence.
- ML/AI engineer: model selection, conversion, prompt/eval, fine-tune pipeline.
- Accessibility specialist: audit, assistive tech testing, design review.
- Clinical advisor/SLP: eval criteria, dysarthric validation, safety.
- Security/privacy reviewer: threat model, data protection, audit.
- QA/device: device matrix, performance/thermal, regression.

Execution ownership, concurrency cap, and contracts are defined in `10-agent-execution-plan.md`; for a small team, combine roles but retain external review before pilot/public launch.

## 5. Backlog Epics (high level)

| Epic | Scope | Dependencies |
|---|---|---|
| E-01 App shell | SwiftUI navigation, state, settings, localization scaffolding | none |
| E-02 Local data | SwiftData/SQLite, repositories, migrations, file protection, phrase bank, history | E-01 |
| E-03 Model manager | catalog, download, verify, quarantine, rollback, delete, readiness | E-01, E-02 |
| E-04 LLM runtime | MLX/CoreML adapter, streaming, cancellation | E-01, E-02 (dev-installed artifact in V4; E-03 load hooks in V7) |
| E-05 Prompt + candidates | prompt builder, parser, guardrails, ranker, eval | E-04 |
| E-06 STT capture | mic permission, capture, VAD, segmentation, temp cleanup | E-01 |
| E-07 STT router | pt-BR Parakeet, base Parakeet, Fluid, Whisper, Moonshine adapters | E-06 (dev-installed artifacts in V6; E-03 load hooks in V7) |
| E-08 TTS output | AVSpeechSynthesizer, controls, settings, voice catalog | E-01 |
| E-09 Phrase bank/history | CRUD, search, favorites, save, history-disable | E-02, E-08 |
| E-10 Personalization | styles, vocab, context, feedback, learned preferences, urgent mode | E-02, E-05 |
| E-11 Privacy/export | delete-all, export/import, app lock, diagnostics | E-02, E-03 |
| E-12 Accessibility | VoiceOver, Switch Control, keyboard, Dynamic Type, contrast | E-01, E-08 |
| E-13 Diagnostics | local-only timings/events, content-free logs | E-01–E-11 |
| E-14 Dysarthric eval | fine-tune evaluation, conversion if selected, pilot | E-07; post-V8 |

## 6. Milestones

| Milestone | Definition |
|---|---|
| M0 Architecture confirmed + V0 | Decisions recorded; device/model matrix confirmed; empty app/CI tagged `v0.0.0-empty` |
| M1 Shell/data/direct speak | V1–V3 complete; phrase bank and local TTS work offline with zero AI models |
| M2 Text expansion | V4 complete; fragment -> candidates -> TTS + guardrails + first Lane B model gate |
| M3 Personalized text + pt-BR | V5 complete; styles, urgent mode, feedback, first-class pt-BR text flow |
| M4 Speech input | V6 complete; local mic -> transcript -> expansion with STT routing/fallbacks |
| M5 Model manager/offline ready | V7 complete; download/verify/rollback/delete and full offline readiness |
| M6 MVP release candidate | V8 complete; all E2E-00–08, Lane B/C gates, tag `v1.0.0-mvp` |
| M7 Public launch (post-V8) | Pilot validation, dysarthric decision, chosen P1 scope, store/legal readiness reached after V8 |

## 7. Risks and Mitigations

| Risk | Phase / version | Mitigation |
|---|---|---|
| LLM too slow/heavy on 8 GB iPad | Phase 0, Phase 2 (V0/V4), Phase 6 (V8) | Model tiers; CoreML-LLM ANE; shorter context; model modes; fallback policy |
| STT inaccurate on atypical speech | Phase 0, Phase 4 (V6), Phase 7 (post-V8) | Fine-tune evaluation; correction workflow; phrase bank; pilot decision |
| Whisper fallback memory regressions | Phase 4 (V6), Phase 6 (V8) | Device gating; benchmark; lazy load; unload after use |
| Thermal throttling during long AAC sessions | Phase 0, Phase 4–6 (V6–V8) | ANE STT; idle unload; fast mode; 30-min soak |
| VoiceOver/switch issues late | Phase 1 (V1), Phase 6 (V8) | Continuous accessibility testing; V8 full audit |
| Local data exposure on lost device | Phase 0–1 (V0–V2), Phase 6 (V8) | File protection, Keychain, app lock, backup review, security audit |
| Model license blocks distribution | Phase 0, Phase 5–7 (V7/V8/post-V8) | License review before conversion; attribution before tag; alternate checkpoints |
| App Store size/download review | Phase 5 (V7), Phase 7 (post-V8) | On-demand model download; no huge initial binary; optional tiny bundle decided post-MVP |
| Scope creep into care platform / P2 | all | Hold MVP non-goals; P1/P2 explicitly post-V8; archive ideas to later roadmap |

## 8. Definition of Done

- Requirement IDs implemented and covered by tests.
- Accessibility verified for changed flows.
- No new network/upload behavior without explicit review.
- Device performance measured if model/audio path changed.
- Error/empty/offline states implemented.
- Privacy/data-retention impact stated.
- Documentation and licenses updated.
- Demo on physical target iPad.
- Applicable E2E IDs pass with no skipped/disabled tests counted; version gate ticket approved before tag.
