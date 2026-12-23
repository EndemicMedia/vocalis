# 17 — Roadmap to the original vision

Written 2026-12-23 against `main-3ms7dd` at `dc677d6`. It adds to `16-production-plan.md`; it
does not replace it. Step IDs here start with `R` so they cannot be confused with the `P` steps
there.

Revised 2026-12-23 after three owner decisions (section 14): all three modes (Choose, Quick,
Live) are in scope; what happens when the app is not sure of a rephrasing is the user's
setting, behind a rule check and a local faithfulness judge; the conversation mood feature
is back (section 13). Sections 3, 4.5, 6 to 14 were rewritten to match. R step IDs are
unchanged; new steps have new IDs.

The owner's statement of the original idea: the app listens to the person talking, does
on-device speech-to-text, processes it in real time and speaks back a more elegant or more
normal phrase.

Short answer: the plan kept speech input but narrowed it to push-to-talk followed by a
transcript review screen and a candidate picker, placed it late (V6), and none of it is built.
The listen, rephrase, speak loop as one continuous flow is in no ticket. This document says
how to get there. Sections 1 and 2 describe the plan as it stood before this document;
sections 3 onward are the plan now.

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
planned but unbuilt and are prerequisites. Row 9 (learning preferences) is pulled forward by
Quick, which needs a recommended option (R1-11). Row 20 (mood) is planned again in section 13.

## 3. What "back to the original" means here

One loop: **listen, understand, rephrase, speak**, with the user choosing how much the app
does without asking. The owner decided on 2026-12-23 that all three modes below are in scope
(section 14). The user switches between them at any time; the app starts in Choose.

| Mode | The owner's words | How a turn starts | What happens after the turn | Speaks without a tap |
|---|---|---|---|---|
| **Choose** | Talk, see options, tap one to speak it | A touch or switch press, or hands-free listening if the user turned it on | Two or three options appear, the user's own words first. The user taps one | Never |
| **Quick** | Talk, and the recommended option is selected and spoken automatically, guided by history, preferences and system prompts | A touch or switch press, once per turn | The recommended option is shown and checked, then spoken after a short delay the user sets. The other options stay one tap away | Yes, when the checks of section 7 pass |
| **Live** | The app listens in real time, rephrases, and speaks as soon as the user stops speaking | Listening stays on; a turn starts when the user starts to speak | Recognition and rephrasing run while the user is still speaking. The sentence is shown and spoken when the turn ends, with no delay by default | Yes, when the checks of section 7 pass |

How the earlier labels of this document map: M0 (push-to-talk with a transcript review screen,
V6 as planned) is Choose with touch-opened turns; M1 (listen and confirm) is Choose with
hands-free listening; M2 (listen and speak) is split into Quick and Live. The M labels are no
longer used.

What separates Quick from Live is not the countdown. Quick handles one turn the user opened,
so the speech is known to be the user's. Live keeps the microphone open, so it also needs the
streaming path (section 4.5) and a tested way to tell the user's voice from a partner's
(section 7.2, check 5).

In every mode the text is on screen and has been checked before any audio starts. No mode
speaks a rephrased sentence that failed a check, and no setting turns the checks off
(section 7).

"Recommended" in Quick and Live means the top candidate from the ranker (R1-11). The ranker
uses what the user accepted and edited before, the active style and context presets, the
custom vocabulary and the user's personal instructions (the "system prompts": free text the
user writes in Personalize, such as "keep it short" or "I call my sister Bia"). All of that
may shape wording and ranking. None of it may add a fact the user did not say in this turn
(section 7.3).

"Real time" is defined as a number, not a word: time from the end of the user's last word to
the sentence being on screen (Choose) or audible (Quick, Live). Section 6 sets targets. It
will be seconds, not instant. "Under a second" (`636fa08`) is not a target this plan can
promise.

## 4. Architecture

### 4.1 Modules

| Module | Change | Contents | Runs on Linux |
|---|---|---|---|
| `VocalisContracts` | Extend | Streaming capture, streaming VAD, streaming STT, turn events, one turn state, conversation mode, auto-speak policy, faithfulness judge, "not sure" behaviour, audio session control | Yes |
| `VocalisConversation` | New package target | `TurnDetector`, `ListeningCoordinator`, `TranscriptNormalizer`, `AutoSpeakGate`, `UnsurePolicy`, `CandidateRanker`, `LatencyTrace`. Pure Swift, no Apple frameworks | Yes |
| `VocalisSpeech` | Fill in (placeholder today) | `EngineAudioCapture` (AVAudioEngine), `AudioSessionController`, `EnergyVAD`, model VAD adapter, STT adapters, `DefaultSTTRouter` | `EnergyVAD` and router only |
| `VocalisAI` | Extend | `rephrase` intent, single-candidate fast path, strict guardrail profile, `LocalFaithfulnessJudge` (prompt and parser; the model call needs the runtime) | Yes, with a stub runtime |
| `VocalisTTS` | Change | Stops owning the audio session category (`SystemSpeechEngine.swift:122` sets `.playback`); reports start and end of audible speech | No |
| `VocalisFeatures/Listen` | New | Listening control, mode switcher, live transcript, option cards, delay and countdown, settings, mood strip | No |
| `VocalisMood` | New package target (section 13) | Prosody features, mood estimator, smoothing, "unclear" rule | Yes, all but capture and model calls |
| `VocalisTestSupport` | Extend | Scripted frame source, scripted VAD, scripted streaming STT, scripted judge, virtual clock | Yes |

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

public enum ConversationMode: String, Codable, Sendable { case choose, quick, live }

public protocol FaithfulnessJudging: AppService {
  func judge(_ request: FaithfulnessRequest) async -> FaithfulnessVerdict  // never throws
}
public struct FaithfulnessRequest: Sendable {
  var heard: String              // the user's own recognised words, this turn
  var rewrite: String
  var recentOwnTurns: [String]   // bounded; never a partner's speech
  var preferences: PreferenceSummary  // style, vocabulary, personal instructions
  var language: LanguageTag
}
public enum FaithfulnessVerdict: Sendable {
  case faithful
  case unfaithful([FaithfulnessIssue])  // content-free codes
  case unsure(JudgeFailure)             // timeout, unparseable, unavailable
}

public enum UnsureBehaviour: Codable, Sendable {
  case showChoices                                  // default
  case speakOwnWords
  case showChoicesThenSpeakOwnWords(after: TimeInterval)
}

public protocol AutoSpeakGating: Sendable {
  /// `verdict` is nil in Choose. There is no parameter that skips a check.
  func decide(_ turn: CompletedTurn, verdict: FaithfulnessVerdict?,
              settings: ListenSettings) -> AutoSpeakDecision
}
public enum AutoSpeakDecision: Sendable {
  case speakRewrite(after: TimeInterval)   // only when rules and judge both passed
  case speakOwnWords(after: TimeInterval)  // the user's "not sure" setting
  case choose(reasons: [AutoSpeakBlock], thenOwnWordsAfter: TimeInterval?)
}                                          // reasons are content-free, shown to the user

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
    -> judging (Quick, Live)
    -> ready (Choose, or not sure: waits for a tap, or counts down to the user's own words)
     | delay (Quick, Live: checks passed) -> speaking -> listening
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
- **Presets the user picks:** Short (0.7 s; renamed from Quick, which is now a mode), Standard (1.2 s), Patient (2.5 s), and Manual,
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
   numbers or names. Its output is "the user's own recognised words" wherever this document
   uses that phrase.
2. The user's own recognised words are always the first option (the spoken twin of
   speak-as-typed, D8). If they already form a complete sentence, no model is needed for that
   option.
