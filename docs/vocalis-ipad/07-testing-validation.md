# 07 — Testing, Validation, and Release Gates

## 1. Test Strategy

Layers:
1. Unit tests for deterministic logic.
2. Integration tests for repositories, prompt builder, parsers, model manager, bundle import/export.
3. Model evaluation harness for STT/LLM/TTS quality.
4. UI tests for core flows and error states.
5. Accessibility tests (automated + manual assistive tech).
6. Performance/thermal/battery tests on physical iPads.
7. Security/privacy tests.
8. Clinical/pilot usability evaluation.

Autonomous execution: levels L0 to L5 and Lane B1 are defined in `13-repo-and-toolchain.md` and run by agents via `scripts/ci/verify.sh`. Only Lane B2 and Lane C need a person (`14-human-gates.md`).

CI:
- Unit tests and static checks on every change.
- UI tests on simulator for layout/flow where valid.
- Physical-device lane required for model load, memory, performance, microphone, TTS, thermal, and accessibility checks.
- No latency, thermal, or battery claim accepted from the simulator or the Mac host; correctness and quality of real models may be validated on the Mac host (Lane B1) but iPad performance claims need Lane B2.

## 2. Device Matrix

Minimum test devices:

| Device | RAM | Role |
|---|---|---|
| iPad Air M1 (or equivalent M1 iPad) | 8 GB | Primary minimum target |
| iPad Pro M2 | 8/16 GB | Primary performance target |
| Optional older supported iPad | 4 GB | Degradation/unsupported path only; not primary model guarantee |
| Simulator | host | UI/unit only; no performance/heat claims |

OS matrix:
- Minimum supported iPadOS (target 18+; verify runtime requirements).
- Latest stable iPadOS.
- Latest beta iPadOS before major release.

Orientations/layout:
- Portrait, landscape, Split View/Stage Manager if supported.

## 3. STT Evaluation

### Metrics
- WER/CER by language.
- Per condition: ALS, cerebral palsy, stroke, Parkinson's, apraxia, stutter.
- Noise conditions: quiet, traffic/noise, other voices.
- Push-to-talk vs streaming.
- Release-to-transcript latency and RTF.
- Peak memory and sustained thermal behavior.
- Empty/hallucinated transcript rate, repeated-token loops.
- Segmentation/stitch accuracy on >30 s audio.

### Datasets / sources
- Public benchmark sets for baseline (LibriSpeech, FLEURS, Common Voice as applicable).
- Brazilian Portuguese sets: FLEURS `pt_br`, Common Voice `pt`, MLS Portuguese, TAGARELA-derived test data where license permits.
- Speech Accessibility Project / dysarthric corpora where license permits.
- Internal consented pilot recordings only with explicit consent and local-first handling.
- Domain phrase utterances (water, help, pain, names, yes/no, quick requests) in MVP locales (en, pt-BR); extend to es/de/it when post-MVP localization lands.

### Portuguese-specific acceptance
- Evaluate pt-BR fine-tuned Parakeet vs base Parakeet v3 vs Whisper Large v3 Turbo on Brazilian Portuguese.
- Include short 2–10 s utterances because base Parakeet auto-detection can drift to English.
- Verify punctuation/capitalization post-processing for pt-BR fine-tune if model emits raw text.
- Verify fallback when pt-BR model missing: Whisper or base Parakeet with explicit language setting; do not silently accept wrong-language drift.

### Acceptance targets (initial, tune with pilot)
- Standard English/European speech: competitive with selected model's published baseline; no >2x regression from conversion/quantization.
- Low-latency target: short push-to-talk transcript ready <1 s on M1/M2 target (verify per model).
- No OOM on 8 GB iPad with primary model.
- Atypical speech: dysarthric fine-tune must beat generic baseline on target cohort before claiming differentiated accuracy.
- Deterministic tests verify temp audio deletion and no upload.

## 4. LLM / Expansion Evaluation

### Golden set
Build local, versioned eval set of:
- Fragment -> expected intent.
- Ambiguous fragments requiring clarification.
- Urgent fragments.
- Negation-sensitive, number/name/date-sensitive fragments.
- Style transformations (casual/formal/warm/concise/witty).
- Multilingual fragments.
- Adversarial prompts embedded in phrase bank/imported text (prompt injection).
- Safety-sensitive fragments (medical, emergency, self-harm, legal/financial commitments).

### Metrics
- Meaning preservation: human rating + checklist (no added facts, no lost negation, key entities retained).
- Hallucination/unsupported-addition rate.
- Candidate validity/schema parse rate.
- User preference/acceptance rate.
- Style adherence.
- Latency: time to first candidate, full candidate set.
- Memory/thermal: 30-minute session.
- Safety violation count.

### Acceptance gates
- Schema-valid candidates: >= 99% under normal input.
- Unsupported-addition rate: target <1% on critical meaning fields in release eval; zero on critical safety set.
- Candidate acceptance in pilot: baseline measured; improvement over generic prompt required.
- Urgent mode: 100% short/direct valid candidates; curated fallback always available.
- No OOM or crash in 30-min soak test.

## 5. TTS Evaluation

- Start latency <300 ms target.
- Offline voice availability per supported language.
- Correct stop/replay/interrupt behavior.
- Long-text handling and punctuation/pacing.
- Volume/rate/pitch settings persist.
- VoiceOver/audio session interaction (do not interrupt important audio unexpectedly; respect silent mode policy).
- Accessibility: text always available.

