# 04 — On-Device AI Architecture

## 1. Goals and Constraints

Goals:
- All speech recognition, sentence expansion, and speech synthesis run on iPad.
- No backend server or cloud fallback.
- Fast enough for live AAC use.
- Privacy-preserving: no audio/content upload.
- Model choices are replaceable behind stable interfaces.

Constraints:
- Target iPad M1/M2, iPadOS 18+ baseline; memory typically 8 GB or 16 GB, older 4 GB devices are not primary.
- App tab/process memory and thermal limits matter; benchmark on device.
- Model downloads can be large; storage, download, verification, and rollback needed.
- Atypical speech accuracy requires domain adaptation, not just generic ASR.

## 2. Model Pipeline Overview

```
Audio -> VAD/segmentation -> STT router -> local ASR -> transcript
Text/pictogram -> normalizer -> fragment
Transcript/fragment + profile + context + phrase bank
  -> PromptBuilder -> local LLM -> candidate parser -> guardrails -> ranker
  -> user selection -> TTS + display -> local history
```

## 3. Speech-to-Text (STT)

### 3.1 Decision

Use a tiered local STT stack, not one universal model.

| Role | Model | Runtime | Size | Languages | License | Notes |
|---|---|---|---|---|---|---|
| Primary Brazilian Portuguese | `neoemu/parakeet-tdt-0.6b-v3-ptBR-coreml` (pt-BR fine-tune of Parakeet v3; verify exact artifact) | Core ML, ANE, int8 encoder, 15 s window | ~603 MB | pt-BR | CC BY 4.0 (verify derivative chain) | Base Parakeet v3 training is European Portuguese; use dedicated pt-BR fine-tune for Brazilian speech. Reported no punctuation/capitalization; needs post-processing. Validate on target iPad. |
| Primary multilingual European | Parakeet TDT 0.6B v3 CoreML (`FluidInference/parakeet-tdt-0.6b-v3-coreml` or `mattt/parakeet-tdt-0.6b-v3-coreml`) | Core ML, ANE/CPU, iOS 17+ | ~600 MB download / 3.6 GB repo listing depending artifact | 25 European languages | CC BY 4.0 | Fast ANE inference; covers en/es/de/it and European Portuguese. Base model auto-detects language but can drift on short Portuguese spans; not the primary pt-BR choice. |
| English fast option | Fluid Speech Mini CoreML (`FluidVoice-Labs/fluid-speech-mini-coreml`) | Core ML, ANE, iOS 18+ | 253 MB | English | Verify model card before ship | Strong English accuracy; better background-voice handling; ~277 MB for 15 s clip. Not Portuguese. |
| Accuracy fallback | Whisper Large v3 Turbo CoreML (`mashbox-labs/whisper-large-v3-turbo-coreml-ane` or WhisperKit-compatible) | Core ML, ANE/CPU | ~964 MB–1 GB | 99 languages incl pt-BR | MIT base; verify conversion/card | Strong robustness; higher memory (~1.3 GB process) and battery; gate by device. Good fallback for Portuguese if pt-BR fine-tune fails. |
| Tiny fallback | Moonshine Streaming Tiny CoreML (`dantrejo03/moonshine-coreml`) | Core ML, ANE, iOS 18+ | ~64 MB | English only | MIT base; verify conversion | Very low memory; 15 s max, push-to-talk; lower accuracy. Not for Portuguese. |
| Future global expansion | Qwen3-ASR 0.6B/1.7B CoreML (`mattt/qwen3-asr-*`, `FluidInference/qwen3-asr-0.6b-coreml`) | Core ML, GPU/CPU | 0.9–2.4 GB; int8 ~0.7 GB | 30 languages incl Portuguese + Chinese dialects | Apache 2.0 | Better Asian coverage and broad multilingual option; slower and heavier; no streaming partials; add after pilot. |
| Atypical speech | Dysarthric fine-tunes (`dys-asr/parakeet-*`, `PINEAPPLEANANAS/ClaraVox-models`, SAPC2 FastConformer) | Research/PyTorch; needs Core ML conversion | varies | mostly English; check pt-BR adaptation | Check each card; some research/NC | Required for Vocalis differentiation; validate per condition and language. |

### 3.2 STT Router Policy

Inputs:
- Selected language / auto language
- Device model, RAM class, OS version
- Current thermal and memory pressure
- Model installation state
- Mode: standard, urgent, English-only, low-power
- Previous failure/confidence

Default order:
1. If selected language is `pt-BR` -> pt-BR fine-tuned Parakeet CoreML (primary).
2. If English-only fast mode and Fluid Speech Mini installed -> Fluid Mini.
3. If supported European language and Parakeet v3 installed -> Parakeet v3.
4. If unsupported language or low confidence and device memory allows -> Whisper Large v3 Turbo.
5. If memory constrained or model load failure -> Moonshine Tiny if English.
6. If no STT model usable -> manual text input.