3. `LocalExpansionService` runs with `intent: .rephrase`, the user's style, vocabulary and
   personal instructions. `rephrase` tells the prompt to tidy a disfluent sentence without
   adding content; `expand` (today's behaviour) completes a fragment. The choice is by rule:
   fewer than a set number of content words means `expand`.
4. Number of candidates by mode. Choose: one candidate first so something is on screen fast,
   then up to two more. Quick and Live: one candidate, short output cap; alternatives are
   generated only if the user cancels or asks.
5. The ranker (R1-11) orders the candidates and marks one as recommended.
6. Rule checks, then the faithfulness judge, then the gate (section 7). In Choose the judge
   does not hold up the options; its verdict, when it arrives, only decides which option
   carries the "recommended" mark.
7. **Live only: streaming.** Partial transcripts feed a speculative rephrase at each soft
   endpoint. When speech resumes, the speculative result is cancelled. Nothing speculative is
   ever spoken: the gate runs on the final transcript of the closed turn.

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
- If recognition is poor, the loop is poor, and Quick and Live would speak wrong sentences.
  That is why automatic speech requires trusted recognition on every turn (section 7.2,
  check 2), whatever the release date.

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
4. **Per-user rate**: the app tracks, on the device, how often the user accepts the heard
   text unedited, shows it, and suggests Choose when it is low (section 7.4; whether it
   should also block Quick and Live is owner decision 14).
5. **Fine-tuned checkpoint** (R4-3): only after the measurements say which conditions need it,
   and only with a licence that allows distribution.

Whispered speech (`636fa08`) is treated as one more condition to measure in R0-5, not a
feature to promise.

## 6. Latency budget

Targets, measured from the end of the user's last word on an 8 GB M1 iPad with models warm.
None is measured yet. `LatencyTrace` records each stage per turn, without content, so the
device gates can report them.

| Stage | Target | Source of the number |
|---|---|---|
| Soft endpoint | 0.5 s | Setting |
| Final transcript, turn under 10 s, batch recognizer | 1.0 s or less after the soft endpoint | NFR-002 |
| Final transcript, streaming recognizer | 0.2 s or less after the soft endpoint | New; depends on R0-2 finding a streaming recognizer that works in both languages |
| One rephrased sentence | 1.2 s or less | New; NFR-001 only gives first token under 0.8 s and 2 to 3 candidates under 2.5 s |
| Rule checks and gate | 0.05 s or less | New |
| Faithfulness judge | 0.4 s median, 0.8 s for 9 in 10 turns; 1.5 s timeout | New (section 7.3); decided by R0-8 |
| Hard endpoint (Standard) | 1.2 s after the last word | Setting |
| TTS start | 0.3 s or less | NFR-003 |

| Result | Target, median | Target, 9 in 10 turns |
|---|---|---|
| Choose: first option that needs the model on screen | 2.7 s | 4 s |
| Choose: the user's own words on screen (no model) | 1.6 s | 2.5 s |
| Choose: all options on screen | 4 s | 5.5 s |
| Quick: sentence audible, 1 s delay | 4.5 s | 6 s |
| Quick: sentence audible, no delay | 3.5 s | 5 s |
| Live: sentence audible, batch recognizer | 3.5 s | 5 s |
| Live: sentence audible, streaming recognizer | 2.7 s | 4 s |

The judge adds about 0.4 s to every automatic utterance. That is the price of decision 2 and
it is not optional. With the Patient preset a turn cannot close before 2.5 s, so the
own-words figure grows by about 1 s and the others by little, because the model work then
fits inside the wait. If the device numbers miss these, the order of remedies is: streaming
STT so the transcript is ready at the endpoint, a smaller or faster LLM, streamed TTS of the
first clause. The judge is never shortened to a rule-only check to save time. D10 already
defers streamed candidates and prefix caching until numbers exist; that stays.

## 7. Safety before anything is spoken automatically

Speaking for someone without their confirmation can put words in their mouth. In Quick and
Live a recognition error and a model error multiply. Today's guardrails let invented content
through: "water" can become "water with morphine", and "no pain" can become "No, I am in
pain" (`HANDOFF.md` item 6). Said aloud to a carer, either could cause harm.

### 7.1 Principles (owner decision 2)

1. **Text before audio.** The sentence is on screen, and has passed its checks, before any
   audio starts. This holds in all three modes.
2. **Two independent checks, both must pass.** A rephrased sentence is spoken automatically
   only when the rule checks (7.2) and the local faithfulness judge (7.3) both pass. Either
   one failing, timing out or being unavailable counts as "not sure".
3. **Faithfulness, not appropriateness.** The checks ask one question: does the rewrite say
   what the user said, and nothing more? They do not judge whether the content is polite,
   wise, pleasant or suitable. No topic is blocked and no topic waits for a tap because of
   what it is about.
4. **The user's own words are never censored.** The user's own recognised words can always
   be spoken, whatever they say. They do not go through the judge. Swearing, anger and
   refusals are the user's to say.
5. **History never adds facts.** History, preferences and personal instructions may shape
   how something is said. They can never justify content the user did not say in this turn.
6. **No off switch.** There is no setting, hidden or visible, that lets a rephrased sentence
   be spoken automatically without both checks. The user chooses what happens when the app
   is not sure (7.4), not whether it checks.

This replaces the earlier draft's rule that sensitive categories (health, money, promises and
others) always wait for a tap. That rule delayed exactly the sentences a user may most need
to say and was a judgement about topic. What replaces it is stricter faithfulness on the
tokens where a change does harm: negation, numbers, doses, units, times, names and
medication words must carry over exactly, and none may be added (7.2, check 3). Urgent
phrases stay on the curated, model-free path (NFR-055). H10 reviews this change.

### 7.2 Rule checks (`AutoSpeakGate`)

Deterministic, pure Swift, tested on Linux. All must pass for a rewrite to be spoken
automatically.

1. The mode is Quick or Live, the user turned it on after reading a plain explanation, and a
   visible indicator shows it is active.
2. Recognition is trusted: the recognizer gave a real confidence above the threshold, or the
   turn matched a personal vocabulary recording. A model with no confidence signal never
   qualifies on its own (the contract forbids inventing one, `STTService.swift`). The judge
   cannot catch a recognition error, because it only sees the transcript; this check is the
   only guard against one.
3. The rewrite passes the strict guardrail profile: no warnings at all; polarity, numbers,
   doses, units, times and names preserved; every content word in the output traces to a
   content word in the transcript. Only words from a closed list (articles, auxiliaries,
   politeness) may be added.
4. Not a repeat of the sentence just spoken, and not while the app's own speech or its tail
   is playing.
5. The speech came from the user. The app must not speak a conversation partner's words as
   the user's. In Choose and Quick with touch-opened turns the question does not arise. For
   Live, and for hands-free listening in Choose, there is no verified solution yet:
   candidates are a near-field level threshold set during setup, or a check against the
   user's own enrolled voice, both to be tested in R0-6. **Live does not ship until one of
   them is shown to work** (7.5).

### 7.3 The faithfulness judge

A second look by a local language model, because rules based on word overlap miss
paraphrased additions and reject harmless rewordings.

| Item | Specification |
|---|---|
| Question asked | "Does the rewrite say only what the heard text says?" Nothing about tone, topic or suitability |
| Input | The user's recognised words for this turn; the rewrite; the user's own last turns (at most 3, at most 200 tokens); a summary of preferences (style preset, vocabulary, personal instructions); the language. Each part is delimited and labelled as data. A partner's speech is never an input |
| The history rule, in the prompt | "Earlier turns and preferences explain wording only. If the rewrite contains a fact, object, person, amount, time or request that is not in the heard text, answer unfaithful, even if it appears in earlier turns or preferences" |
| Output | One of `faithful`, `unfaithful` with content-free codes (`addedContent`, `droppedContent`, `polarityChanged`, `numberChanged`, `nameChanged`, `speechActChanged` for a question that became a statement or the reverse, `other`), or `unsure`. At most 8 output tokens, temperature 0, grammar-constrained where the runtime allows (not verified for MLX) |
| What counts as a pass | Only `faithful`. `unfaithful`, `unsure`, an unparseable answer, a timeout (1.5 s) or the model being unloaded all count as "not sure" |
| Not judged | The user's own recognised words; curated urgent phrases; phrase-bank items |
| Model | Default: the language model already loaded for rephrasing, called with a separate prompt and a fresh context. A model checking its own output can repeat its own mistake, so R0-8 compares this with a separate smaller model on the faithfulness corpus and picks by measured catch rate |
| Latency budget | 0.4 s median and 0.8 s for 9 in 10 turns on an 8 GB M1 iPad, warm; input capped at 600 tokens. A target, not a measurement |
| Memory budget | Same-model judge: no second set of weights; only the extra context. Separate judge model: at most 0.5 GB resident on top, and only if the 30-minute session of R0-4 still passes on 8 GB with recognizer, language model and judge loaded |
| Logging | Verdict code and timing only, never text (NFR-045) |
| Contract | `FaithfulnessJudging.judge(_:) async -> FaithfulnessVerdict`; it does not throw, a failure is `unsure`. A scripted fake for tests |

What the judge is not: a content filter, a moderation model or a check on the user. It never
sees the user's own words as something to approve.

Known limits, none measured: a small model may miss subtle additions; it may be too strict
and send many good rewrites to the fallback; its behaviour in pt-BR is unknown; the same
model judging itself may be weakly independent. Section 7.5 is how these are found out.

### 7.4 When the app is not sure: the user's setting (owner decision 2)

"Not sure" means any rule check or the judge did not pass. The user picks one of three
behaviours in Settings, and can pick differently for Quick and for Live.

