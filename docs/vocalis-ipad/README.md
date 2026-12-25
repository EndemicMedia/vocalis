# Vocalis iPad Architecture and Delivery Plan

Status: the app is being built; the plan of record is [16-production-plan.md](16-production-plan.md)  
Date: 2026-12-19, updated 2026-12-25  
Target: iPad M1/M2, native SwiftUI app, no backend server, all inference local

## 1. Document Map

| Doc | Purpose |
|---|---|
| [00-glossary.md](00-glossary.md) | Definitions for product, AI, Apple, AAC, privacy, and clinical terms |
| [01-product-definition.md](01-product-definition.md) | Product vision, users, scope, use cases, metrics, non-goals |
| [02-requirements.md](02-requirements.md) | Complete functional and non-functional requirements with IDs |
| [03-system-architecture.md](03-system-architecture.md) | App containers, components, flows, state machine, failure handling |
| [04-on-device-ai.md](04-on-device-ai.md) | LLM, STT, TTS, VAD, model router, prompts, budgets, conversion |
| [05-data-privacy-security.md](05-data-privacy-security.md) | Data model, local storage, encryption, privacy, export/delete |
| [06-ux-accessibility.md](06-ux-accessibility.md) | Screens, flows, accessibility, error states, interaction rules |
| [07-testing-validation.md](07-testing-validation.md) | Test strategy, device matrix, AI evaluation, release gates |
| [08-implementation-roadmap.md](08-implementation-roadmap.md) | Phases, epics, deliverables, exit criteria, risks, team |
| [09-decisions-open-questions.md](09-decisions-open-questions.md) | ADRs, locked decisions, open questions, decision owners |
| [10-agent-execution-plan.md](10-agent-execution-plan.md) | Agent roster, max parallelism, ownership, implementation order, merge rules |
| [11-version-map.md](11-version-map.md) | V0 empty Xcode app to V8 MVP, feature map, E2E tests, gates |
| [12-swarm-operating-protocol.md](12-swarm-operating-protocol.md) | Autonomous dispatch loop, review, retries, handoff format, prompts |
| [13-repo-and-toolchain.md](13-repo-and-toolchain.md) | XcodeGen plus SwiftPM decision, `ios/` layout, headless test pyramid, quality oracles |
| [14-human-gates.md](14-human-gates.md) | Items that need a person or device, and swarm fallbacks |
| [16-production-plan.md](16-production-plan.md) | Plan from the current build to production, with the owner's answers |
| [17-roadmap-to-original-vision.md](17-roadmap-to-original-vision.md) | The listening loop, its safety rules, conversation mood, owner decisions |
| [18-conversation-assistant.md](18-conversation-assistant.md) | The conversation assistant as the first-release product: features, safety, steps |
| [19-ui-redesign-notes.md](19-ui-redesign-notes.md) | UI review findings and the four-place navigation |
| [20-ui-specification.md](20-ui-specification.md) | UI specification: one canvas, every screen and state, motion, accessibility, components, steps, test migration; mockups in `mockups/v3/` (Talk, start with `storyboard.html`) and `mockups/v2/` (the rest) |
| [21-user-stories-and-flows.md](21-user-stories-and-flows.md) | Usability pass on the v2 screens: hypothetical personas, user stories, flows with diagrams, what confuses, what is missing, what to cut |
| [tickets/README.md](tickets/README.md) | Ticket board: 162 tickets V0–V9, owners, dependencies, E2E mapping |
| [tickets/POST-MVP-backlog.md](tickets/POST-MVP-backlog.md) | Post-V8 P1/P2 requirements and pilot gates not yet ticketed |

## 2. Product Snapshot

Vocalis is an AI-powered AAC application for people with speech disabilities, including ALS, cerebral palsy, stroke, apraxia, and related conditions. It converts fragments of speech and shorthand text into fluent, expressive utterances while preserving the user's intent, tone, vocabulary, and dignity. Pictogram/symbol input is post-MVP P2.

The target application is a native iPad app. It runs on Apple Silicon iPads, with no backend server. Speech recognition, sentence expansion, personalization, storage, and speech synthesis all run on the device.

## 3. Architecture in One View