Portuguese rule:
- `pt-BR` uses dedicated pt-BR fine-tune, not base Parakeet v3.
- Base Parakeet v3 lists Portuguese, but NVIDIA notes training data uses European Portuguese while many benchmarks use Brazilian Portuguese.
- Base model auto-detects language without prompt and can drift/detect English on short Portuguese spans; do not rely on it as the only pt-BR model.
- Whisper Large v3 Turbo supports pt-BR and is the accuracy fallback.
- Qwen3-ASR CoreML supports Portuguese and is a later broad-multilingual option, not MVP primary.

Fallback rules:
- Do not automatically run a multi-GB model on a device that fails memory check.
- Show which model produced transcript when fallback used.
- Keep model-specific failure counters locally to avoid retry loops.
- Low confidence should surface UI warning rather than silent bad expansion.

### 3.3 Audio Pipeline

- Sample rate: model-required 16 kHz mono PCM internally.
- Capture with AVAudioEngine; convert with AVAudioConverter.
- VAD trims silence; minimum speech segment ~0.3 s; max real-time window per model.
- For models with fixed windows (15/30 s), segment long audio with overlap and deterministic stitch.
- For streaming models, expose partial transcript; MVP can use push-to-talk + batch transcription.
- Cancel recording immediately releases audio buffers; temp audio in protected app container with short TTL.

### 3.4 STT Output Contract

```text
STTResult {
  transcript: String
  language: String?
  confidence: Double?        // model-specific or heuristic; nullable
  segments: [STTSegment]
  modelID: String
  modelVersion: String
  audioDuration: Double
  processingDuration: Double
  fallbackReason: String?
}
```

Do not fabricate confidence if model does not provide it. Use uncertainty flags from heuristics and mark as heuristic.

### 3.5 Atypical Speech Strategy

Baseline models are not sufficient for many AAC users. Required path:

1. Ship generic high-quality model for initial use.
2. Collect explicit, consented local correction data in pilot.
3. Evaluate dysarthric checkpoints:
   - Parakeet TDT dysarthric fine-tunes (e.g. SAPC2/unconstrained)
   - Whisper fine-tunes (e.g. Whisper SAP/ClaraVox)
   - Streaming FastConformer for CPU-friendly/streaming needs
