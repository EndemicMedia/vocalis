# 00 — Glossary and Definitions

This document defines terms used across the Vocalis plan. Definitions are normative for requirements and architecture documents.

## Product and AAC Terms

**AAC (Augmentative and Alternative Communication)**  
Methods and tools that support communication for people who cannot rely on speech alone. Includes unaided systems (gestures, signs) and aided systems (boards, apps, speech-generating devices).

**AAC user / speaker**  
The person using Vocalis to express themselves. The primary user and owner of their communication data.

**Communication partner**  
A person receiving or participating in the conversation: family member, friend, caregiver, clinician, educator, or stranger.

**Caregiver**  
A family member or support person who helps manage setup, vocabulary, or device access. Not automatically the data owner.

**Clinician / SLP**  
Speech-language pathologist or other clinician supporting communication goals, assessment, and therapy.

**Fragment**  
Incomplete, shorthand, noisy, or atypical input that carries intent but is not yet a fluent sentence. Examples: "want water", "dog video funny", "don't agree point".

**Expansion / fragment-to-sentence expansion**  
The process of turning a fragment into one or more fluent candidate utterances while preserving intended meaning and style.

**Utterance**  
A completed communication output shown to the user and optionally spoken aloud. An utterance may be selected from multiple candidates.

**Candidate**  
A proposed expansion of the current input. Candidates are ranked and displayed for user selection.

**Quick phrase / phrase bank**  
A locally stored reusable phrase or template. Phrase banks support fast communication, offline fallback, and personalized vocabulary.

**Personalization profile**  
A local collection of preferences: tone, formality, pace, vocabulary, favorite phrases, pronunciation hints, and feedback history.

**Context**  
Local information that may shape expansion: conversation history, partner, location preset, activity, schedule, therapy goal, or user-selected situation.

**Urgent mode**  
A low-friction mode that prioritizes speed, short wording, and essential meaning over polish or social nuance.

**Quick Wit / expressive add-on**  
Optional style controls that adjust humor, emphasis, urgency, or emotional tone.

**Mood indicator / tone cue**  
A visual or textual cue representing inferred conversational tone. Color must never be the only signal.

## AI and Model Terms

**LLM (Large Language Model)**  
A neural language model used locally to expand fragments into candidate utterances.

**SLM (Small Language Model)**  
A compact LLM suitable for on-device inference, typically 0.5B–3B parameters with quantization.

**ASR / STT (Automatic Speech Recognition / Speech-to-Text)**  
The process of converting audio speech into text.

**TTS (Text-to-Speech)**  
The process of converting selected text into spoken audio.

**VAD (Voice Activity Detection)**  
A lightweight model or signal process that detects speech segments and filters silence/noise before STT.

**Atypical speech / dysarthric speech**  
Speech affected by neurological or motor conditions such as ALS, cerebral palsy, stroke, Parkinson's disease, or apraxia. Characterized by variability, reduced intelligibility, irregular pacing, or altered articulation.

**Dysarthria**  
A motor speech disorder caused by weakness, paralysis, or incoordination of speech muscles.

**Apraxia of speech**  
A motor speech planning disorder where the person has difficulty programming the movements needed for speech.

**Language model runtime**  
The software that loads model weights and executes inference on device. Examples: MLX Swift, Core ML, CoreML-LLM.

**MLX Swift**  
Apple's Swift API for running ML models on Apple Silicon using unified memory and GPU-oriented execution. Used here for rapid local LLM prototyping.

**Core ML**  
Apple's framework for integrating trained models into Apple platforms. Can execute on CPU, GPU, and Neural Engine.

**CoreML-LLM**  
A Swift package/library for running Core ML LLM models on Apple devices. Considered for production LLM inference.

**ANE (Apple Neural Engine)**  
Dedicated Apple Silicon hardware accelerator for neural network inference. Preferred for sustained, battery-efficient STT and some LLM workloads.

**Quantization**  
Reducing model weight precision to save storage and memory. Common formats: 4-bit, 8-bit, palettized, GGUF, MLX quantized, Core ML palettized.