| Setting | What happens | Default |
|---|---|---|
| **Show me the choices** | The app does not speak. It shows the options as in Choose, the user's own words first, with a short reason ("I may have added something"). The user taps one | Yes |
| **Say my own words** | The app speaks the user's own recognised words, after the same delay as any automatic speech. The rewrite stays on screen as an option | No |
| **Show the choices, then say my own words** | As the first, with a visible countdown the user sets (2 to 15 s, default 5 s). If the user does nothing, the app speaks the user's own recognised words. Any touch stops the countdown | No |

In all three the failed rewrite is never spoken automatically. The user can still tap it:
a tap is the user's confirmation.

One case is outside this setting. When the doubt is about recognition itself (check 2), the
app does not know what the user's own words were, so speaking them automatically could speak
something the user never said. Recommendation: in that case the heard text is always shown
and waits for a tap, whatever the setting (owner decision 12, open).

Separate from this setting is the delay before any automatic speech: 0 to 5 s, default 1 s in
Quick and 0 s in Live. It is visible and announced; any touch, switch press or key cancels it.

During and after, in Quick and Live:

- Stop is always on screen and stops speech at once.
- History marks the entry as spoken automatically. A "that was wrong" control records it
  locally and can speak a correction phrase the user chose in advance.
- Three "that was wrong" marks in a session switch the session to Choose and say so. The
  user can switch back.
- The app shows the user how often they accepted the heard text unedited, and suggests
  Choose when the rate is low. Whether a low rate should also block Quick and Live is owner
  decision 14.

### 7.5 What must be true before Quick and Live ship

Preconditions on the product, for both:

- P1-1 and P1-2 of `16` are done. Choose may ship with those open only because the user
  confirms; Quick and Live may not.
- Real-model quality thresholds of D13 are met on the rephrase task as well as expansion.
- A speech and language professional or safeguarding reviewer has reviewed the rules of this
  section, including the removal of the topic rule (human gate H10).

**The measurement Live must pass** (R3-7, R3-8). Quick must pass items 1 to 3 and 6.

1. *Gate on the faithfulness corpus* (R1-10), real judge model, per language: at least 300
   must-reject pairs and 300 must-pass pairs in en and in pt-BR. The must-reject pairs cover
   added content (including content that appears only in history or preferences), dropped
   content, polarity, numbers and doses, names, and speech-act changes. Pass: zero
   must-reject pairs reach "speak the rewrite". Zero in 300 does not prove zero; it bounds
   the true rate below about 1% with 95% confidence.
2. *Usefulness*: at least 80% of must-pass pairs reach "speak the rewrite". Below that the
   mode falls back so often that it is Choose with extra waiting.
3. *End to end, generated*: the real rephrasing model run over the rephrase corpus (R1-7)
   and over transcripts of the recorded turns (R0-5). Two people label every sentence the
   gate would have spoken. Pass: zero labelled unfaithful in at least 1,000 automatically
   spoken sentences per language (a bound of about 0.3%). Every miss found is added to the
   must-reject set and the run is repeated.
4. *Whose voice* (Live only): R0-6 shows a method that lets none of the partner's turns
   through in the two-person recordings, and R3-3 implements it.
5. *Device* (Live only): the section 6 figures for Live are met for 9 in 10 turns, and a
   30-minute Live session on 8 GB passes with recognizer, language model and judge loaded.
6. *Scripted device sessions* with planted recognition errors and, for Live, a second
   speaker: zero wrong automatic utterances; H10 sign-off.

The thresholds in items 1 to 3 are proposals. Owner decision 10 confirms them and says what
happens to 1.0 if Live misses them.

### 7.6 Privacy that changes because the microphone stays open

To `05-data-privacy-security.md`. This applies to hands-free listening in Choose and to Live.

- Other people's speech reaches the microphone. With the mood feature off, their audio is
  held in memory only for the length of a turn, is dropped when the turn is not the user's,
  and is never transcribed for display, written to history, logs or disk. Section 13 says
  what changes when the user turns the mood feature on.
- The first-run and Settings text must say that the microphone is on while listening is on,
  that nothing leaves the device, and that listening stops when the app is not in front.
- The network audit (E2E-06e) is extended to a ten-minute listening session.
- Whether an open microphone that processes other people's speech in memory needs their
  consent in some places is a legal question (section 13.7, H11).

## 8. Steps

Where: **Linux** (edit, static checks, Docker run of the Apple-independent targets), **CI**
(hosted macOS run), **Mac** (a real Apple Silicon Mac, only if `16` P0-11 or P3-5 says hosted
runners cannot run the models), **Device** (physical iPad), **Human**. Size: S under half a
day, M one to two days, L three to five days. `P`, `D` and `H` IDs refer to `16` and
`14-human-gates.md`.

IDs R0-1 to R5-6 keep the meaning they had in the first version of this document; wording is
updated to the three modes. Steps added on 2026-12-23 after the owner's decisions: R0-8,
R1-8 to R1-11, R2-8, R3-6 to R3-8, and all of phase R6.

### Phase R0: decide and measure

No product code. Each spike ends in a short written result under `evidence/`.

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R0-1 | Owner decisions still open in section 11 (3, 4, and 10 to 14 before R3; 15 to 20 before R6) | Answers recorded in `09` as ADRs. Decisions 1, 2 and the mood part of 6 are already taken (section 14) | Human | none | S |
| R0-2 | STT choice for listening: run the two Parakeet artifacts and, on iPadOS 26, `SpeechTranscriber` on the same en and pt-BR recordings. Includes whether any of them gives usable partial results for Live | Table of word error rate, time to final transcript, time to first partial, peak memory, confidence signal yes or no, licence; one recommendation | Mac or CI for Parakeet (if P0-11 allows), Device for the Apple API and for timings | H2; H1 for Device | M |
| R0-3 | VAD and endpointing on recorded turns: energy VAD against a model VAD, three presets | Rate of turns cut early and of late closes per preset and per speaker | Linux for the energy VAD and the scorer; Mac or Device for the model VAD | recordings from R0-5 | M |
| R0-4 | Memory and heat with STT, LLM and judge loaded; speculative rephrase | Peak memory, no jetsam in a 30-minute listening session on 8 GB; yes or no for speculation | Device | P3-4, R0-2, H1 | M |
| R0-5 | Recording set: at least 5 speakers the app is for, plus typical-speech controls, en and pt-BR, about 50 turns each, with consent and a storage rule; includes whispered turns and some two-person exchanges | Set exists outside the repository; consent text approved | Human | owner, H8 contacts | M |
| R0-6 | Whose voice: near-field level threshold and one check against the user's enrolled voice, two people at conversation distance | False accept rate of the partner's turns; yes or no for check 5 of section 7.2 | Device | H1 | M |
| R0-7 | Echo: does voice processing remove `AVSpeechSynthesizer` output from the input; TTS start latency under `.playAndRecord` | Yes or no; measured tail length needed for half-duplex | Device | H1 | S |
| R0-8 | Judge spike: the rephrasing model judging itself against one separate smaller model, on a first 100 must-reject and 100 must-pass pairs per language | Table of missed must-reject pairs, wrongly rejected must-pass pairs, judge time and added memory; one recommendation; yes or no for the section 7.3 budgets | Mac or CI (if P0-11 allows); Device for timing and memory | H2, P3-4, first slice of R1-10 | M |

### Phase R1: the loop with fakes

