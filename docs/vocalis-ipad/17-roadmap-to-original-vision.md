# 17 — Roadmap to the original vision

Written 2026-12-23 against `main-3ms7dd` at `dc677d6`. It adds to `16-production-plan.md`; it
does not replace it. Step IDs here start with `R` so they cannot be confused with the `P` steps
there.

The owner's statement of the original idea: the app listens to the person talking, does
on-device speech-to-text, processes it in real time and speaks back a more elegant or more
normal phrase.

Short answer: the plan kept speech input but narrowed it to push-to-talk followed by a
transcript review screen and a candidate picker, placed it late (V6), and none of it is built.
The listen, rephrase, speak loop as one continuous flow is in no ticket. This document says
how to get there.

## 1. What the history says

Method: `git fetch --unshallow`, then `git log --all --reverse`, the two `origin/codex/*`
branches and the heads of pull requests 1 to 11. The first plan commit is `9b70a1a`
(2026-12-19). Everything before it is the landing page and its README. There is no earlier
draft, design note or issue text in the repository: the earliest product description is
`0b39f17` (2025-09-01). Both `codex/*` branches are the already-merged heads of pull requests
8 and 9 and hold nothing extra.

| Source | What it says |
|---|---|
| `0b39f17` `README.md`, "The Solution" | "transforms fragments (spoken words, half-typed phrases, even sketches) into polished, natural sentences in real time" |
| `0b39f17` `README.md`, "Core Features" 1 to 7 | Fragment-to-sentence expansion; style personalization that "learns your preferences over time"; multi-modal input with "Voice (even fragmented or atypical speech)" listed first, then text, then pictograms, sketches, keyword taps; context awareness "without user needing to spell it out"; "Generates text and synthesized voice instantly. Offers multiple quick-swipe alternatives"; Quick Wit, emotion markers (gentle, enthusiastic, firm), urgent mode; on-device learning and secure profiles |
| `0b39f17` `README.md`, examples | Input "want… water", output "Could I have a glass of water, please?" (and two more). Input goes straight to output; no review step is described |
| `0b39f17` `README.md`, "Differentiators" | Compared with Voiceitt and Whispp, which "clean speech"; Vocalis adds fragments and personalization |
| `0b39f17`, `692d25f` `index.html` | Same seven features. Roadmap: "Beta launches with core text-to-speech in Q1 2025, followed by gesture input, multilingual voices, and offline support" |
| `30fb0b4` `translations.js` | Page in en, pt-BR, es, de, it |
| `7cf225b` `translations.js` | "Edge speech sampling with adaptive noise handling"; "blends on-device inference with secure cloud fine-tuning"; context engine scores "intent, environment, and partner"; caregiver approval workflows; investor claims |
| `636fa08` `translations.js` | Hero: "turns shorthand speech, whispers, and gestures into full sentences". Solution: "Vocalis listens to fragments, text, and pictograms, infers intent, and produces fluid speech that carries the user's tone, pace, and preferred vocabulary". "Produces polished text and speech output in under a second". Eye-tracking selections. Pipeline: signal capture, intent engine, response composer, "streams text and natural voice". "Voice synthesis pipeline checks clarity, pacing, and emotional intent before playback". Next: "gesture capture, multilingual voices, caregiver broadcast mode, and offline co-pilot prompts". Care-team dashboard, EMR integration, encrypted sync |
| `df0697b` `translations.js` | Conversation mood indicator: live colour cues for the tone of the conversation, later in AR glasses |
| `ce7279b` `translations.js` | Funding roadmap: phase 1 core fragment-to-sentence engine with pilot users; phase 2 multi-modal input for 1,000 users; phase 3 advanced personalization and clinical integrations |

Two things the history does and does not support:

- It supports the owner's statement on the flow: voice is the first input named, output is
  synthesized voice, "in real time" and "instantly" are in the first commit, and "Vocalis
  listens" is in `636fa08`.
- It never says the sentence is spoken without the user confirming it. "Quick-swipe
  alternatives" implies the user still chooses. It also never says speech recognition runs on
  the device: the early copy says "on-device learning" and "edge processing", and `7cf225b`
  mentions cloud fine-tuning. Fully automatic speaking and on-device recognition come from
  the owner's statement and, for recognition, from the iPad plan (FR-021).

## 2. Original capability against the plan and the code

Built status is for the app a user would run today: `LiveComposition` wires placeholder
expansion, no model runtime exists, and nothing in `VocalisSpeech` beyond a placeholder file
(`HANDOFF.md`, `16-production-plan.md` section 1).