**KV cache**  
Key/value attention cache reused during autoregressive token generation to avoid recomputing prior tokens.

**Token**  
A unit of text processed by a model tokenizer. Token count is not the same as word count.

**Token/s**  
Output generation rate. Higher is faster but only meaningful with model size, device, context, and thermal state specified.

**First-token latency**  
Time from request submission to first generated token or first visible result.

**RTF (Real-Time Factor)**  
Processing time divided by audio duration. RTF below 1.0 means faster than real time.

**WER (Word Error Rate)**  
Percentage of words incorrectly recognized compared with a reference transcript. Lower is better.

**CER (Character Error Rate)**  
Percentage of characters incorrectly recognized compared with a reference transcript. Useful for languages and severe speech differences.

**Hallucination**  
Model output that is fluent but unsupported, invented, or unrelated to input. High-risk in communication expansion.

**Prompt budget**  
Maximum tokens allocated to system prompt, user profile, context, phrase retrieval, and user input.

**Model router**  
Local policy that chooses which STT or LLM model to use based on language, device, mode, memory, confidence, and latency.

**Model manager**  
Module that downloads, verifies, stores, versions, selects, and deletes local model files.

**Dysarthric fine-tune**  
A model adapted on atypical speech data to reduce recognition errors for users with speech disabilities.

**Confidence score / uncertainty heuristic**  
A model-provided confidence score or a clearly flagged heuristic indicating how reliable a model output or transcript is. Used to trigger fallback or ask for confirmation; heuristic uncertainty is never presented as a model confidence score.

## Apple and Architecture Terms

**SwiftUI**  
Apple's declarative UI framework used for the native iPad app.

**SwiftData / SQLite**  
Local persistence options. SwiftData for app-level models; SQLite for precise, auditable, or larger structured storage if needed.

**Keychain**  
Apple's secure credential storage. Used for encryption keys and sensitive access tokens if any exist.

**Secure Enclave**  
Apple hardware security subsystem. May protect keys for local encryption and biometric access.

**Actor / structured concurrency**  
Swift concurrency model used to isolate state and prevent UI-thread blocking during audio processing and model inference.

**Service / component**  
A cohesive module with a defined responsibility and interface. A component is not necessarily a separate process.

**Local-only**  
No backend server and no network dependency for normal product operation. Network may be used only for explicit model download/update or optional user-initiated export.

**Offline-ready**  
After required models are downloaded and installed, core communication features work without network access.

**Threat model**  
A structured description of assets, actors, trust boundaries, and attacks. Used in the privacy/security document.

## Requirement Language

**Must**  
Mandatory for the stated phase or release gate.

**Should**  
Strongly recommended; omission requires a documented decision.

**May**  
Optional or future capability.

**P0**  
Required for MVP. Blocks release if missing.

**P1**  
Required for beta or public launch.

**P2**  
Future enhancement.

**Acceptance criterion**  
Observable condition used to verify a requirement is satisfied.

**Exit criterion**  
Condition that must be met before moving to the next phase.

**Traceability**  
Ability to map a requirement to design, implementation, tests, and release evidence.

## Delivery Terms

**Swarm**  
The set of autonomous agents (A0 dispatcher/integrator, A1 UI, A2 AI runtime, A3 data/model manager/privacy, A4 QA, R reviewer) that implement the tickets.

**Human gate**  
A step needing a person, account, or physical device (H1 to H8 in `14-human-gates.md`). The ticket ends `Done-Pending-Human` and does not block downstream work.

**Lane B1 / Lane B2**  
B1 runs real models on the Apple Silicon Mac host autonomously; B2 runs them on a physical iPad and is a human gate.

**VocalisKit**  
The local Swift package under `ios/Packages/VocalisKit` that holds nearly all app code in separate targets.

**XcodeGen**  
Tool that generates the Xcode project from `ios/project.yml`; the generated project is not committed.

**Handoff**  
The evidence file an agent writes at the end of a ticket (`docs/vocalis-ipad/evidence/<ticket>.md`).
