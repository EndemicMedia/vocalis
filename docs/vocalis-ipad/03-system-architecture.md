# 03 — System Architecture

## 1. Architecture Drivers

- Native iPad app with no backend server.
- Local-only inference for speech recognition, language expansion, and speech synthesis.
- Reliable offline use after model installation.
- Sustained AAC use: low latency, predictable memory, thermal discipline.
- Strong accessibility and privacy controls.
- Ability to swap model runtimes and models without rewriting product UI.

## 2. Context View

```
+-----------------------------+
| AAC user / caregiver / SLP  |
+--------------+--------------+
               |
               v
+-----------------------------+
| Vocalis iPad app            |
|                             |
|  UI + accessibility shell   |
|  Session coordinator        |
|  Input pipeline             |
|  STT router                 |
|  Local LLM expansion        |
|  Personalization + phrase   |
|  TTS output                 |
|  Local protected user data |
|  Model manager              |
+--------------+--------------+
               |
               | explicit model download/update only
               v
+-----------------------------+
| Model distribution source   |
| Hugging Face / approved CDN |
+-----------------------------+

No application backend. No user account. No automatic telemetry.
```

## 3. Container View

| Container | Responsibility | Owns | Talks to |
|---|---|---|---|
| App shell / UI | Screens, navigation, accessibility, status presentation | UI state | Session coordinator, settings, model manager |
| Session coordinator | Orchestrates one communication turn and global app state | Turn state machine, cancellation tokens | Input, STT, LLM, output, data |
| Input pipeline | Audio capture, text/symbol input, VAD, segmentation | Audio buffers, input events | STT router, session coordinator |
| STT router | Selects and executes local ASR model | Model selection policy, confidence heuristics | Model manager, STT adapters |
| Expansion engine | Builds prompt, calls local LLM, parses candidates, applies guardrails | Prompt budget, candidate set | LLM adapter, context assembler, safety |
| Personalization service | Style presets, phrase bank, vocabulary, local learned signals | Profile objects, retrieval index | Storage, prompt builder |
| Output pipeline | Candidate display, TTS playback, quick selection, urgent mode | Playback state | TTS adapter, session coordinator |
| Local storage | Durable app data, settings, history, exported bundles | SwiftData/SQLite stores, files | All services via repositories |
| Model manager | Download, verify, install, version, delete, report status | Model registry, storage accounting | File system, network downloader, STT/LLM adapters |
| Security service | Key handling, data protection, app lock, safe logging | Key references, policy | Storage, platform Keychain/Secure Enclave |
| Diagnostics | Local-only ring buffer, performance counters | Diagnostics events | All components, no network |

## 4. Component Responsibilities

### 4.1 App shell / UI

- Screen composition and navigation.
- Presentation of session state, candidates, history, settings, model status.
- Accessibility tree, focus management, large targets, reduced motion.
- No direct model, database, or audio API access.
- Calls session coordinator and settings/model manager interfaces only.

### 4.2 SessionCoordinator

Single source of truth for active communication turn.

States:
```
idle
  -> capturing (optional)
  -> transcribing (optional)
  -> expanding
  -> candidatesReady
  -> speaking
  -> idle
```

Additional states: `modelNeedsSetup`, `degraded`, `error`.

Rules:
- Only one active turn by default.
- Starting new input cancels previous generation/TTS.
- Every async task has a turn ID and cancellation token.
- UI reflects state transitions via observable state.
- Failure never blocks manual text/phrase-bank path.

### 4.3 Input pipeline

- `AudioCaptureService`: requests microphone permission on first use, records PCM buffers, reports level/state.
- `VADService`: detects speech vs silence; trims silence; segments long audio; emits segments with timing.
- `TextInputAdapter`: normalizes whitespace, preserves user text, enforces max length.
- `PictogramInputAdapter` (post-MVP P2 future scope): maps local symbols/keywords to fragment text.
- `InputNormalizer`: removes accidental control chars, limits prompt length, tags source type.

### 4.4 STT router

- Determines model by selected language, mode, device capability, memory state, and failure history.
- Primary for `pt-BR`: dedicated pt-BR fine-tuned Parakeet CoreML (`neoemu/parakeet-tdt-0.6b-v3-ptBR-coreml` or approved equivalent).
- Primary for other European languages covered by the router (en/es/de/it; es/de/it UI localization post-MVP P1): Parakeet TDT 0.6B v3 CoreML.
- English-only fast option: Fluid Speech Mini CoreML.
- Accuracy fallback: Whisper Large v3 Turbo CoreML when device memory allows and user has not disabled it.
- Tiny fallback: Moonshine Streaming Tiny CoreML (English only).
- Future: Qwen3-ASR CoreML for broader language coverage.
- Returns structured result: transcript, language, confidence/uncertainty, segments, model ID, duration, fallback reason.

### 4.5 Expansion engine

Pipeline:
1. Validate input and length.
2. Retrieve phrase-bank matches and user vocabulary.
3. Assemble bounded context (style, language, recent turns if enabled, context preset).
4. Invoke local LLM with structured output contract.
5. Parse and validate candidates (JSON/schema or delimited format).
6. Apply guardrails: non-empty, length limits, meaning-preservation rules, banned/unsafe checks.
7. Rank candidates: style match, brevity, phrase-bank affinity, user feedback signals.
8. Emit candidates plus original input and model metadata.

### 4.6 Personalization service

- Stores and serves:
  - Style presets
  - Phrase bank items and favorites
  - Custom vocabulary and pronunciation hints
  - Context presets
  - Explicit user feedback/corrections
  - Locally learned ranking signals (P2)