4. Choose by measured WER/CER per condition (ALS, CP, stroke, Parkinson's, apraxia), not average alone.
5. Convert selected model to Core ML.
6. Keep a generic fallback for users whose speech is better served by it.
7. Make correction/phrase-bank personalization available independent of model swap.

License caution: some dysarthric checkpoints inherit non-commercial or research licenses. Verify before shipping or distribution.

## 4. Local LLM

### 4.1 Runtime Decision

| Phase | Runtime | Why |
|---|---|---|
| Prototype | MLX Swift | Easy 4-bit Hugging Face model loading, streaming, rapid experimentation on Apple Silicon |
| Production candidate | CoreML-LLM / Core ML | ANE-friendly, sustained thermal/battery benefits; compare against MLX on target iPad |
| Fallback | MLX Swift | If Core ML conversion/accuracy/availability blocks release |

Runtime abstraction:
```text
LLMService protocol
  load(model)
  stream(prompt, config) -> AsyncStream<Token>
  cancel()
  unload()
```
UI and prompt logic do not depend on MLX/CoreML specifics.

### 4.2 Candidate Models

Start with small quantized models in 0.5B–3B range. Exact choice requires eval on fragment-expansion tasks, not just generic chat benchmarks.

| Candidate | Size class | Notes |
|---|---|---|
| Qwen3 / Qwen3.5 0.6B–1.7B 4-bit | ~0.4–1.2 GB | Strong instruction following for size; multilingual; good prototype baseline |
| Gemma 3/4 E2B/1B-class 4-bit | ~0.8–2.5 GB | Strong quality; verify memory/thermal on 8 GB iPad |
| Llama 3.2 1B/3B Instruct 4-bit | ~0.8–2 GB | Known MLX/Core ML ecosystem; good baseline |
| LFM2.5 350M–1.2B 4-bit | small | Very fast/small fallback; quality must be evaluated |
| Phi-4-mini-class 4-bit | ~2.5 GB | Higher quality but heavier; not default on 8 GB iPad |

Default target: a **1–1.7B 4-bit instruction model** with ~2K–4K context. Use tiny model only as fallback.

### 4.3 Fragment Expansion Prompt Contract

System responsibilities:
- Expand fragment into natural utterance.
- Preserve meaning; do not add facts, promises, medical claims, or new requests.
- Sound like user's selected style, not generic assistant.
- Output valid structured candidates; no commentary.
- If fragment ambiguous or unsafe, ask/return short clarification candidate rather than invent.

Input context fields (bounded):
- Fragment/transcript
- Language
- Style preset (tone, length, formality, emoji allowed)
- Top phrase-bank matches (max small number)
- Optional custom vocabulary
- Optional context preset (restaurant, school, work, clinic)
- Optional last 1–2 turns if continuity enabled
- Mode: standard/urgent

Output contract:
- 2–3 candidate strings
- tone label per candidate
- optional caveat if ambiguity

Prompt budget:
- System rules: fixed minimal tokens
- Profile: capped
- Phrase bank: capped
- History: off by default or very small
- User input: capped
- Reserve output tokens for candidates

### 4.4 Guardrails

- Candidate non-empty, max length per mode.
- Preserve negation, urgency, names, numbers, and key nouns from input.
- Block or rewrite outputs that introduce new facts/commitments not implied by fragment.
- Urgent mode max short sentence(s), no humor/decorative text.
- Never generate medical diagnosis or emergency instructions beyond curated phrase bank.
- Show original fragment/transcript with candidates.
- Let user edit; edited content is marked user-authored.
- Phrase bank/curated emergency phrases bypass generative model.

### 4.5 Candidate Ranking

MVP ranking:
1. Schema/guardrail validity.
2. Length fit for mode.
3. Style preset match heuristics.
4. User explicit preference.
5. Diversity among candidates.

P2 local learning:
- Track accepted/edited/rejected candidates locally.
- Update simple preference ranking (e.g., tone/length weights), not model weights, unless explicit on-device fine-tune feature exists.
- Show learned preferences and allow reset.

## 5. Text-to-Speech

MVP:
- `AVSpeechSynthesizer` with system voices.
- Offline after voice available; verify per-language voice presence.
- Controls: play/stop/replay, rate, pitch, voice selection.
- Large-text display always accompanies speech.

Later:
- Personalized voice only with explicit consent, local-only storage, clear delete/export controls, security review.
- No voice cloning in MVP.

## 6. Model Management

Model catalog fields:
```text
ModelDescriptor {
  id, displayName, role (LLM/STT/VAD/TTS)
  version, runtime, format, quantization
  languages, sizeBytes, estimatedMemoryBytes
  minOS, minRAMClass, checksum, sourceURL, license
  installState, verificationState
}
```

Rules:
- Download only over HTTPS from approved source.
- Verify checksum before install; never execute arbitrary code from model repositories.
- Resume interrupted downloads; support cancel.
- Quarantine failed models; never silently replace last-known-good.
- Show disk usage and free-space requirement.
- Offline readiness = required role models installed and verified.
- Support user-initiated delete; deleting model leaves user data intact.

## 7. Performance and Thermal Policy

Measure on actual iPad M1/M2:
- STT: release-to-result latency, RTF, memory, battery.
- LLM: time to first token, full candidates, memory, thermal state over 30 min.
- TTS: start latency and audio reliability.
- Cold/warm model load.

Policy:
- Keep only active model(s) loaded where memory allows.
- Unload after idle timeout under pressure.
- On thermal warning, switch to smaller candidate/model and reduce candidate count.
- Never run STT and LLM simultaneously unless measured safe.
- Provide user-visible model mode: Fast / Balanced / Accurate.

## 8. Model Conversion and Evaluation Pipeline

For MLX:
1. Select HF checkpoint with license compatible with distribution.
2. Use 4-bit quantized MLX version or convert.
3. Load in Swift prototype; benchmark memory/tokens/s.
4. Run fragment-expansion eval set.

For Core ML:
1. Export/convert model (coremltools or existing Core ML repo build).
2. Verify tokenizer/config compatibility and license.
3. Test on macOS + physical iPad (not simulator only).
4. Measure ANE/GPU/CPU placement, memory, latency, thermal.
5. Package artifact with manifest/checksum.

For STT Core ML:
1. Prefer maintained Core ML conversions with published checksums/source.
2. Verify license and conversion notes.
3. Test target language audio, noise, atypical speech, long segmentation.
4. Integrate via runtime package/API, not custom fragile binary parsing.

## 9. AI Acceptance Tests

- Fragment meaning-preservation human eval.
- Candidate quality/rating by users and SLPs.
- WER/CER per language and speech condition.
- Latency/memory/thermal on M1 and M2 iPad.
- Offline operation after install.
- No network content transfer.
- Dysarthric fine-tune improvement vs generic baseline.
- Hallucination/unsupported addition rate.

See `07-testing-validation.md` for gates and metrics.