| # | Original capability (source) | In the current plan | Built |
|---|---|---|---|
| 1 | Listen to the person speaking (`0b39f17`, `636fa08`) | Changed. Push-to-talk, hold or toggle (FR-013, V6-T04). FR-014 asks for capture that ends on silence, but no V6 ticket delivers hands-free listening | Provisional contracts and fakes only (V6-T01: `AudioCaptureService`, `VADService`, `STTService`, `STTRouter`, `SpeechSessionState`). No capture, no VAD, no adapter |
| 2 | Speech-to-text on the device (owner; FR-021) | In plan, V6, narrowed by D20 to two Parakeet artifacts | Not built. No model approved (H2), no artifact verified |
| 3 | Real-time processing (`0b39f17`; "under a second" in `636fa08`) | Changed. Batch transcription after release; streaming partials are P1 (`03` section 4.4). Budgets: transcript under 1 s (NFR-002), 2 to 3 candidates under 2.5 s (NFR-001). No end-to-end budget from end of speech to spoken output | Not built, nothing measured |
| 4 | Speak the better phrase back (`0b39f17` examples) | Changed. Transcript review screen (V6-T09), then a candidate picker, then speech. At least two taps between the user's speech and the spoken sentence. No automatic speaking anywhere | System TTS is built (V3). The speech-to-speech chain is not |
| 5 | Fragment to sentence, typed (`0b39f17`) | In plan, V4 | Pipeline exists in the package with a stub runtime; the live app uses a placeholder; no real model has run |
| 6 | Atypical speech (`0b39f17`) | Deferred past 1.0 (FR-029 P1, ADR-005, H8) | Not built |
| 7 | Whispers (`636fa08`) | Dropped, never mentioned | Not built |
| 8 | Style and tone presets (`0b39f17`) | In plan, V5 | Contracts, fakes and prompt support on the branch; no screen |
| 9 | Learns preferences over time (`0b39f17`) | Changed. Explicit feedback and visible weights in V5; automatic ranking is P2 (FR-041) | Not built |
| 10 | Sounds like the user: pace, vocabulary, voice (`636fa08`) | Changed. Vocabulary and style in V5. Voice is the system voice; a personal voice is P2 (FR-055); voice cloning is excluded (ADR-006) | Rate, pitch and voice settings exist but are not on a live screen |
| 11 | Context awareness without being told (`0b39f17`); partner, place, schedule (`636fa08`) | Changed. User-chosen context presets in V5; recent-turn continuity is P2 (FR-042). Automatic detection is dropped | Not built |
| 12 | Quick-swipe alternatives (`0b39f17`) | Deferred, P1 (FR-060). Buttons in V4 | Candidate cards with buttons exist |
| 13 | Quick Wit (`0b39f17`) | In plan, V5 | Expansion flag on the branch; no control in the app |
| 14 | Emotion markers: gentle, enthusiastic, firm (`0b39f17`) | Changed. Folded into tone labels and style presets | Not built |
| 15 | Urgent mode (`0b39f17`) | In plan, V5, with curated phrases that need no model | Seed content written, not installed |
| 16 | Pictograms, keyword taps (`0b39f17`) | Deferred, P2 (FR-017) | Not built |
| 17 | Sketches (`0b39f17`) | Dropped. Only camera capture of symbols remains, P2 (FR-019) | Not built |
| 18 | Gestures, gesture capture (`636fa08`, roadmap) | Dropped | Not built |
| 19 | Eye tracking (`636fa08`) | Changed. The operating system's Switch Control and keyboard in 1.0; dedicated accessories P2 (FR-018) | Automated accessibility audit only |
| 20 | Conversation mood indicator, AR later (`df0697b`) | Dropped as a feature. Only "tone hints as text and icon" survives (`11-version-map.md` V5) | Not built |
| 21 | Privacy, on-device learning, secure profiles (`0b39f17`) | In plan and stricter: no backend at all (ADR-002) | Local store built |
| 22 | Encrypted sync, cloud fine-tuning (`636fa08`, `7cf225b`) | Dropped (ADR-002); peer-to-peer sync is P2 (FR-079) | Not built |
| 23 | Care team: shared vocabularies, dashboard, broadcast mode, EMR, analytics | Dropped or P2 (FR-085); EMR is a non-goal | Not built |
| 24 | Offline (`692d25f` roadmap) | In plan, as a core rule | Phrase bank and TTS work offline |
| 25 | Five languages; multilingual voices | Changed. App in en and pt-BR; es, de, it are P1 | en and pt-BR strings |
| 26 | "Any speaker, tablet, or partner app"; phone overlay | Changed. iPad only (ADR-001) | iPad only |

The gaps that matter for the owner's statement are rows 1, 3, 4 and 6. Rows 2 and 5 are
planned but unbuilt and are prerequisites.

## 3. What "back to the original" means here

One loop: **listen, understand, rephrase, speak**, with the user in control of how much the
app does without asking.

| Level | Name | What the user does | Status |
|---|---|---|---|
| M0 | Push-to-talk and review | Holds or taps a button, checks the transcript, picks a sentence | V6 as planned |
| M1 | Listen and confirm | Turns listening on once. Speaks. The app detects the end of the turn, shows what it heard and the best sentence, and speaks it on one tap | New |
| M2 | Listen and speak | As M1, but when every safety check passes the app speaks after a short visible countdown that any touch cancels. When a check fails it behaves as M1 | New, opt-in |

M2 with the countdown set to zero is the owner's sentence taken literally. This document
does not plan a mode that speaks unchecked content: section 7 lists the checks.

"Real time" is defined as a number, not a word: time from the end of the user's last word to
the sentence being ready (M1) or audible (M2). Section 6 sets targets. It will be seconds,
not instant. "Under a second" (`636fa08`) is not a target this plan can promise.

## 4. Architecture

### 4.1 Modules