- Provides retrieval for phrase bank (exact/fuzzy/tag).
- Does not silently alter authored content.

### 4.7 Output pipeline

- Candidate display and selection.
- TTS via `AVSpeechSynthesizer` or approved local TTS adapter.
- Interrupt/replay controls.
- Large-text face-to-face presentation.
- Urgent mode bypasses generative expansion when needed and uses curated phrases.

### 4.8 Storage repositories

- `ProfileRepository`
- `PhraseBankRepository`
- `HistoryRepository`
- `ModelRegistryRepository`
- `SettingsRepository`
- `ConsentRepository`
- `ExportImportService`

SwiftData for most app entities; SQLite or file-backed JSON for export manifests and model registry metadata if simpler. All writes atomic or transactional.

### 4.9 Model manager

- Maintains model catalog metadata: ID, version, runtime, language list, size, checksum, license, memory estimate, minimum OS.
- Handles resumable download, background URL session, verification, quarantine, install, rollback, deletion.
- Exposes model state to UI: not installed, downloading, verifying, installed, load failed, offline ready.
- Enforces free space and thermal/memory policy.

### 4.10 Diagnostics

- Local ring buffer for events: state transitions, latency, model load times, error codes, memory warnings, thermal state.
- Default: no raw audio, transcript, or profile content.
- User-initiated export only.

## 5. Key Data Flows

### 5.1 Text fragment expansion

```
User types fragment
  -> InputNormalizer
  -> SessionCoordinator(expanding)
  -> ExpansionEngine
       -> PhraseBankService (optional match)
       -> ContextAssembler
       -> LLMAdapter (local)
       -> ResponseParser
       -> Guardrails + CandidateRanker
  -> candidatesReady
  -> UI shows candidates + original fragment
  -> User selects/edit
  -> OutputPipeline TTS/display
  -> HistoryRepository save (if enabled)
```

### 5.2 Speech fragment expansion

```
Mic capture -> AudioCaptureService
  -> VAD segmentation
  -> STT router selects model
  -> STT adapter returns transcript + confidence
  -> UI shows transcript (editable)
  -> ExpansionEngine as text flow
```

Push-to-talk can skip live partial display in MVP. Streaming partials are P1.

### 5.3 Phrase bank direct speak

```
User selects favorite
  -> PhraseBankService load
  -> OutputPipeline TTS/display
  -> History save
```

No LLM required. Works when models unavailable.

### 5.4 Urgent path

```
Urgent action
  -> curated urgent phrase sheet OR direct short expansion if model warm
  -> immediate TTS/display
  -> no decorative styling
```

### 5.5 Model download/update

```
User chooses model
  -> ModelManager checks space/capability
  -> Download with progress/resume
  -> Checksum + metadata verify
  -> Install in Application Support
  -> Mark offline-ready
```

No user content sent during download. Download request exposes only model identifier/version.

## 6. Concurrency and Lifecycle

- UI on MainActor.
- `AudioCaptureService`, `VADService`, `STTAdapter`, `LLMAdapter`, `TTSAdapter` run off main thread via actors/tasks.
- Audio buffers and model sessions are actor-isolated.
- Each inference has timeout/cancellation; UI cancel propagates.
- App background: stop microphone and TTS; cancel active generation unless completing in short grace period; preserve persisted state.
- Memory warning: unload non-active models after turn; keep primary model warm if budget allows.
- Thermal pressure: switch to lighter model or reduce candidates; never crash UI.

## 7. Failure Handling and Degradation

| Failure | Behavior |
|---|---|
| Model not installed | Show setup; allow text input and phrase bank |
| Model load fails | Quarantine, offer re-download/fallback; keep manual path |
| STT unavailable | Prompt text input; phrase bank still works |
| STT low confidence | Show uncertain transcript, edit/retry/fallback model |
| LLM timeout/OOM | Cancel cleanly; offer phrase-bank or retry with shorter context |
| TTS fails | Show text prominently; allow copy/retry |
| Storage full | Block download; offer cleanup; never delete user data silently |
| Thermal warning | Suggest lighter model/urgent mode; pause background work |
| No microphone permission | Guide to Settings; text input remains primary fallback |

## 8. Latency and Memory Budgets

Set targets (verify on target devices; not guarantees):

- Input capture stop -> STT result: < 1 s for short push-to-talk clip.
- Fragment submit -> first candidate visible: < 1 s warm.
- Fragment submit -> full candidate set: < 2.5 s warm.
- Candidate selected -> TTS audio starts: < 300 ms.
- Model load from disk: measured and shown; keep warm where safe.
- Never block UI during model operations.

Budget policy:
- Reserve memory for UI + audio + active model.
- Unload inactive LLM/STT if memory pressure.
- Define per-model max context, max audio duration, max candidate count.
- Prefer ANE-friendly models for sustained STT.

## 9. Network Boundary

Allowed network activity:
1. User-initiated model download/update.
2. User-initiated local export via Files/AirDrop (OS handles transfer).
3. Optional update check if explicitly enabled.

Forbidden automatic behavior:
- Uploading audio, transcript, candidates, history, profile, diagnostics.
- Cloud inference.
- Cloud sync or account creation.
- Remote telemetry/crash reporting by default.

## 10. Architecture Traceability

- Requirements: `02-requirements.md`
- AI/model choices: `04-on-device-ai.md`
- Data/security: `05-data-privacy-security.md`
- UI/accessibility: `06-ux-accessibility.md`