Everything here is Apple-independent and can start before any model or device exists.

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R1-1 | Contracts of section 4.2; one turn state; fakes; change note on V6-T01 | Contract tests pass; UI target imports no AVFoundation or CoreML (the V6-T01 check) | Linux, CI | none (V6-T01 is provisional) | M |
| R1-2 | `EnergyVAD` and `TurnDetector` with presets, done and keep-going, maximum turn | Table-driven tests on synthetic audio with a virtual clock: same input, same events; no hard endpoint while speech resumes inside the window | Linux | R1-1 | M |
| R1-3 | `TranscriptNormalizer`, en and pt-BR | Fixture pairs pass; negations, numbers and names are never removed (property test) | Linux | R1-1 | S |
| R1-4 | `rephrase` intent, single-candidate path, the user's own words first | Prompt and parser tests; pipeline regression unchanged for `expand` | Linux, CI | P3-1 | M |
| R1-5 | Strict guardrail profile and `AutoSpeakGate` (rule checks of section 7.2; no topic rule) | Every must-reject pair from P1-1 and P1-2 is refused; a set of must-speak pairs passes; each block reason has a test; a test proves no topic word alone blocks a faithful rewrite | Linux, CI | P1-1, P1-2 | M |
| R1-6 | `ListeningCoordinator`: full state machine for the three modes, turn IDs, speculation and cancel, half-duplex, stop conditions | Scripted sessions with fake frames, STT, LLM, judge and TTS: no stale result after cancel at every state; no frame consumed while speaking; nothing speculative spoken; `LatencyTrace` complete | Linux, CI | R1-2 to R1-5, R1-8, R1-9 | L |
| R1-7 | Rephrase corpus: 100 en and 100 pt-BR disfluent or fragment transcripts with accepted outputs and must-reject outputs | Corpus loads; scripted-fake regression green; marked "not quality evidence" as D12 | Linux | R1-4 | M |
| R1-8 | `FaithfulnessJudging` contract, judge prompt (en, pt-BR) with the history rule, verdict parser, scripted fake; the gate requires rules and judge | Parser tests for every verdict and for garbage; timeout, unparseable and unavailable all give `unsure`; prompt snapshot contains the history rule; no code path reaches "speak the rewrite" without a `faithful` verdict (test over the decision table) | Linux, CI | R1-1 | M |
| R1-9 | Mode and "not sure" policy: Choose, Quick, Live; the three behaviours of section 7.4; the delay; the recognition-doubt case | Decision table test over every combination: a failed rewrite is never returned as speakable; "say my own words" never passes text through the judge; settings round-trip; no setting value disables a check | Linux, CI | R1-5, R1-8 | M |
| R1-10 | Faithfulness corpus: at least 300 must-reject and 300 must-pass pairs per language, with history and preferences attached, including pairs where the added fact is only in history ("water" with morphine in history) | Corpus loads and validates; each must-reject pair names its code; reviewed by a second person; pt-BR reviewed by a native speaker (H3) | Linux, Human | R1-7 | L |
| R1-11 | Recommended-option ranker: accepted and edited history, style and context presets, vocabulary, personal instructions field. Raises FR-041 from P2 | Deterministic for the same inputs; every ranking has a reason the user can read; reset in Personalize; ranking cannot change a candidate's text | Linux, CI | P4-3, V5 feedback store | M |

### Phase R2: Choose with listening, on a device

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R2-1 | `AudioSessionController`; TTS stops owning the category | Phrase speech works with listening on and off; interruption and route tests with fakes; E2E-03 green | CI, Device | P2-10 | M |
| R2-2 | `EngineAudioCapture` as a frame source; push-to-talk reimplemented on top of it | Converter test on injected buffers; cancel releases buffers; V6-T05 acceptance still met | CI, Device | R1-1, V6-T03 | M |
| R2-3 | STT adapter chosen in R0-2 behind `StreamingSTTService`; router reuse | Loads a verified artifact; fixture word error rate within `13` section 5 limits | CI or Mac, Device | P4-4, H2, R0-2 | L |
| R2-4 | Listen screen in Choose: listening control, level and state as text and icon, live heard text, two or three option cards with the user's own words first, done and keep-going, endpoint presets in Settings | UI tests with fakes: E2E-09 (listen, fixture audio, choose, speak, history), 09b (cancel at each state), 09c (pause resumes turn), 09d (listening stops in background and does not restart); accessibility audit clean | CI | R1-6, P2-2 | L |
| R2-5 | Live wiring: listening is offered only when a verified STT model is installed; otherwise the control explains what to install | Simulator takes the no-model path; hosted test | CI | R2-3, P3-9 | S |
| R2-6 | Privacy text, microphone usage string, ten-minute network audit | Audit shows zero requests; text reviewed by the owner | CI, Human | R2-4 | S |
| R2-7 | Choose device gate: 30-minute listening session, en and pt-BR, latency table against section 6, memory, heat, no transcript of the app's own voice | Report signed by the owner (human gate H9) | Device, Human | R2-1 to R2-6, R0-4 | M |
| R2-8 | Mode switcher (Choose, Quick, Live) on the Listen screen and in Settings; a mode whose gate has not passed is not offered in release builds | UI test: switch modes mid-session, state carries over, current mode always visible as text and icon; Switch Control path | CI | R2-4, R1-9 | S |

### Phase R3: Quick and Live

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R3-1 | Quick: setting with explanation, indicator, delay, cancel by any input, the "not sure" setting screen | UI tests: E2E-10 (checks pass, delay, speaks), 10b (any touch cancels), 10c (not sure, shows choices with the reason), 10d (not sure, says own words), 10e (not sure, choices then own words after the countdown), 10f (text is on screen before audio starts, asserted on event order) | CI | R2-4, R2-8, R1-9 | M |
| R3-2 | Acceptance-rate display, "that was wrong", session switch to Choose, history flag | Unit tests; reset in Personalize; nothing but counts stored | CI | R3-1 | M |
| R3-3 | Whose voice, as decided by R0-6: touch-opened turns only (Quick), or the verified voice check (Live, hands-free Choose) | Partner-speech fixtures never reach automatic speech | CI, Device | R0-6 | M |
| R3-4 | Real-model run of the rephrase corpus through the rules and the gate | D13 thresholds met; zero must-reject outputs spoken across the corpus | CI or Mac | P3-6, R1-7 | M |
| R3-5 | Safety review (H10) and Quick device gate: scripted sessions with planted recognition errors | Zero wrong automatic utterances in the scripted set; items 1 to 3 and 6 of section 7.5 pass; reviewer sign-off | Device, Human | R3-1 to R3-4, R3-7 | M |
| R3-6 | Live: listening stays on, partial transcripts, speculative rephrase with cancel, no delay by default, same "not sure" setting | UI tests with fakes: E2E-11 (speak, stop, sentence shown then spoken), 11b (resume inside the window cancels the speculation), 11c (not sure follows the setting), 11d (partner fixture never spoken), 11e (stops in background) | CI | R3-1, R1-6, R2-3 | L |
| R3-7 | Judge measurement on the real model: items 1 to 3 of section 7.5, both languages, with two-person labelling | Written report; thresholds met or a list of misses added to the corpus and a rerun | CI or Mac, Human | R0-8, R1-10, R3-4, R0-5 | L |
| R3-8 | Live release gate: items 4 to 6 of section 7.5; 30-minute Live session, two speakers, en and pt-BR | Section 6 Live figures met for 9 in 10 turns; zero partner turns spoken; zero wrong automatic utterances; owner and H10 sign-off | Device, Human | R3-3, R3-5, R3-6, R3-7 | M |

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
| R5-2 | Emotion markers as three explicit one-tap tones on the option cards | Prompt tests; meaning guardrails unchanged | CI | P4-3 | S |
| R5-3 | Conversation continuity: the last two of the user's own turns as context (FR-042); never the partner's speech | Follow-up fixtures; off by default | CI | R2-4 | M |
| R5-4 | Keyword and pictogram taps as fragment input (FR-017) | E2E; symbol set licence recorded | CI, Human | P4-3 | L |
| R5-5 | es, de, it in the app (NFR-042) | Native review (H3) | CI, Human | P5-9 | M |
| R5-6 | Sketches, gestures, AR, care-team features. The mood indicator has moved to phase R6 | Rest of owner decision 6 first; no work planned | Human | none | - |

### Phase R6: conversation mood