| Module | Change | Contents | Runs on Linux |
|---|---|---|---|
| `VocalisContracts` | Extend | Streaming capture, streaming VAD, streaming STT, turn events, one turn state, auto-speak policy, audio session control | Yes |
| `VocalisConversation` | New package target | `TurnDetector`, `ListeningCoordinator`, `TranscriptNormalizer`, `AutoSpeakGate`, `LatencyTrace`. Pure Swift, no Apple frameworks | Yes |
| `VocalisSpeech` | Fill in (placeholder today) | `EngineAudioCapture` (AVAudioEngine), `AudioSessionController`, `EnergyVAD`, model VAD adapter, STT adapters, `DefaultSTTRouter` | `EnergyVAD` and router only |
| `VocalisAI` | Extend | `rephrase` intent, single-candidate fast path, strict guardrail profile | Yes |
| `VocalisTTS` | Change | Stops owning the audio session category (`SystemSpeechEngine.swift:122` sets `.playback`); reports start and end of audible speech | No |
| `VocalisFeatures/Listen` | New | Listening control, live transcript, confirm card, countdown, settings | No |
| `VocalisTestSupport` | Extend | Scripted frame source, scripted VAD, scripted streaming STT, virtual clock | Yes |

Keeping the turn logic in a target with no Apple imports is the main design choice: the part
most likely to be wrong (when a turn ends, when it is safe to speak) can then be tested on
Linux and in the fast CI job with a virtual clock.

### 4.2 Interfaces

Sketches, to be frozen in R1-1. They extend the V6-T01 types, which are still provisional.

```swift
/// 16 kHz mono frames while listening. Nothing is written to disk.
public protocol AudioFrameSource: AppService {
  func frames() async throws(AudioCaptureError) -> AsyncStream<AudioFrame>
  func pause() async      // keep the engine, drop frames (used while the app speaks)
  func resume() async
  func stop() async
}
public struct AudioFrame: Sendable { var samples: [Float]; var time: TimeInterval }

public protocol VoiceActivityDetecting: Sendable {
  mutating func process(_ frame: AudioFrame) -> VoiceActivity   // probability 0...1, no I/O
}

public protocol TurnDetecting: Sendable {
  mutating func ingest(_ activity: VoiceActivity, at time: TimeInterval) -> [TurnEvent]
  mutating func closeNow(at time: TimeInterval) -> [TurnEvent]  // the user's "done" control
}
public enum TurnEvent: Sendable {
  case speechStarted, softEndpoint, speechResumed, hardEndpoint(reason: EndReason)
}
public struct EndpointingProfile: Codable, Sendable {
  var softSilence, hardSilence, minimumSpeech, maximumTurn, preRoll: TimeInterval
}

public protocol StreamingSTTService: AppService {
  var model: STTModelDescriptor { get }
  func begin(language: LanguageTag) async throws(STTError)
  func feed(_ frame: AudioFrame) async
  func partials() async -> AsyncStream<STTPartial>   // may be empty for batch models
  func finish() async throws(STTError) -> STTResult  // reuses the V6 result type
  func cancel() async
}

public enum ExpansionIntent: Sendable { case expand, rephrase }  // added to ExpansionRequest

public protocol AutoSpeakGating: Sendable {
  func decide(_ turn: CompletedTurn, settings: ListenSettings) -> AutoSpeakDecision
}
public enum AutoSpeakDecision: Sendable {
  case speakAfter(TimeInterval)
  case confirm(reasons: [AutoSpeakBlock])   // content-free reasons, shown to the user
}

public protocol AudioSessionControlling: AppService {
  func activate(_ use: AudioUse) async throws    // .speakOnly, .listenAndSpeak
  func events() async -> AsyncStream<AudioSessionEvent>  // interruption, route change
}
```

`ExpansionRequest` already allows `maxCandidates = 1` (`ExpansionService.swift:52`), so the
single-candidate path needs no contract change beyond the intent.

One turn state replaces the standalone `SpeechSessionState` (already listed as a freeze
problem in `HANDOFF.md` item 13):

```
off -> listening -> hearing -> endpointing -> transcribing -> rephrasing
    -> ready (M1: waits for a tap)  |  countdown (M2) -> speaking -> listening
any state -> off (stop), -> listening (cancel), -> degraded (model or audio failure)
```

Every transition carries a turn ID. A result that arrives for an old turn ID is dropped
(NFR-013).

### 4.3 Audio pipeline

1. `AudioSessionController` sets `.playAndRecord` with speaker output when listening is on
   and returns to `.playback` when it is off. Phrase-bank speech keeps working in both.
2. `EngineAudioCapture`: input tap on `AVAudioEngine`, `AVAudioConverter` to 16 kHz mono
   float, frames of about 32 ms, delivered off the main thread.
3. A ring buffer holds at most the maximum turn length plus pre-roll (15 s plus 0.3 s is
   about 1 MB). Audio stays in memory. Listening mode writes no audio file, so there is no
   temporary file to clean (stricter than V6-T10, which still applies to push-to-talk if it
   keeps files).
4. VAD gives a speech probability per frame. Start with `EnergyVAD`: deterministic, pure
   Swift, testable on Linux. A model VAD goes behind the same protocol once R0-3 says the
   energy version is not good enough.
5. `TurnDetector` turns VAD output into turn events using the user's `EndpointingProfile`.
6. Frames of the open turn go to the STT service as they arrive. A batch model simply
   collects them and transcribes at the soft endpoint.
7. **Half-duplex.** While the app speaks, and for a short tail afterwards, the frame source
   is paused and frames are dropped. The app therefore never transcribes its own voice. The
   cost is that the user cannot interrupt by voice; the Stop control and any touch interrupt.
   Interrupting by voice needs echo cancellation that removes the synthesizer's output from
   the microphone signal. Whether Apple's voice processing does that for `AVSpeechSynthesizer`
   is not established (section 9), so it is a spike, not a plan.
