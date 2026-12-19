# 01 — Product Definition

## 1. Vision

Vocalis gives people with verbal disabilities a fast, private, expressive communication app that runs entirely on their iPad. It turns fragments of speech and shorthand text into natural sentences that sound like the user, not like a scripted device. Pictogram/symbol input is a post-MVP P2 extension.

Core promise: **Not just clarity. Character.**

## 2. Problem

Existing AAC tools often force users into rigid symbol grids, fixed phrases, or slow letter-by-letter input. Speech-generating devices can make a person understood but can strip away personality, humor, urgency, and social nuance. Atypical speech recognition remains unreliable, especially for people with dysarthria, apraxia, ALS, cerebral palsy, or stroke.

Cloud AI can improve sentences, but introduces latency, privacy risk, connectivity dependence, and loss of control for life-critical communication. Vocalis should solve this locally.

## 3. Target Users

### Primary: AAC user

- Uses iPad as daily communication device
- May have limited motor control, fatigue, variable speech, or cognitive load
- Communicates in home, school, work, clinic, community, and social settings
- Needs speed, reliability, control, and dignity

### Secondary: caregiver / family member

- Helps with setup, vocabulary, model download, and troubleshooting
- May co-manage phrase banks or export plans
- Must not silently access or alter user communication without consent

### Secondary: SLP / clinician / educator

- Supports communication goals, phrase sets, and practice scenarios
- May use local export/import to share profiles or progress summaries
- Needs clear boundaries: no remote clinical surveillance by default

### Later: care organizations

- Schools, clinics, hospitals, rehab centers
- Need device management, audit, privacy, and accessibility deployment guidance
- Out of MVP scope unless explicitly added

## 4. Jobs to Be Done

1. "When I need something quickly, help me say it before the moment passes."
2. "When my speech is hard to understand, help people understand what I meant without making me feel broken."
3. "When I want to be funny, firm, warm, or formal, help me sound like myself."
4. "When I am offline or in a loud place, keep working."
5. "When I am tired, reduce taps, reading, and decisions."
6. "When I use this in private conversations, keep all data on my device."

## 5. Core Use Cases

| Scenario | Fragment input | Example output |
|---|---|---|
| Restaurant | "want water" | "Could I have a glass of water, please?" |
| Social | "dog video wild" | "Did you see that dog video? Totally wild!" |
| Meeting | "don't agree point" | "I don't agree with that point. Here's another perspective." |
| Urgent | "pain now" | "I need help right now." |
| Routine | "tired go home" | "I'm tired. I'd like to go home." |
| School | "need more time" | "Could I have a little more time, please?" |
| Quick phrase | Favorite "thank you so much" | Spoken immediately from phrase bank |
| Atypical speech | Dysarthric speech fragment | Clean local transcript, then expanded candidates |
| Offline | No Wi-Fi | STT + LLM + phrase bank + TTS still work after model install |

## 6. Product Principles

1. **Local first, always** — all inference and storage on device. No backend required.
2. **Meaning preservation** — never invent facts, commitments, medical claims, or intent. Show original fragment for comparison when useful.
3. **User control** — candidates, edits, phrase bank, style settings, deletion, and model choice remain visible.
4. **Dignity and adult voice** — do not infantilize or over-apologize. Match user's chosen tone.
5. **Speed over perfection** — fast useful output, then optional refinement. Urgent mode favors shortest safe result.
6. **Accessibility as core architecture** — VoiceOver, Switch Control, full keyboard access, large targets, large text, high contrast, and reduced motion; dedicated eye-gaze/switch accessory integrations are P2.
7. **Graceful degradation** — if model fails, phrase bank and manual text remain available.
8. **Privacy by default** — no telemetry, no cloud account, no audio upload, no silent sync.
9. **Clinical humility** — assist communication, not diagnose, treat, or replace clinical judgment.
10. **Transparent AI** — distinguish generated suggestion from user-authored text; allow user correction.

## 7. Product Scope

### MVP (P0) — Version gate V8