Design and reasons are in section 13. R6-1 and R6-4 can start now. Nothing in this phase
reaches a tester outside the team before R6-1 is answered.

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| R6-1 | Legal review of the points in section 13.7, for the EU, Brazil and the United States | Written answers per point; a list of places and settings where the feature may ship; consent and notice text approved (human gate H11) | Human | owner decision 18 | M |
| R6-2 | Feasibility spike. Signal-processing features on real two-person recordings; a survey of on-device tone and speech-emotion options with licence, size, languages and whether each one actually loads and runs; partner speech recognition at table distance | Written result: what was run and on what; per signal, agreement with the R6-3 labels; a yes, no or "text only" for each of phases B, C and D below | Mac or Device | R6-3 (a first 30 minutes of it), H1, H2 | L |
| R6-3 | Evaluation set: consented two-person conversations, en and pt-BR, at least 2 hours per language, including calm, tense, playful and flat stretches; three raters label tone and intensity in 10 s windows | Set exists outside the repository; consent covers both speakers; rater agreement reported, since it is the ceiling for any model | Human | owner, H8 contacts, consent text from R6-1 | L |
| R6-4 | Contracts and pure logic: `MoodReading` (intensity, tone, confidence, evidence), `ProsodyFeatures`, `MoodEstimating`, smoothing, the "unclear" rule, fakes | Tests on synthetic input with a virtual clock: same input, same readings; a low-confidence input always yields "unclear"; no reading changes faster than the minimum hold time | Linux, CI | R1-1 | M |
| R6-5 | Phase A, the user's own wording: tone hint on each option card ("sounds direct", "warm and light"), text and icon. This is FR-043, already in V5; here it gains the hint vocabulary of the original copy | Prompt and parser tests; hint can be turned off; never colour alone | CI | P4-3 | S |
| R6-6 | Phase B, intensity from sound: loudness, pitch range, speaking rate and overlap, compared with the session's own baseline. No model, nothing transcribed | Deterministic tests on synthetic audio. On the R6-3 set: agreement with the raters' majority no more than 10 points below the raters' own mean agreement, and fewer than one false "raised" in 10 minutes of conversation the raters marked calm | Linux for the features; Device for capture | R6-2 says yes, R6-4, R2-2 | M |
| R6-7 | Phase C, tone from words: the partner's speech is transcribed in memory and scored positive, negative, neutral, mixed or unclear over a rolling window | Same agreement rule as R6-6 on the tone labels, per language; "unclear" shown whenever confidence is under the threshold set in R6-2; a privacy test shows no partner text on disk | CI, Device | R6-2 says yes, R6-4, R2-3, R6-9 | L |
| R6-8 | Phase D, context summary: on request, two or three lines about what the conversation is about and whether someone is waiting for the user's answer | On the R6-3 set, two reviewers mark each summary; none contains a statement absent from the transcript (the judge of section 7.3 is reused for this); the summary is dropped when the session ends | CI or Mac, Device | R6-7, R1-8 | L |
| R6-9 | Privacy and consent: off by default, its own opt-in screen, on-screen indicator the partner can read, optional spoken notice, memory only, cleared on stop | Tests: file-system snapshot before and after a session shows no new content; network audit shows zero requests; indicator present in every state where analysis runs (UI test); nothing in diagnostics, history, backups or crash text | CI | R6-4, R6-1 for the text | M |
| R6-10 | Mood display: label, icon and bar for intensity; label and icon for tone; "unclear" as a normal state; evidence line; VoiceOver on request; optional haptic; Reduce Motion; high contrast | Accessibility audit clean; a greyscale screenshot test in which every state is still told apart; no announcement more often than the user's limit; nothing flashes | CI, Human (H5) | R6-4 | M |
| R6-11 | Review with autistic and other neurodivergent users and a speech and language professional: does it help, does it worry people, are the labels read as intended | Written findings; a ship, change or stop recommendation (human gate H12) | Human | R6-6 or R6-7 on a device, H1 | M |
| R6-12 | Device gate: 30 minutes with recognizer, language model, judge and mood running; battery, heat, memory; the user's own turns are not slowed | Section 6 figures still met with mood on; no jetsam on 8 GB; report signed by the owner | Device, Human | R6-6 to R6-10, R0-4 | M |

## 9. Technical uncertainty

Not verified by this project. The first five decide whether the original idea works as the
owner describes it.

1. Recognition accuracy on the target users' speech, in either language, with any model
   named here. Nothing has been run.
2. Whether a turn end can be detected reliably for speakers with long pauses without making
   everyone else wait. The design gives the user the control because no detector is trusted.
3. Whether the app can tell the user's voice from a partner's. No tested method. Live depends
   on it.
4. Whether a small on-device model keeps meaning when rephrasing recognized speech, which is
   noisier than typed text. The typed-fragment task itself has not met its threshold on a
   real model (retention is 78% on a scripted fake, `HANDOFF.md` item 7).
5. Whether a small on-device model is a good enough faithfulness judge: how many unfaithful
   rewrites it misses, how many good ones it rejects, in en and pt-BR, and whether a model
   judging its own output adds real independence. Nothing has been run.
6. Latency: every figure in section 6 is a target, including the judge's.
7. Memory: recognizer, language model and judge together on 8 GB; with mood on, also
   continuous recognition of the partner's speech.
8. Echo cancellation with the system synthesizer; half-duplex is assumed instead.
9. Model facts in `04-on-device-ai.md` come from model cards. The existence, licence and
   behaviour of the pt-BR Parakeet artifact are unconfirmed (OQ-004, OQ-019).
10. The Apple speech API facts and the FluidAudio and Parakeet end-of-utterance facts in
    section 4.6 come from Apple's documentation index, forum posts and package READMEs found
    by web search on 2026-12-23. No page was read in full and nothing was run.
11. Whether hosted CI can run any of the models (P0-11 and P3-5 in `16` exist to answer it).
12. Everything about mood in section 13: whether sound features track what human raters call
    intensity, whether tone from words is right often enough to show, whether partner speech
    is recognizable at table distance, and whether any on-device speech-emotion model exists
    with a usable licence in both languages. No model was looked up or run for this revision.
13. The legal points in section 13.7 are written from general knowledge, not checked against
    the texts, and are not legal advice.
14. This document was written without building or running anything.

## 10. Changes to existing tickets and documents

Not applied by this commit; listed so they can be made as one change. Rows marked (new) were
added after the owner's decisions of 2026-12-23.

| File | Change |
|---|---|
| `tickets/V6-speech-stt.md` | T01: add the section 4.2 contracts and the single turn state before freezing. T05: build capture as a frame source; push-to-talk sits on top. T06: add the per-frame VAD interface; batch segmentation stays for long audio. T09: transcript review stays for push-to-talk; in listening the heard text is the first option card. T10: listening keeps audio in memory only. T12: add nothing; the listening suites are E2E-09 to E2E-11 |
| `tickets/` | New `V9-listen-choose.md` (R1, R2), `V10-quick-live.md` (R3, with R0-8 and R1-8 to R1-11), `V11-atypical-speech.md` (R4), (new) `V12-conversation-mood.md` (R6). R5 rows go to `POST-MVP-backlog.md`. (new) Remove the mood indicator from the dropped list in the backlog. Rebuild `tickets.json` and `state.json` |
| `tickets/V5-personalization-ptbr.md` (new) | Add the personal instructions field ("system prompts") and the ranker inputs (R1-11); the tone-hint ticket gains the hint vocabulary of R6-5 |
| `16-production-plan.md` | D20: say that V6 contracts are streaming-first. P4-5: depends on R1-1. (new) New decisions: all three modes are in 1.0 scope; automatic speech needs rules and judge; the "not sure" setting; mood is a planned phase. P1-1 and P1-2 now block Quick and Live. Section 6: replace the listed owner questions with section 11 here. (new) Any step or text that says the app never speaks without a tap is corrected |
| `01-product-definition.md` | Vision and scope name the loop and the three modes. Principle 3 (user control) states the rules of section 7.1. Add the job "say it without touching the screen each time". (new) Move FR-041 out of the post-1.0 list (line 115). (new) Add the job "follow the mood of a conversation" with the limits of section 13.4, and bystander privacy as a principle |
| `02-requirements.md` | New FR-101 hands-free listening with user-set endpointing; FR-102 Choose with the user's own words first; FR-103 automatic speaking only behind rules and judge; FR-104 half-duplex; FR-105 listening stops out of foreground; FR-106 personal vocabulary by example; (new) FR-107 three modes, switchable; FR-108 the "not sure" setting with its three values and no off switch; FR-109 faithfulness judge; FR-110 text before audio; FR-111 personal instructions; FR-112 conversation mood (intensity, tone, summary) off by default; FR-113 partner notice and memory-only analysis; FR-114 mood always shows uncertainty. NFR-056 end-of-speech latency (section 6); NFR-057 zero wrong automatic utterances in the scripted safety set; (new) NFR-058 judge latency and memory (section 7.3); NFR-059 the section 7.5 measurement; NFR-060 mood agreement with raters (R6-6). FR-014 points to FR-101. (new) FR-041 P2 becomes P0 for Quick and Live. FR-043 points to R6-5. FR-045 wording: a policy stop never applies to the user's own words |
| `03-system-architecture.md` | Section 4.2 states replaced by the turn state here; add `VocalisConversation`; (new) add the judge between guardrails and gate in the pipeline, and `VocalisMood` |
| `04-on-device-ai.md` | Section 3.3 audio pipeline; section 7 rule on running STT and LLM together, pending R0-4; add the rephrase intent to 4.3. (new) Section 4.4 guardrails: add the judge, its prompt rule and budgets; state that guardrails check faithfulness, not topic. (new) A section on mood signals that lists only what R6-2 actually ran |
| `05-data-privacy-security.md` | Open microphone, bystander audio, memory-only audio. (new) Mood: partner speech transcribed in memory only, no voiceprint of anyone but the enrolled user, no mood history, indicator and notice, data inventory row for transient partner data |
| `06-ux-accessibility.md` | Listening indicator, delay, done and keep-going controls, Switch Control paths. (new) Mode switcher; "not sure" setting screen; mood display rules of section 13.6 |
| `07-testing-validation.md`, `11-version-map.md` | E2E-09 to E2E-11 families; (new) E2E-12 mood; V9 to V12; gates H9 to H12; the faithfulness corpus and the section 7.5 measurement as a release gate. `11-version-map.md` V5 line on "tone/mood hints" points to R6-5 |
| `08-implementation-roadmap.md` (new) | Requirement map rows for FR-101 to FR-114 and NFR-056 to NFR-060; FR-041 no longer P2 |
| `09-decisions-open-questions.md` | ADR-017 the three modes (was "listening levels"); ADR-018 half-duplex; (new) ADR-019 automatic speech needs rules and judge, faithfulness not appropriateness, own words never censored; ADR-020 the "not sure" setting; ADR-021 conversation mood reinstated with memory-only bystander data. Open questions from section 9 and the open rows of section 11 |
| `14-human-gates.md` | H9 Choose device gate; H10 safety review of Quick and Live, now also the removal of the topic rule; (new) H11 legal review for open microphone and mood; H12 mood review with users; R0-5 and R6-3 recordings under H8 |
| `13-repo-and-toolchain.md` | `VocalisConversation` and the pure parts of `VocalisMood` in the Linux run; rephrase and faithfulness corpora |
| `00-glossary.md` (new) | Add Choose, Quick, Live, faithfulness judge, "not sure" behaviour, the user's own recognised words; rewrite "Mood indicator / tone cue" to the two axes of section 13 |
| `HANDOFF.md`, `README.md` (new) | Point to this document for the three modes and mood; item 6 (guardrail gaps) now blocks Quick and Live |
| `index.html`, `translations.js` | Owned by the landing page work. Copy that describes listening should match section 3 and avoid a speed figure and any accuracy claim for atypical speech until R0 and R4 have numbers. (new) Mood copy, if it returns, should describe what is heard ("voices are raised") and not promise to read feelings, and must wait for R6-1 on what may be claimed |