8. Listening stops when the app leaves the foreground, the device locks, a call or another
   interruption starts, or the input route disappears. It never restarts by itself; the user
   turns it back on. It is never on at launch.

### 4.4 Turn detection

Fixed silence thresholds are the weak point for the people this app is for. Pauses inside an
utterance can be long (ALS, dysarthria, apraxia, stuttering blocks), and breath noise or
involuntary sounds can look like speech. The design therefore does not rely on one number:

- **Two endpoints.** A soft endpoint (default 0.5 s of silence) starts transcription and
  rephrasing speculatively. A hard endpoint (default 1.2 s) closes the turn. If speech resumes
  between them, the speculative work is cancelled and the turn continues. When the compute
  finishes inside that window, the wait the user feels is the hard endpoint, not the hard
  endpoint plus compute.
- **Presets the user picks:** Quick (0.7 s), Standard (1.2 s), Patient (2.5 s), and Manual,
  where a turn closes only on the "done" control. Any value from 0.5 to 6 s can be set.
- **A "done" control always closes the turn at once,** and a "keep going" control holds it
  open. Both are large targets and work with Switch Control.
- **Maximum turn** equals the STT model window (15 s for the planned Parakeet artifacts).
  A longer turn is cut at the quietest point in the last second and continued.
- **Adapting** (R4-4): the app counts how often speech resumed after a soft endpoint and how
  often the user reopened a closed turn, and proposes a longer preset. It never changes the
  value silently (same rule as OQ-018).

A learned end-of-turn model is not planned. One exists for Parakeet (a 120M streaming model
with an end-of-utterance token) but the only description found says it is English-only, and
none of this was run (section 9).

### 4.5 From transcript to sentence

1. `TranscriptNormalizer` (deterministic): collapse immediate repetitions ("I I I want"),
   drop a configurable list of fillers, restore capitalization and final punctuation (the
   pt-BR Parakeet artifact is reported to give neither). It never removes "no", "not", "não",
   numbers or names.
2. If the normalized transcript is already a complete sentence, it is the first candidate and
   needs no model. This is the spoken twin of speak-as-typed (D8): **speak-as-heard is always
   the first card.**