## 6. UI and Accessibility Testing

Automated:
- SwiftUI accessibility identifiers/labels checks where possible.
- Snapshot/layout tests at large Dynamic Type sizes and orientations.
- Contrast checks for semantic colors.

Manual on device:
- VoiceOver complete P0 flows.
- Switch Control + keyboard-only flows.
- Dynamic Type largest sizes.
- Reduce Motion and high contrast.
- Screen reader announcements for candidates ready, errors, TTS state.
- Pilot sessions with AAC users and assistive technology users.

Accessibility release gate: no P0 flow blocked; critical labels/focus correct; no color-only status.

## 7. Security and Privacy Testing

- Network isolation test: airplane mode core flows; packet capture during speech/expansion verifies no outbound content.
- Model download integrity: bad checksum, truncated file, MITM simulation (test env only), resume/cancel.
- Import/export validation: malformed, oversized, wrong schema, prompt-injection content.
- File protection: inspect container classes, backup inclusion.
- Logs/crash output: scan for audio/transcript/profile leakage.
- Delete-all: verify DB rows, files, temp audio, diagnostics removed.
- App lock: background snapshot and auth bypass checks.
- Third-party SDK/dependency audit: no tracking SDK in P0.

## 8. Performance, Thermal, and Battery Testing

Test on physical M1/M2 iPad:
- Cold/warm app launch.
- Cold/warm model load.
- 30-minute mixed session: STT + LLM + TTS + history.
- 30-minute continuous speech input scenario.
- 30-minute text-only rapid turn scenario.
- Low Power Mode.
- Background/foreground, incoming call/audio interruption, lock/unlock.

Capture:
- Time to first token/candidate.
- Full response time.
- Memory peak and jetsam events.
- Thermal state transitions.
- Battery %/hour.
- Model unload/reload behavior.

Release gate: no crash/OOM; documented performance envelope per device/model; no severe throttling unmitigated.

## 9. Failure Injection

Simulate:
- Model missing/corrupt.
- Disk full.
- Mic permission denied.
- STT returns empty/confidence low.
- LLM returns invalid JSON/partial output/timeout.
- TTS voice unavailable.
- Thermal warning/memory warning.
- Import invalid bundle.
- Cancel at each async stage.

Every failure must lead to visible recovery path, no blank screen, no corruption.

## 10. Local-Only Verification

- Build configuration check: no backend URL except model download/update allowlist.
- Network entitlement review.
- Static scan for analytics/telemetry SDKs.
- Runtime proxy capture across all P0 flows.
- Offline test after model install: disable Wi-Fi/cellular, complete all P0 flows.

## 11. Pilot and Clinical Usability Validation

Pilot goals:
- Recruit AAC users across conditions, caregivers, SLPs.
- Consent and privacy review.
- Measure usability, dignity, speed, acceptance, fatigue, errors.
- Collect correction data locally with explicit consent only.
- Compare generic vs dysarthric fine-tune if available.
- Evaluate the user-initiated local export/import bundle during pilot; dedicated caregiver/clinician care-team workflows remain post-MVP P2 (FR-085).

Pilot exit criteria:
- Core flows usable with assistive tech.
- No critical safety/privacy incidents.
- Real-world latency/thermal acceptable.
- Documented next model/UX fixes.

## 12. Release Gates

### Alpha checkpoint (V4–V5 text MVP)
- Models load on target iPads.
- Text fragment -> candidates -> TTS works offline in en and pt-BR.
- Urgent curated phrases work without an LLM.
- No content upload.
- Basic VoiceOver flow.

### Beta checkpoint (V6–V7 speech and offline readiness)
- Speech input + VAD + STT fallback works, including pt-BR routing and device-gated Whisper fallback.
- Model manager download/verify/delete/rollback and offline readiness work.
- Privacy/security tests pass.
- Accessibility manual audit passes P0.
- Performance/thermal envelope documented.

### V8 MVP release-candidate gate (tag `v1.0.0-mvp`)
- All E2E-00 through E2E-08 suites pass continuously in Lane A CI; skipped or disabled E2E tests do not count.
- Lane B real-model gates pass on M1/M2 iPad: 30-minute mixed soak without OOM/crash, pt-BR end-to-end with pt-BR fine-tuned Parakeet + real model, full offline run with zero network requests, and network capture showing no content upload.
- Lane C gates pass: manual VoiceOver/Switch Control audit of P0 flows, security/privacy checklist, file protection/backup review, delete-all/retention inspection, app lock bypass/background snapshot review, content-free log audit.
- No open P0 requirement defect; no regressions vs prior version tags.
- Known limitations documented; pt-BR + English MVP localization verified; model license/attribution prep and App Store privacy inputs match actual behavior.
- A0 tags `v1.0.0-mvp` only after release review.

### Public launch gate (post-V8, after MVP RC)
- AAC user/SLP pilot validation complete (NFR-052); consent and local-first pilot handling verified.
- Dysarthric model decision complete: ship an evaluated fine-tune or clearly position the generic model and limitations (FR-029, ADR-005).
- All applicable P0/P1 launch requirements verified with traceability; chosen P1 items (es/de/it localization, FR-060, FR-075) either delivered or explicitly deferred by decision.
- Legal/license review complete for all shipped models and assets (NFR-048).
- App Store privacy disclosure accurate and support/onboarding/recovery docs ready.