- Native iPad app in SwiftUI, iPad-only, iPadOS 18+ target on iPad M1/M2 (8 GB+ for primary models)
- Tiered local STT: pt-BR fine-tuned Parakeet CoreML primary for Brazilian Portuguese; Parakeet TDT 0.6B v3 CoreML for other European languages covered by the router (en/es/de/it; es/de/it UI localization is post-MVP P1); Fluid Speech Mini CoreML English-only fast option; Whisper Large v3 Turbo CoreML accuracy fallback gated by device memory; Moonshine Streaming Tiny CoreML English-only tiny fallback
- Local LLM fragment expansion with bounded prompt, structured candidates, and meaning-preservation guardrails
- Candidate display and selection (2–3 candidates), select/edit/retry/save, original fragment visible, user-authored marking
- Local TTS playback via system `AVSpeechSynthesizer`, stop/replay, rate/pitch/voice selection, large-text face-to-face presentation
- Text fragment input and local push-to-talk speech input with VAD/segmentation, transcript edit, low-confidence state, and microphone permission-denied guidance
- Phrase bank and favorites, search/tags, undo delete; history view/delete/clear/save-as-phrase/history-disable mode
- Style presets and editor, context presets, custom vocabulary and pronunciation hints, explicit local feedback, visible/editable/resettable learned preferences
- Urgent mode with curated phrases independent of the LLM, plus shortened direct LLM expansion when available
- Brazilian Portuguese first-class: onboarding, UI strings, seeded phrase bank, TTS voice check, STT routing, and pt-BR prompt variants/evaluation; MVP localized for pt-BR + English
- Local persistence with iOS file protection and Keychain/Secure Enclave-backed keys where supported, with documented limitations
- Local model manager: manifests/catalog, HTTPS download, pause/resume/cancel/retry, checksum verification, quarantine, rollback, storage/free-space checks, offline readiness, model mode (Fast/Balanced/Accurate), manual updates
- Local export/import bundle for profile/phrase bank/settings with manifest validation, preview/confirmation, and safe rejection; delete-all data; optional app lock; content-free local diagnostics and local activity view; accurate privacy summary and license attribution
- Full accessibility: VoiceOver, Switch Control, full keyboard access, Dynamic Type, high contrast, reduce motion, large targets, and never color alone
- Thermal/memory/battery fallback policy and a 30-minute physical-iPad soak baseline
- No backend, no accounts, no cloud inference, no default telemetry, no voice cloning

### Beta (P1) — Post-MVP public-launch enhancements

- es/de/it localization and other landing-language UI support; base Parakeet STT already covers these languages in the router
- Quick-swipe candidate switching as an optional alternative to explicit buttons (FR-060)
- Optional bundled tiny fallback model if App Store review allows (FR-075)
- Dysarthric fine-tune pilot/evaluation and launch decision: ship a fine-tuned checkpoint or clearly position the generic model (FR-029)
- Clinical/pilot validation and public-launch gate evidence after the V8 MVP release candidate

### Later (P2)

- Pictogram/symbol board input and camera/photo symbol capture (FR-017, FR-019)
- Dedicated external switch or eye-gaze accessory integrations beyond OS-level Switch Control/keyboard (FR-018)
- Broader multilingual expansion via Qwen3-ASR CoreML
- Caregiver/clinician shared profile and care-team workflow via encrypted local transfer (FR-085; post-MVP)
- Encrypted local export requiring passphrase or device key (FR-088)
- Personalized TTS / voice preservation with explicit consent, local storage, and security review (FR-055; no voice cloning)
- Conversation continuity with recent turns, automatic local preference ranking, custom partner profile, custom pronunciation lexicon (FR-042, FR-041, FR-052, FR-062)
- On-device adaptive fine-tuning / correction learning
- Apple Watch, other external accessories, optional encrypted peer-to-peer device sync and local model transfer (FR-079)

### Non-Goals for MVP

- No cloud backend, user accounts, or remote analytics
- No voice cloning or synthetic identity replication
- No clinical diagnosis, severity scoring, or medical advice
- No EMR/teletherapy integration
- No social network or messaging platform
- No automatic upload of conversations
- No hidden model training on user data

## 8. Product Metrics

### User outcomes

- Time from fragment to selectable candidate
- Time from fragment to spoken output
- Candidate acceptance rate
- Edit rate per selected candidate
- Phrase-bank usage rate
- Repeat-use per active day
- User-reported ease and dignity (pilot survey)

### Model quality

- WER/CER by speech condition and language
- Meaning-preservation rate in human evaluation
- Hallucination / unsupported addition rate
- Candidate diversity
- Safety failure rate

### Technical

- Offline success rate
- Crash-free sessions
- Peak memory under release budget
- Thermal throttling incidents
- Battery drain per 30-minute session

## 9. Assumptions

- Target users have iPad M1/M2 or newer with at least 8 GB RAM for primary models.
- App Store distribution is acceptable, with model downloads outside initial binary or via on-demand resources.
- Users can download models once on Wi-Fi; offline use follows.
- MVP release is localized for English and Brazilian Portuguese (pt-BR); pt-BR is a first-class locale across onboarding, STT routing, phrase bank, prompts, and TTS. es/de/it are post-MVP P1.
- Clinical validation is a pilot process after the V8 MVP release candidate and before public launch; it is not a claim that the app replaces SLP care.

## 10. Key Product Risks

| Risk | Impact | Response |
|---|---|---|
| Atypical speech WER remains high | Core promise fails | Dysarthric fine-tunes; phrase bank; correction loop; transparent fallback |
| Small LLM changes meaning | Safety/trust failure | Conservative prompts, candidate alternatives, original-fragment display, rule checks |
| Model too heavy for 8 GB iPad | OOM/crash | Router, smaller models, memory budgets, device gating |
| Accessibility gaps | Exclusion | Test with assistive tech users each phase |
| Privacy concern from local device loss | Trust/regulatory | Encryption, passcode/biometric options, clear data controls |
| Clinical/legal overclaim | Adoption block | Use supportive communication language; no diagnosis claims |