3. Otherwise `LocalExpansionService` runs with `intent: .rephrase`, one candidate, short
   output cap, the user's style. `rephrase` tells the prompt to tidy a disfluent sentence
   without adding content; `expand` (today's behaviour) completes a fragment. The choice is by
   rule: fewer than a set number of content words means `expand`.
4. Guardrails with the strict profile (section 7), then the gate.
5. Alternatives (up to two more candidates) are generated only after the first is shown, and
   only if the user asks or stays on the card. This keeps the first sentence fast.

### 4.6 Models

Nothing here has been run on a device or anywhere else by this project. Choices are made in
R0 by measurement.

| Role | Candidates | Known | Not known |
|---|---|---|---|
| STT | The two Parakeet CoreML artifacts already in D20 (pt-BR fine-tune, base v3), used on closed turns | Listed in `04-on-device-ai.md` from model cards | Whether the pt-BR artifact exists as described, its licence chain, latency and memory on an 8 GB iPad, whether it yields any confidence signal, accuracy on atypical speech |
| STT, streaming | Apple `SpeechAnalyzer` / `SpeechTranscriber` | Apple documents on-device transcription with optional "volatile" interim results, iOS and iPadOS 26 and later | Whether pt-BR is supported and installable; forum posts report it unavailable in the simulator and a listed locale that would not download; behaviour on atypical speech. Needs an availability check because the deployment target is 18.0 |
| STT, streaming | Parakeet end-of-utterance 120M via the FluidAudio Swift package | Described as streaming with an end-of-utterance token | Described as English-only; licence; quality; not run |
| VAD | Energy VAD (ours); Silero VAD in CoreML | Silero is the VAD FluidAudio is described as using | Licence and behaviour on quiet, breathy or dysarthric speech |
| LLM | As D9 and H2: one small 4-bit model through MLX | MLX does not run in the simulator; large models need the Increased Memory Limit entitlement (`16`, section 1) | Whether one candidate can be produced in about a second; whether STT and LLM can stay loaded together on 8 GB |
| TTS | System voices (built) | Works offline once the voice is installed | Start latency under `.playAndRecord` |

`04-on-device-ai.md` section 7 says "never run STT and LLM simultaneously unless measured
safe". Speculative rephrasing at the soft endpoint runs them back to back with both loaded, so
R0-4 must measure that before R2 depends on it.

## 5. Atypical speech

This is the original differentiator (`0b39f17`: "even fragmented or atypical speech") and the
least certain part of the whole product. Stated plainly:

- General speech recognizers are known to do much worse on dysarthric speech than on typical
  speech. How the planned models do is unmeasured, in either language.
- The dysarthric checkpoints named in `04-on-device-ai.md` section 3.5 are research models,
  mostly English, some with non-commercial licences. None has been converted or run. No
  pt-BR atypical-speech model or public corpus is known to this project.
- If recognition is poor, the listen-and-speak loop is poor, and M2 would speak wrong
  sentences. That is why M2 depends on measured recognition quality per user, not on a
  release date.

The plan does not wait for a fine-tuned model:

1. **Measure first** (R0-5, R4-1): a small consented set of recordings from the owner's
   target users, scored per speaker, kept off the repository.
2. **Personal vocabulary by example** (R4-2): the user records their own way of saying a few
   dozen words or phrases that matter to them. At recognition time the turn is also compared
   with those recordings, and a close match overrides the general transcript. The comparison
   method (encoder embeddings or classic template matching) is an open technical question and
   starts as a spike. This is what Voiceitt-style products do and it needs no model training.
3. **Vocabulary biasing**: the V5 custom vocabulary is offered to the recognizer or used to
   correct near misses after recognition, whichever the chosen model allows.
4. **Per-user gate**: the app tracks, on the device, how often the user accepts the heard
   text unedited. M2 is only offered once that rate is above a threshold (section 7).
5. **Fine-tuned checkpoint** (R4-3): only after the measurements say which conditions need it,
   and only with a licence that allows distribution.

Whispered speech (`636fa08`) is treated as one more condition to measure in R0-5, not a
feature to promise.

## 6. Latency budget

Targets, measured from the end of the user's last word on an 8 GB M1 iPad with models warm.
None is measured yet. `LatencyTrace` records each stage per turn, without content, so the
device gate can report them.

| Stage | Target | Source of the number |
|---|---|---|
| Soft endpoint | 0.5 s | Setting |
| Final transcript, turn under 10 s | 1.0 s or less after the soft endpoint | NFR-002 |
| One rephrased sentence | 1.2 s or less | New; NFR-001 only gives first token under 0.8 s and 2 to 3 candidates under 2.5 s |
| Guardrails and gate | 0.05 s or less | New |
| Hard endpoint (Standard) | 1.2 s after the last word | Setting |
| TTS start | 0.3 s or less | NFR-003 |

| Result | Target, median | Target, 9 in 10 turns |
|---|---|---|
| M1: sentence on screen | 2.7 s | 4 s |
| M1, speak-as-heard path (no model) | 1.6 s | 2.5 s |
| M2: sentence audible, 1.5 s countdown | 4.5 s | 6 s |
| M2: sentence audible, no countdown | 3.0 s | 4.5 s |

With the Patient preset a turn cannot close before 2.5 s, so the speak-as-heard figure grows
by about 1 s and the others by little, because the model work then fits inside the wait. If the device numbers miss these, the
order of remedies is: streaming STT so the transcript is ready at the endpoint, a smaller or
faster LLM, streamed TTS of the first clause. D10 already defers streamed candidates and
prefix caching until numbers exist; that stays.

## 7. Safety before anything is spoken automatically

Speaking for someone without their confirmation can put words in their mouth. In M2 a
recognition error and a model error multiply. M2 ships only when all of these are true.

Preconditions on the product:

- P1-1 and P1-2 of `16` are done: today's guardrails accept "no pain" becoming "No, I am in
  pain" and added content (`HANDOFF.md` item 6). M1 may ship with those open only because the
  user confirms; M2 may not.
- Real-model quality thresholds of D13 are met on the rephrase task as well as expansion.
- A speech and language professional or safeguarding reviewer has reviewed the M2 rules
  (new human gate H10).

Checks on every turn (`AutoSpeakGate`), all of which must pass or the turn falls back to M1:

1. The user turned M2 on in Settings after reading a plain explanation; a visible indicator
   shows M2 is active.
2. Recognition is trusted: the recognizer gave a real confidence above the threshold, or the
   turn matched a personal vocabulary recording. A model with no confidence signal never
   qualifies on its own (the contract forbids inventing one, `STTService.swift`).
3. The user's recent unedited-acceptance rate is above the threshold (default 9 in 10 over
   the last 30 turns).
4. The sentence passes the strict guardrail profile: no warnings at all, polarity and
   numbers and names preserved, and every content word in the output traces to a content word
   in the transcript. Only words from a closed list (articles, auxiliaries, politeness) may be
   added. Anything else waits for a tap.
5. No sensitive category in transcript or output: health and medication, emergency,
   self-harm, abuse, money, promises and commitments, consent, insults. These always wait for
   a tap. Urgent phrases stay on the curated, model-free path (NFR-055).
6. The speech came from the user. The app must not speak a conversation partner's words as
   the user's. This has no verified solution yet: candidates are a near-field level threshold
   set during setup, or a speaker check, both to be tested in R0-6. Until one is shown to work,
   M2 is limited to turns the user opens with a touch or switch (the app then listens for one
   turn and speaks), which removes the problem at the price of one action per turn.
7. Not a repeat of the sentence just spoken, and not while the app's own speech or its tail
   is playing.

During and after:

- The countdown is visible and announced; any touch, switch press or key cancels it.
- Stop is always on screen and stops speech at once.
- History marks the entry as spoken automatically. A "that was wrong" control records it
  locally and can speak a correction phrase the user chose in advance.
- Three "that was wrong" marks in a session turn M2 off for that session and say so.

Privacy that changes because the microphone stays open (to `05-data-privacy-security.md`):

- Other people's speech reaches the microphone. Their audio is held in memory only for the
  length of a turn, is dropped when the turn is not the user's, and is never written to
  history, logs or disk.
- The first-run and Settings text must say that the microphone is on while listening is on,
  that nothing leaves the device, and that listening stops when the app is not in front.
- The network audit (E2E-06e) is extended to a ten-minute listening session.

## 8. Steps

Where: **Linux** (edit, static checks, Docker run of the Apple-independent targets), **CI**
(hosted macOS run), **Mac** (a real Apple Silicon Mac, only if `16` P0-11 or P3-5 says hosted
runners cannot run the models), **Device** (physical iPad), **Human**. Size: S under half a
day, M one to two days, L three to five days. `P`, `D` and `H` IDs refer to `16` and
`14-human-gates.md`.