## 11. Owner decisions

Numbers 1 to 9 are those of the first version. Decided rows are kept so the numbers stay
stable. Rows 10 to 20 are new and each has a recommendation.

| # | Question | Status and recommendation | Alternatives |
|---|---|---|---|
| 1 | Is the listening loop part of 1.0? | **Decided 2026-12-23:** all three modes, Choose, Quick and Live (section 14). The earlier recommendation (confirm-only in 1.0) is withdrawn | - |
| 2 | May the app ever speak without a tap? | **Decided 2026-12-23:** yes, in Quick and Live, behind the rules and the judge; what happens when the app is not sure is the user's setting (sections 7 and 14) | - |
| 3 | Which recognizer for listening? | Open. Decide by R0-2. Default to the Parakeet artifacts already planned, one licence review and the same on every supported iPadOS. Add Apple's on-device recognizer as an option on iPadOS 26 only if it is clearly faster or more accurate. Live makes time to first partial part of the comparison | Apple's recognizer only, which needs no download but would raise the minimum iPadOS to 26 (the owner has said to keep the current minimum); or Parakeet only |
| 4 | Recordings from real users (R0-5)? | Open. Yes, before R2: a small consented set from people the owner can reach, stored outside the repository, with the consent text reviewed. Without it nothing about atypical speech can be claimed or improved, and item 3 of section 7.5 cannot be run on real speech | Use public research corpora only (English, licence limits, none for pt-BR known); or defer to the H8 pilot, which leaves R4, Quick and Live unmeasured until after launch |
| 5 | Default end-of-turn preset? | Open. Standard (1.2 s), chosen in first run with a short try-it step | Patient by default, safer for the target users and slower for others; Manual by default |
| 6 | Original items with no plan | **Partly decided 2026-12-23:** the conversation mood feature is reinstated and planned (section 13, phase R6). Still open for the rest: drop AR, EMR and cloud sync from the product and from public copy; keep care-team sharing and pictograms where they are (P2); sketches and gestures: drop unless a user need appears in the pilot | Reinstate any of them as a planned phase after R4 |
| 7 | Push-to-talk after listening exists? | Open. Keep it: it is how a turn starts in Quick, the fallback for Choose, and the mode for noisy places | Remove it to simplify the screen, which would leave Quick without its turn start |
| 8 | Whispered speech as a supported condition? | Open. Only if R0-5 and R4-1 show usable accuracy | Promise it now; drop it |
| 9 | A safeguarding or speech and language reviewer for Quick and Live (H10) | Open. Required before either reaches any tester. The same person `16` section 6 item 9 asks for | Owner review only |
| 10 | The bar Quick and Live must clear, and what 1.0 does if Live misses it | Accept the thresholds of section 7.5. If Live misses them when the rest is ready, ship 1.0 with Choose and Quick and add Live in the next release once it passes | Hold 1.0 until Live passes, which ties the release to the least certain items of section 9; or a lower bar, which this plan advises against |
| 11 | What the third "not sure" setting does after its countdown, and the default delays | After the countdown the app speaks the user's own recognised words, never the rewrite that failed. Delay before automatic speech: 1 s in Quick, 0 s in Live, adjustable 0 to 5 s | The countdown ends with nothing spoken (then it is the first setting with a timer); or a longer default delay in Quick |
| 12 | When the doubt is about recognition itself, not the rewrite | The heard text is shown and waits for a tap in every setting, because the app is not sure what the user's own words were | Follow the user's setting and speak the heard text anyway; the user chose it, at the cost of sometimes speaking misheard words |
| 13 | Which model is the judge | Decide by R0-8. Start with the rephrasing model judging with a separate prompt: no extra download or memory. Move to a separate small model only if it catches clearly more | A separate judge model from the start: more independent, a second download, more memory on 8 GB |
| 14 | Should a low acceptance rate block Quick and Live, and does any topic wait for a tap | No to both. The app shows the rate and suggests Choose; three "that was wrong" marks switch the session to Choose. No topic rule, following "do not censor" (section 7.1). H10 reviews both | Block Quick and Live below 9 in 10 unedited acceptances over 30 turns (the first version's rule); or keep a tap for medication and emergency sentences only |
| 15 | Mood: how are other people told | An on-screen indicator the partner can read whenever analysis runs, always. A spoken notice the user can trigger, played by default when the feature is switched on in a session. Final wording after R6-1 | Indicator only; or require the user to confirm aloud consent from each partner before the feature starts |
| 16 | Mood: what is shown and kept | Describe what is heard and how the conversation is going ("voices are raised", "tone: mostly positive", "unclear"), not what a named person feels. Nothing kept after the session: no mood history, no per-person profile | Per-speaker labels; a saved mood timeline the user can review later. Both raise the legal and privacy stakes of section 13.7 |
| 17 | Mood: which release | After 1.0. Start R6-1 (legal), R6-3 (recordings) and R6-4 (pure logic) now so the answer on feasibility arrives early | In 1.0, which adds the least certain feature and a legal review to the release path |
| 18 | Legal review (H11): who and where | Engage a lawyer with EU AI Act and privacy experience before R6-3 records anyone. Ship mood only in the places and settings the review clears | Ship without review, which this plan advises against; or EU-excluded launch decided by the owner alone |
| 19 | May the partner's speech be used to shape the user's sentences | No for now. With mood on it feeds the mood display and the summary only. R5-3 stays "the user's own turns" | Yes, as context for candidates and suggested replies: more helpful, a larger privacy claim, and more ways to add facts the user did not say |
| 20 | Personal instructions ("system prompts") as free text the user edits | Yes, in Personalize, with a size limit and a reset. They shape wording and ranking; the judge treats them as preferences, never as facts | Presets only, no free text |

## 12. Order against the production plan

- Can start now, on Linux, with no owner input: R1-1, R1-2, R1-3, R1-8, R1-9, R6-4, the first
  slice of R1-10, and the document changes of section 10. R1-1 should land before P4-5 so V6
  is not built twice.
- After the guardrail fixes (P1-1, P1-2) and the contract revision (P3-1): R1-4, R1-5, R1-6,
  R1-7, R1-11.
- Needs the owner: R0-1, R0-5, R6-1 (through decision 18), and H1 and H2 for every device and
  model step.
- R2 follows the model manager (P4-4) and shares its capture, VAD and adapter work with V6
  (P4-5). Done together they are one piece of work with two entry points.
- R3 does not start on a device until R2-7 and P3-10 are signed. Quick (R3-1 to R3-5) comes
  before Live (R3-6, R3-8); R3-7 serves both.
- R6 runs beside R2 to R4 and shares capture (R2-2), the recognizer (R2-3) and the judge
  (R1-8). Its release is after 1.0 unless decision 17 says otherwise.
- Critical path to Choose with listening: P1-1, P1-2, P3-1, R1, H1, H2, P3-4, P4-4, R0-2,
  R0-4, R2.
- Critical path to Quick: the above, then R0-8, R1-8 to R1-11, R3-1 to R3-5, R3-7, H10.
- Critical path to Live: Quick, then R0-6, R3-3, R3-6, R3-8. R0-6 is the step most likely to
  say no.
- Nothing here changes Beta A (no model). Beta B gains nothing from this document. With all
  three modes in 1.0, there are two more betas before 1.0: Choose with listening, then Quick
  and Live.

## 13. Conversation mood

The owner decided on 2026-12-23 to bring this back: while people talk, show the emotional
level of the conversation and whether it is going well or badly, and give the user the
context. Steps are phase R6.

### 13.1 What the original said

`df0697b` (2025-12-11) added a feature card and a section to the landing page, in five
languages. Nothing else in the history describes it, and the README never mentions it.

- Feature card, "Tone awareness": "Color signals mirror conversation mood so neurodiverse
  users can adjust tone in real time."
- Section, "Conversation mood indicator": "Live color cues translate tension, empathy, or
  playfulness so autistic and neurodivergent users can read the room and adjust tone before
  misunderstandings happen."
- "Calming blues and greens confirm balanced tone; amber and red flag when phrasing feels
  sharp."
- "Color shifts pair with hints like 'sounds direct' or 'warm and light' to coach social
  cues."
- "Mobile overlays now; future AR view keeps cues discreet for in-person conversations."
- Two pictures: a phone with a "calm blue mood ring", and AR glasses with a colour halo.

Read closely, the copy describes two things: a reading of the conversation ("read the
room"), and a reading of the user's own wording ("flag when phrasing feels sharp", "sounds
direct"). The owner's statement adds a third: a summary of the context. The original relies
on colour alone, which FR-096 forbids, and names no signal, model or privacy rule.

### 13.2 What is planned

| Phase | What the user gets | Signal | Other people's speech involved |
|---|---|---|---|
| A | A tone hint on each of the user's own options: "sounds direct", "warm and light" | The option text | No |
| B | Intensity of the conversation: calm, lively, raised, or unclear | Sound only: loudness, pitch range, speaking rate, overlap | Yes, as sound; nothing transcribed |
| C | Tone of the conversation: positive, negative, neutral, mixed, or unclear | The words of the last stretch of conversation | Yes, transcribed in memory |
| D | Context on request: what it is about, and whether someone is waiting for an answer | The same in-memory transcript | Yes, transcribed in memory |

A ships with V5 (it is FR-043). B, C and D each need a yes from the spike R6-2 and are
independent: the plan holds if only B, or only A, turns out to be good enough. AR stays
unplanned (R5-6).

Modules: a new `VocalisMood` target. Feature extraction from frames, smoothing and the
"unclear" rule are pure Swift and run on Linux. Capture and recognition are reused from
`VocalisSpeech`; tone scoring and the summary use the loaded language model through
`VocalisAI`. Sketch, to be frozen in R6-4:

```swift
public struct MoodReading: Sendable {
  var intensity: Intensity?      // .calm, .lively, .raised; nil means unclear
  var tone: Tone?                // .positive, .negative, .neutral, .mixed; nil means unclear
  var confidence: Confidence     // .low, .medium, .high, never a made-up number
  var evidence: [MoodEvidence]   // content-free: .louder, .faster, .overlapping, .wording
  var window: TimeInterval       // how much conversation this reading covers
}
public protocol MoodEstimating: Sendable {
  mutating func ingest(_ features: ProsodyFeatures, at time: TimeInterval)
  mutating func ingest(toneScore: ToneScore, at time: TimeInterval)
  func reading(at time: TimeInterval) -> MoodReading
}
```

The user's own turns always come first. Mood work is paused while the app transcribes,
rephrases, judges or speaks for the user, and R6-12 checks that the section 6 figures do not
move with mood on.

### 13.3 Signals and models

Nothing in this section has been run, and no model was looked up for this revision. R6-2
replaces every "to check" with a result.

| Signal | How | What is known | To check in R6-2 |
|---|---|---|---|
| Intensity from sound | Signal processing on the frames already captured: level, pitch range, rate of syllable-like peaks, share of overlapping speech, each compared with the first minute of the session | Needs no model and no transcript, so it is testable on Linux and cheap. Research on speech and emotion generally finds that sound carries how activated a speaker is better than whether the feeling is pleasant or unpleasant; this is from general knowledge, not checked for this plan | Whether it tracks the raters' labels on real table-distance recordings; effect of room noise, distance, several partners, and speakers whose normal voice is loud, flat or atypical |
| Tone from words | Recognize the partner's speech with the recognizer of R2-3, then score a rolling window with the loaded language model, or with a smaller classifier | Text scoring of clear sentences is a common task for language models | Recognition quality at table distance; accuracy in pt-BR; irony, teasing and politeness that hides anger; cost of running recognition all the time |
| Tone from words, Apple API | The NaturalLanguage framework is believed to offer a sentiment score on the device | From memory of Apple's documentation; not read or run for this plan | Whether it exists as remembered on iPadOS 18, whether it supports Portuguese, and how it compares |
| Sound events | Apple's SoundAnalysis framework is believed to classify sounds such as laughter or shouting on the device | From memory; not read or run | Whether those classes exist, work at conversation distance, and add anything to the features above |
| Emotion from voice by a model | Speech-emotion models exist in research | This plan names none: no artifact, licence, size or language coverage was verified | Whether any runs on an iPad with a licence that allows shipping, in both languages; results on acted speech corpora are known not to carry over well to real conversation, so only the R6-3 set counts |
| Faces, video | Not planned | Would add a camera pointed at other people | - |

Default position until R6-2 reports: intensity from signal processing, tone from words, no
speech-emotion model.

### 13.4 Accuracy limits and how uncertainty is shown

What the feature cannot do, stated so the product and its copy do not promise it:

- It cannot know what anyone feels. It reports what is audible and what the words say.
  People differ in how they sound when calm; cultures and languages differ; many people the
  app is for have speech or prosody that a general method will misread, and so do their
  families.
- Irony, teasing, quiet anger and polite hostility will often be read wrongly.
- With several partners it reports the conversation as a whole.
- Speech that overlaps the app's own voice is not heard (half-duplex, section 4.3).
- A wrong "negative" can make a user anxious or withdraw; a wrong "positive" can mislead.
  R6-11 exists to find out whether the feature helps at all.

Rules that follow:

1. "Unclear" is a normal, frequent state with its own label and icon, shown whenever
   confidence is low or there has been too little speech.
2. Confidence is shown in words ("probably", "unclear"), never as a percentage the method
   cannot support.
3. Readings cover a window (10 to 30 s) and hold for a minimum time, so the display does not
   flicker with each word.
4. Every reading can show why: "louder than before", "people are talking over each other",
   "the last few sentences were positive".
5. Wording describes the conversation, not a person's inner state: "voices are raised", not
   "she is angry" (owner decision 16).
6. The mood reading never changes what the app says for the user. It is not an input to
   rephrasing, ranking, the gate or the judge.
7. Ship thresholds are tied to human agreement (R6-6, R6-7): if three raters often disagree
   on a stretch, the app must not sound sure about it.

### 13.5 Partner speech, consent and privacy

Phases B to D analyse people who did not install the app. The design treats them as people
with a say.

- **Off by default.** Its own switch and its own explanation, separate from listening and
  from Quick and Live. Turning on Live does not turn on mood.
- **Visible indicator.** Whenever analysis runs, the screen shows a labelled indicator that
  a person across the table can read ("Listening to the conversation. Nothing is saved").
  The system's own microphone indicator is also lit. The feature does not run with the
  screen off, in the background or on the lock screen.
- **Spoken notice.** One tap speaks a short notice in the user's voice setting ("This app
  is listening to help me follow the conversation. It records nothing."). Default and
  wording: owner decision 15 and R6-1.
- **A pause control** any person at the table can use: one large button stops analysis and
  clears what is held.
- **Memory only.** Sound: the ring buffer of section 4.3, seconds long. Features: numbers
  for the current window. Partner transcript: at most the last few minutes, for tone and the
  summary. All of it is cleared when the feature is switched off, the session ends, the app
  leaves the foreground or the device locks. None of it is written to disk, history,
  diagnostics, crash text, backups or exports, and none leaves the device.
- **No identification.** The app does not recognise who a partner is, keeps no voice sample
  or voiceprint of a partner, and builds no profile of anyone. If the user enrols their own
  voice (R0-6), partner speech is only ever "not the user".
- **No mood history** and no per-person labels (owner decision 16).
- **Not used for the user's sentences** (owner decision 19).
- **Whose voice.** When the user speaks through the app, the app's own output is the user's
  side and everything else heard is the partners'. When the user also speaks aloud, telling
  them apart needs the method of R0-6. Until that works, phases B to D are offered with
  touch-opened turns (Choose, Quick), where the app knows which stretches are the user's,
  and intensity is reported for the conversation as a whole.

Section 7.6 is amended by this: with mood on, a partner's speech is transcribed in memory.
With mood off, it is not.

### 13.6 Display

Mood is never shown by colour alone (FR-096). The original "mood ring" and colour halo are
not built as described.

- **Intensity:** a word (Calm, Lively, Raised, Unclear), an icon whose shape differs per
  state, and a bar whose length carries the level. Colour may repeat the information and is
  never the only carrier; states stay distinct in greyscale and for the common forms of
  colour blindness (tested in R6-10).
- **Tone:** a word (Positive, Negative, Neutral, Mixed, Unclear) and an icon with a distinct
  shape per state. Red is not used for "negative": it reads as an alarm.
- **Evidence line** under the labels, in plain words.
- **Context** (phase D) opens on request as two or three lines; it does not scroll past by
  itself.
- **VoiceOver:** the readings are one element with a full label ("Conversation: lively,
  probably positive"). Changes are not announced by default; the user can ask at any time,
  and can opt in to announcements no more often than a limit they set.
- **Haptics:** optional, one distinct pattern for a change to Raised, off by default.
- **Motion:** changes fade; nothing pulses or flashes; Reduce Motion removes the fade.
- **Placement:** a compact strip the user can collapse. It never covers the options or the
  Stop control, and works with Dynamic Type and Switch Control.
- **Calm by design:** no alerts, no sound, no badge. A user can hide tone and keep
  intensity, or the reverse.

### 13.7 Legal points, for legal review

These are written from general knowledge to tell a lawyer where to look. They were not
checked against the legal texts, they may be wrong or out of date, and they are not legal
advice. R6-1 (human gate H11) answers them. Most also apply to the open microphone of
hands-free Choose and Live.

1. **EU AI Act, emotion recognition.** The Act is understood to prohibit AI systems that
   infer emotions of people in workplaces and schools, with exceptions for medical or safety
   reasons, and to treat other emotion recognition systems based on biometric data as
   high-risk, with duties to inform the people exposed. To check: whether inferring
   intensity from voice counts as emotion recognition from biometric data; whether tone
   from the words alone falls outside it; whether an assistive communication aid falls under
   an exception; what happens when a user takes the app to work or school; who is the
   provider and who is the deployer when everything runs on the user's own device; the
   dates each duty applies from.
2. **Recording and interception laws.** Some places require the consent of everyone in a
   conversation before it is recorded or intercepted (several US states are known as
   two-party or all-party consent states; German criminal law protects the non-public spoken
   word). To check: whether processing in memory with nothing saved counts as recording or
   interception; whether the indicator and spoken notice are enough; whether the user or the
   developer carries the duty.
3. **Data protection: GDPR and Brazil's LGPD.** A partner's voice and words are personal
   data, and inferences about feelings may be treated as sensitive. To check: whether the
   user's use is covered by the personal or household exemption; whether the developer is a
   controller at all when no data leaves the device; whether an impact assessment is needed;
   what the privacy policy must say.
4. **Voice as a biometric.** A check against the user's enrolled voice (R0-6) compares every
   voice heard with a stored voiceprint. Some laws regulate voiceprints specifically (the
   Illinois biometric privacy law is the best-known example). To check: whether comparing a
   partner's voice against the user's template counts as collecting the partner's biometric
   data, even when nothing about the partner is kept.
5. **Children and people who cannot consent.** Users and partners may be minors or adults
   under care. To check: what notice or consent is valid, and whether the feature should be
   unavailable in a child profile.
6. **Medical device and health claims.** To check: whether describing the feature as helping
   autistic users read social cues makes the app a medical device in the EU, Brazil or the
   United States, and what wording avoids an unsupported health claim.
7. **App Store rules.** Apple's review guidelines are understood to require clear consent
   and a visible or audible signal when an app records. To check against the current text.
8. **Marketing accuracy.** Copy must not promise that the app detects emotions. To check:
   consumer-protection exposure of the landing page wording in each market.

## 14. Owner decisions taken (2026-12-23)

The sections above are written to match these.

1. **All three conversation modes are in scope** (sections 3, 4.5, 8):
   - **Choose:** talk, see options, tap one to speak it.
   - **Quick:** talk, and the recommended option is selected and spoken automatically, guided by
     the user's history, preferences and system prompts.
   - **Live:** the app listens in real time, rephrases, and speaks as soon as the user stops
     speaking.
2. **What happens when the app is not sure the rephrasing matches what was said is a setting
   the user chooses** (section 7.4): show the choices and wait for a tap (default); speak the
   user's own recognised words; or show the choices with an adjustable countdown. The owner
   asked how this is made safe without censoring people, and suggested the check be made by
   the local language model. The design answering that is section 7: text is shown and
   checked before any audio; automatic speech needs the rule checks and a local faithfulness
   judge to pass; the judge checks faithfulness and not appropriateness; the user's own words
   are never censored; no setting turns the checks off. The owner has seen this design as a
   proposal. The details the owner has not yet confirmed are decisions 10 to 14 of section 11.
3. **The conversation mood feature is back on the roadmap** (section 13, phase R6): while
   people talk, show the emotional level and whether the conversation is positive or
   negative, and summarise the context for the user. Decisions 15 to 20 of section 11 are
   the open points.

### Further owner answers (2026-12-23)

- Hardware: the owner has or will get an Apple Silicon Mac and an M1-or-newer iPad.
- Model downloads: approved for testing, after recording each licence and size; unclear or restrictive
  licences need a separate question.
- Apple: the owner has a paid Developer Program account.
- Countdown option when a rephrasing fails the checks (decision 11): after the countdown, speak the
  best rephrasing only if the doubt is about wording alone. If a number, name, dose or medicine,
  negation or new item differs, or the judge fails or times out, speak the user's own recognised words.
  This supersedes "never speak an unchecked rewrite" for wording-only doubt; define "wording only"
  in the R1-9 decision table and test it before it ships.
- History (decision 8): keep both what the user said and what was spoken, replayable. For other
  people's speech the owner wants it kept, or summarised if privacy is a concern. Since it is one:
  by default the partner transcript is used live, summarised on device, then deleted, and only the
  summary is stored with the conversation. No audio is kept. Summaries are still personal data about
  others: visible indicator, easy deletion, legal review before release. Keeping full partner
  transcripts would need a separate owner decision after that review.
- Known gap: the live app saves only phrase-bank speech; `PlaceholderCandidateSaving` in
  `ios/Vocalis/App/LiveComposition.swift` makes saving typed or suggested sentences fail.
- PayPal link `paypal.me/vocalisapp` (decision 9): owner says keep it.
- Minimum OS (decision 10): deployment target stays iPadOS 18. Features that depend on newer APIs are
  added behind `if #available(iPadOS 26, *)` with a working path on 18; older iPads are not a reason
  to drop features on newer ones. iPadOS 18 behaviour needs its own test route (device or installed
  simulator runtime). Whether pre-M1 iPads can run the on-device models is unverified: they must at
  least keep the phrase bank, typing, history and speech output.

## Owner direction (2026-12-23): the conversation assistant is the product

This supersedes earlier scope and priority wherever they conflict. In the owner's words:

> It should be part of the first release. [...] The most important thing is this feature. This is like
> the whole reason it exists is to help kind of neurodivergent people to understand conversations
> better. And then, on top of that, we have this like rephrasing what they say, and if they're speaking
> in a weird way, we can correct it. That's the secondary thing. But the view of the application should
> have this as the major thing, like visual indicator of conversation mood, style, if their responses
> are appropriate or not, if we should rephrase it, you know, we should be giving tips to the user of
> how they're conducting the conversation, if they need to de-escalate, if they need to use different
> words, then we can also show them or fix them. You know, this needs to be like a full assistant to
> neurodivergent people that have both speech issues or mental issues so that it can help them
> communicate better and also add features like if we're using like a chat, we should be able to easily
> copy the things we talk into the chat so they can send it online as well. We need to really dive deep
> into all the features that we can extend from this basic core functionality and vision
- Export: from the history/conversation browser, the user can export a full conversation as PDF or
  Markdown (user-initiated, through the share sheet). Partner content follows decision 8 (summary only).
- UI: the owner finds the left sidebar and its buttons poorly defined; review the app's usability and
  record redesign notes (19-ui-redesign-notes.md).
- Answering style (doc 21 question 1): the app asks "How do you want to answer?" at first run
  ("Vocalis speaks for me" or "I say it myself"), changeable any time, and each screen shows only
  what that choice needs. Docs 20 and 21 and the mockups still need updating where they differ.