```
iPad app (SwiftUI, local only)
  |
  +-- UI / Accessibility shell
  |     +-- VoiceOver, Switch Control, keyboard, large targets (dedicated eye-gaze P2)
  |     +-- Session screen, candidates, history, settings
  |
  +-- Session Coordinator
  |     +-- state machine, cancellation, fallback policy
  |
  +-- Input Pipeline
  |     +-- Microphone -> VAD -> STT router
  |     +-- Text fragment input
  |     +-- Quick phrase input
  |     +-- Pictogram/keyword input (post-MVP P2)
  |
  +-- STT Router (all local)
  |     +-- pt-BR fine-tuned Parakeet CoreML: primary for Brazilian Portuguese
  |     +-- Parakeet TDT 0.6B v3 CoreML: primary for other European languages (en/es/de/it; es/de/it UI localization post-MVP P1)
  |     +-- Fluid Speech Mini CoreML: English-only fast option
  |     +-- Whisper Large v3 Turbo CoreML: accuracy fallback gated by device memory
  |     +-- Moonshine Streaming Tiny CoreML: tiny English-only fallback
  |     +-- Qwen3-ASR CoreML: later broader multilingual expansion
  |
  +-- Fragment Expansion Engine
  |     +-- Prompt builder + context assembler
  |     +-- Local LLM runtime: MLX Swift prototype, CoreML-LLM production
  |     +-- Safety/guardrails + candidate ranker
  |     +-- Personalization profile + phrase-bank retrieval
  |
  +-- Output Pipeline
  |     +-- Candidate text, large-text output card
  |     +-- AVSpeechSynthesizer / local TTS
  |     +-- Urgent mode
  |
  +-- Local Data
  |     +-- SwiftData/SQLite: profiles, phrase banks, history
  |     +-- OS file protection + Keychain/Secure Enclave-backed keys where supported
  |     +-- Integrity-verified local model files in Application Support
  |
  +-- Model Manager
        +-- download, checksum, resume, versioning, rollback, offline readiness
```

## 4. Locked Decisions

| ID | Decision | Rationale |
|---|---|---|
| D-001 | Native iPad app in SwiftUI | Best performance, accessibility, memory, Neural Engine, and offline behavior |
| D-002 | No backend server | Privacy, simplicity, low operating cost, offline reliability |
| D-003 | Prototype LLM runtime with MLX Swift | Fast model experimentation and 4-bit Hugging Face model support |
| D-004 | Evaluate CoreML-LLM for production | ANE efficiency and sustained battery/thermal advantages |
| D-005 | Primary STT for other European languages covered by router (en/es/de/it; es/de/it UI localization post-MVP P1): Parakeet TDT 0.6B v3 CoreML | Fast, ANE-friendly, covers those languages locally |
| D-013 | Primary STT for Brazilian Portuguese: pt-BR fine-tuned Parakeet CoreML | Base Parakeet v3 is trained on European Portuguese; pt-BR fine-tune needed for Brazilian speech |
| D-006 | English-only alternative: Fluid Speech Mini CoreML | Small, fast, good English accuracy and background-voice handling |
| D-007 | Accuracy fallback: Whisper Large v3 Turbo CoreML | Broad language and robustness fallback; heavier, must be tested on target iPad |
| D-008 | Tiny fallback: Moonshine Streaming Tiny CoreML | Very small offline/push-to-talk fallback; lower accuracy; English only |
| D-009 | Dysarthric fine-tuning is required before claiming clinical AAC differentiation | Generic ASR has high error rates on atypical speech |
| D-010 | No voice cloning in MVP | Privacy, safety, storage, and consent complexity |
| D-011 | No telemetry by default | Local-only privacy model |
| D-012 | Model files downloaded once and verified; app usable offline after download | Large files, App Store size limits, offline guarantee |

## 5. Primary Risks

1. Atypical speech recognition accuracy remains too low for reliable daily communication.
2. Small local LLMs may hallucinate, change meaning, or produce unnatural phrasing.
3. Model memory and thermal load on 8 GB iPads may degrade sustained AAC use.
4. Accessibility quality can fail if voice, switch, keyboard, and cognitive needs are treated as afterthoughts.
5. Model licenses and clinical claims can block App Store or institutional adoption.
6. Local-only data still needs protection if the iPad is lost, shared, or backed up.

## 6. How to Use This Plan

1. Resolve open questions in `09-decisions-open-questions.md`.
2. Confirm MVP scope in `01-product-definition.md` and `02-requirements.md`.
3. Implement vertical slices described in `08-implementation-roadmap.md`.
4. Gate each phase with `07-testing-validation.md`.
5. Keep all changes traceable to requirement IDs.