### Phase R0: decide and measure

No product code. Each spike ends in a short written result under `evidence/`.

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R0-1 | Owner decisions 1 to 4 of section 11 | Answers recorded in `09` as ADRs | Human | none | S |
| R0-2 | STT choice for listening: run the two Parakeet artifacts and, on iPadOS 26, `SpeechTranscriber` on the same en and pt-BR recordings | Table of word error rate, time to final transcript, peak memory, confidence signal yes or no, licence; one recommendation | Mac or CI for Parakeet (if P0-11 allows), Device for the Apple API and for timings | H2; H1 for Device | M |
| R0-3 | VAD and endpointing on recorded turns: energy VAD against a model VAD, three presets | Rate of turns cut early and of late closes per preset and per speaker | Linux for the energy VAD and the scorer; Mac or Device for the model VAD | recordings from R0-5 | M |
| R0-4 | Memory and heat with STT and LLM both loaded; speculative rephrase | Peak memory, no jetsam in a 30-minute listening session on 8 GB; yes or no for speculation | Device | P3-4, R0-2, H1 | M |
| R0-5 | Recording set: at least 5 speakers the app is for, plus typical-speech controls, en and pt-BR, about 50 turns each, with consent and a storage rule; includes whispered turns | Set exists outside the repository; consent text approved | Human | owner, H8 contacts | M |
| R0-6 | Whose voice: near-field level threshold and one speaker check, two people at conversation distance | False accept rate of the partner's turns; yes or no for check 6 | Device | H1 | M |
| R0-7 | Echo: does voice processing remove `AVSpeechSynthesizer` output from the input; TTS start latency under `.playAndRecord` | Yes or no; measured tail length needed for half-duplex | Device | H1 | S |

### Phase R1: the loop with fakes

Everything here is Apple-independent and can start before any model or device exists.

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R1-1 | Contracts of section 4.2; one turn state; fakes; change note on V6-T01 | Contract tests pass; UI target imports no AVFoundation or CoreML (the V6-T01 check) | Linux, CI | none (V6-T01 is provisional) | M |
| R1-2 | `EnergyVAD` and `TurnDetector` with presets, done and keep-going, maximum turn | Table-driven tests on synthetic audio with a virtual clock: same input, same events; no hard endpoint while speech resumes inside the window | Linux | R1-1 | M |
| R1-3 | `TranscriptNormalizer`, en and pt-BR | Fixture pairs pass; negations, numbers and names are never removed (property test) | Linux | R1-1 | S |
| R1-4 | `rephrase` intent, single-candidate path, speak-as-heard first | Prompt and parser tests; pipeline regression unchanged for `expand` | Linux, CI | P3-1 | M |
| R1-5 | Strict guardrail profile and `AutoSpeakGate` | Every must-reject pair from P1-1 and P1-2 gives `confirm`; a set of must-speak pairs gives `speakAfter`; each block reason has a test | Linux, CI | P1-1, P1-2 | M |
| R1-6 | `ListeningCoordinator`: full state machine, turn IDs, speculation and cancel, half-duplex, stop conditions | Scripted sessions with fake frames, STT, LLM and TTS: no stale result after cancel at every state; no frame consumed while speaking; `LatencyTrace` complete | Linux, CI | R1-2 to R1-5 | L |
| R1-7 | Rephrase corpus: 100 en and 100 pt-BR disfluent or fragment transcripts with accepted outputs and must-reject outputs | Corpus loads; scripted-fake regression green; marked "not quality evidence" as D12 | Linux | R1-4 | M |

### Phase R2: listen and confirm (M1) on a device

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R2-1 | `AudioSessionController`; TTS stops owning the category | Phrase speech works with listening on and off; interruption and route tests with fakes; E2E-03 green | CI, Device | P2-10 | M |
| R2-2 | `EngineAudioCapture` as a frame source; push-to-talk reimplemented on top of it | Converter test on injected buffers; cancel releases buffers; V6-T05 acceptance still met | CI, Device | R1-1, V6-T03 | M |
| R2-3 | STT adapter chosen in R0-2 behind `StreamingSTTService`; router reuse | Loads a verified artifact; fixture word error rate within `13` section 5 limits | CI or Mac, Device | P4-4, H2, R0-2 | L |
| R2-4 | Listen screen: listening control, level and state as text and icon, live heard text, confirm card with speak-as-heard first, done and keep-going, endpoint presets in Settings | UI tests with fakes: E2E-09 (listen, fixture audio, confirm, speak, history), 09b (cancel at each state), 09c (pause resumes turn), 09d (listening stops in background and does not restart); accessibility audit clean | CI | R1-6, P2-2 | L |
| R2-5 | Live wiring: listening is offered only when a verified STT model is installed; otherwise the control explains what to install | Simulator takes the no-model path; hosted test | CI | R2-3, P3-9 | S |
| R2-6 | Privacy text, microphone usage string, ten-minute network audit | Audit shows zero requests; text reviewed by the owner | CI, Human | R2-4 | S |
| R2-7 | M1 device gate: 30-minute listening session, en and pt-BR, latency table against section 6, memory, heat, no transcript of the app's own voice | Report signed by the owner (new human gate H9) | Device, Human | R2-1 to R2-6, R0-4 | M |

### Phase R3: listen and speak (M2)

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R3-1 | M2 setting with explanation, indicator, countdown, cancel by any input | UI tests: E2E-10 (gate passes, countdown, speaks), 10b (any touch cancels), 10c (gate fails, falls back to confirm with the reason shown) | CI | R2-4, R1-5 | M |
| R3-2 | Acceptance-rate tracking, "that was wrong", session cut-off, history flag | Unit tests; reset in Personalize; nothing but counts stored | CI | R3-1 | M |
| R3-3 | Check 6 as decided by R0-6: touch-opened turns only, or the verified voice check | Partner-speech fixtures never reach `speakAfter` | CI, Device | R0-6 | M |
| R3-4 | Real-model run of the rephrase corpus and the gate | D13 thresholds met; zero must-reject outputs spoken across the corpus | CI or Mac | P3-6, R1-7 | M |
| R3-5 | Safety review (H10) and M2 device gate: scripted sessions with planted recognition errors and a second speaker | Zero wrong automatic utterances in the scripted set; reviewer sign-off | Device, Human | R3-1 to R3-4 | M |

### Phase R4: atypical speech

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R4-1 | Scoring harness over the R0-5 set, per speaker and condition | Baseline table for the shipped recognizer; rerunnable with one command | Mac or CI | R0-5, R2-3 | M |
| R4-2 | Personal vocabulary by example: spike, then record, match, manage and delete screens | Spike states the method and its error rates; feature improves per-speaker accuracy on the recorded words in R4-1 | Device, CI | R4-1 | L |
| R4-3 | Fine-tuned checkpoint decision (FR-029, OQ-006): evaluate, convert, licence | Measured gain over baseline per condition; licence allows distribution; else a written no | Mac, Human | R4-1, H2, H8 | L |
| R4-4 | Endpoint suggestions from the user's own pauses | Suggestion appears in tests after scripted resumed turns; nothing changes without consent | Linux, CI | R1-2, R2-4 | S |

### Phase R5: the rest of the original list

Each is independent and small enough to schedule on its own. Order is by closeness to the
core loop.

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R5-1 | Quick-swipe between candidates (FR-060), buttons remain | UI test; Switch Control path unchanged | CI | P4-3 | S |
| R5-2 | Emotion markers as three explicit one-tap tones on the confirm card | Prompt tests; meaning guardrails unchanged | CI | P4-3 | S |
| R5-3 | Conversation continuity: the last two of the user's own turns as context (FR-042); never the partner's speech | Follow-up fixtures; off by default | CI | R2-4 | M |
| R5-4 | Keyword and pictogram taps as fragment input (FR-017) | E2E; symbol set licence recorded | CI, Human | P4-3 | L |
| R5-5 | es, de, it in the app (NFR-042) | Native review (H3) | CI, Human | P5-9 | M |
| R5-6 | Mood indicator, sketches, gestures, AR, care-team features | Owner decision 6 first; no work planned | Human | none | - |

## 9. Technical uncertainty

Not verified by this project. The first four decide whether the original idea works as the
owner describes it.

1. Recognition accuracy on the target users' speech, in either language, with any model
   named here. Nothing has been run.
2. Whether a turn end can be detected reliably for speakers with long pauses without making
   everyone else wait. The design gives the user the control because no detector is trusted.
3. Whether the app can tell the user's voice from a partner's. No tested method.
4. Whether a small on-device model keeps meaning when rephrasing recognized speech, which is
   noisier than typed text. The typed-fragment task itself has not met its threshold on a
   real model (retention is 78% on a scripted fake, `HANDOFF.md` item 7).
5. Latency: every figure in section 6 is a target.
6. Memory: recognizer and language model loaded together on 8 GB.
7. Echo cancellation with the system synthesizer; half-duplex is assumed instead.
8. Model facts in `04-on-device-ai.md` come from model cards. The existence, licence and
   behaviour of the pt-BR Parakeet artifact are unconfirmed (OQ-004, OQ-019).
9. The Apple speech API facts and the FluidAudio and Parakeet end-of-utterance facts in
   section 4.6 come from Apple's documentation index, forum posts and package READMEs found
   by web search on 2026-12-23. No page was read in full and nothing was run.
10. Whether hosted CI can run any of the models (P0-11 and P3-5 in `16` exist to answer it).
11. This document was written without building or running anything.

## 10. Changes to existing tickets and documents

Not applied by this commit; listed so they can be made as one change.

| File | Change |
|---|---|
| `tickets/V6-speech-stt.md` | T01: add the section 4.2 contracts and the single turn state before freezing. T05: build capture as a frame source; push-to-talk sits on top. T06: add the per-frame VAD interface; batch segmentation stays for long audio. T09: transcript review stays for push-to-talk; in listening mode the heard text is inline on the confirm card. T10: listening mode keeps audio in memory only. T12: add nothing; the listening suites are E2E-09 and E2E-10 |
| `tickets/` | New `V9-listen-confirm.md` (R1, R2) and `V10-listen-speak.md` (R3); R4 and R5 rows move from `POST-MVP-backlog.md` into `V11-atypical-speech.md` and the backlog. Rebuild `tickets.json` |
| `16-production-plan.md` | D20: say that V6 contracts are streaming-first. P4-5: depends on R1-1. New decision: release train of owner decision 1. Section 6: add owner decisions of section 11 here |
| `01-product-definition.md` | Vision and scope name the listening loop and its two levels. Principle 3 (user control) states the M2 rule. Add the job "say it without touching the screen each time" |
| `02-requirements.md` | New FR-101 hands-free listening with user-set endpointing; FR-102 one-tap confirm with speak-as-heard first; FR-103 automatic speaking behind the gate; FR-104 half-duplex; FR-105 listening stops out of foreground; FR-106 personal vocabulary by example; NFR-056 end-of-speech latency (section 6); NFR-057 zero wrong automatic utterances in the scripted safety set. FR-014 points to FR-101 |
| `03-system-architecture.md` | Section 4.2 states replaced by the turn state here; add `VocalisConversation` |
| `04-on-device-ai.md` | Section 3.3 audio pipeline; section 7 rule on running STT and LLM together, pending R0-4; add the rephrase intent to 4.3 |
| `05-data-privacy-security.md` | Open microphone, bystander audio, memory-only audio |
| `06-ux-accessibility.md` | Listening indicator, countdown, done and keep-going controls, Switch Control paths |
| `07-testing-validation.md`, `11-version-map.md` | E2E-09 and E2E-10 families; V9 to V11; gates H9 and H10 |
| `09-decisions-open-questions.md` | ADR-017 listening levels; ADR-018 half-duplex; open questions from section 9 |
| `14-human-gates.md` | H9 M1 device gate; H10 M2 safety review; R0-5 recordings under H8 |
| `13-repo-and-toolchain.md` | `VocalisConversation` in the Linux run; rephrase corpus |
| `index.html`, `translations.js` | Owned by the landing page work. Copy that describes listening should match section 3 and avoid a speed figure and any accuracy claim for atypical speech until R0 and R4 have numbers |

## 11. Owner decisions

Each has a recommendation. Decisions 1 to 4 block R0-1.

| # | Question | Recommendation | Alternatives |
|---|---|---|---|
| 1 | Is the listening loop part of 1.0? | Yes for M1 (listen and confirm), no for M2. M1 is the product the owner described and costs R1 and R2 on top of V6. M2 ships in the next release, once R0-6 and R3-5 pass | Keep 1.0 as planned (push-to-talk) and ship both later; or hold 1.0 until M2 is ready, which ties the release to the least certain items in section 9 |
| 2 | May the app ever speak without a tap? | Yes, as M2: opt-in, countdown on by default, every check of section 7. Until the partner-voice question is solved, only for turns the user opens | Never (M1 is the ceiling); or allow it with fewer checks, which this plan advises against |
| 3 | Which recognizer for listening? | Decide by R0-2. Default to the Parakeet artifacts already planned, one licence review and the same on every supported iPadOS. Add Apple's on-device recognizer as an option on iPadOS 26 only if it is clearly faster or more accurate | Apple's recognizer only, which needs no download but would raise the minimum iPadOS to 26 (the owner has said to keep the current minimum); or Parakeet only |
| 4 | Recordings from real users (R0-5)? | Yes, before R2: a small consented set from people the owner can reach, stored outside the repository, with the consent text reviewed. Without it nothing about atypical speech can be claimed or improved | Use public research corpora only (English, licence limits, none for pt-BR known); or defer to the H8 pilot, which leaves R4 and M2 unmeasured until after launch |
| 5 | Default end-of-turn preset? | Standard (1.2 s), chosen in first run with a short try-it step | Patient by default, safer for the target users and slower for others; Manual by default |
| 6 | Original items with no plan: mood indicator, sketches, gestures, AR, care-team dashboard, EMR, cloud sync | Drop mood indicator, AR, EMR and cloud sync from the product and from public copy. Keep care-team sharing and pictograms where they are (P2). Sketches and gestures: drop unless a user need appears in the pilot | Reinstate any of them as a planned phase after R4 |
| 7 | Push-to-talk after listening exists? | Keep it as the fallback and as the mode for noisy places | Remove it to simplify the screen |
| 8 | Whispered speech as a supported condition? | Only if R0-5 and R4-1 show usable accuracy | Promise it now; drop it |
| 9 | A safeguarding or speech and language reviewer for M2 (H10) | Required before M2 reaches any tester. The same person `16` section 6 item 9 asks for | Owner review only |

## 12. Order against the production plan

- Can start now, on Linux, with no owner input: R1-1, R1-2, R1-3, and the document changes
  of section 10. R1-1 should land before P4-5 so V6 is not built twice.
- After the guardrail fixes (P1-1, P1-2) and the contract revision (P3-1): R1-4, R1-5, R1-6,
  R1-7.
- Needs the owner: R0-1, R0-5, and H1 and H2 for every device and model step.
- R2 follows the model manager (P4-4) and shares its capture, VAD and adapter work with V6
  (P4-5). Done together they are one piece of work with two entry points.
- R3 does not start until R2-7 and P3-10 are signed.
- Critical path to M1: P1-1, P1-2, P3-1, R1, H1, H2, P3-4, P4-4, R0-2, R0-4, R2.
- Nothing here changes Beta A (no model). Beta B gains nothing from this document. M1 is a
  third beta before 1.0 if decision 1 is yes.

## Owner decisions taken (2026-12-23)

These supersede any conflicting recommendation above. Sections and steps above are not yet rewritten to match.

1. **All three conversation modes are in scope:**
   - **Choose:** talk, see options, tap one to speak it.
   - **Quick:** talk, and the recommended option is selected and spoken automatically, guided by the
     user's history, preferences and system prompts.
   - **Live:** the app listens in real time, rephrases, and speaks as soon as the user stops speaking.
