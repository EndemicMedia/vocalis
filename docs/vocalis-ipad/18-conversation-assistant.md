# 18 — Conversation assistant

Written 2026-12-23 against `main-3ms7dd` at `7c7f157`. It follows the "Owner direction
(2026-12-23)" that closes `17-roadmap-to-original-vision.md`, which supersedes earlier scope and
priority. Where this document and `17` disagree, this document is the plan, and section 11 lists
each place. Step IDs here start with `CA`. `R`, `P`, `D` and `H` IDs are those of `17`,
`16-production-plan.md` and `14-human-gates.md`.

Nothing was built or run to write this. Each fact is labelled **[V]** (verified today by web
search or by reading the cited page), **[R]** (reported second-hand: forums, blogs, READMEs, or
the three reviews that fed this document, not re-checked) or **[U]** (unverified). Legal points
are not legal advice. Every threshold is a proposal until the owner confirms it.

## 1. Vision

The owner's order of importance, which is now the order of the product and of its main screen:

1. **Understand the conversation.** See what was said, what was asked, how the conversation is
   going, and whether someone is waiting for an answer.
2. **Take part in it.** Short tips, ready sentences to slow things down or leave, and a note on
   how a reply may land before it is said.
3. **Say it.** Rephrase and speak in the three modes of `17` section 3 (Choose, Quick, Live).
4. **Take it elsewhere.** Copy or share any sentence into a chat app, and get the same help
   with a message someone sent.

One sentence for the product: Vocalis helps you follow a conversation and say what you mean,
privately, on your iPad.

Three ways of using it, all in the first release:

| Way | Who | What the app knows without guessing |
|---|---|---|
| I speak through the app | People with a speech disability, non-speaking people | Everything the app speaks is the user's; everything else heard is another person's |
| I speak aloud myself | Autistic people, people with ADHD, social anxiety or a processing delay | Nothing: telling voices apart is the least certain step (CA0-4) |
| I am in a text chat | Anyone | Which text is the other person's: the user pasted it |

What it is not: a diagnosis, a therapy, a social-skills score, an emotion detector, a recorder,
or a way for someone else to watch the user. It describes a conversation; it never grades a
person.

Decisions already recorded in `17` that this plan keeps: the three modes; the user's "not sure"
setting; after a countdown the best rephrasing is spoken only for wording-only doubt; history
of what was typed, heard and spoken, with speak-again; other people's words are summarised on
the device and then deleted; iPadOS 18 stays the minimum, with extras on newer systems; model
downloads only after the licence is recorded; legal review before release.

## 2. Users and what they need

These are hypotheses from general knowledge **[U]**, to be tested with users in H12.

| Group | Before | During | After |
|---|---|---|---|
| Autistic | Know what to expect; a goal and a way out | What was asked, in plain words; a flag for a possible joke or figure of speech; a cue when voices get louder; low visual load | What happened and what was agreed, with no verdict on them |
| ADHD | A short list of points | Catch-up after losing the thread; a cue for a waiting question; a note on long turns, if they ask for it | Promises and follow-ups |
| Social anxiety | Opening lines | Sentences that buy time or end the conversation | A neutral recap; no list of faults |
| Aphasia, apraxia, dysarthria | Names and topic words ready | Large captions, keywords, yes/no replies, "please wait" | A summary to read at their own pace |
| Speech disability, non-speaking | Phrases per situation | The three modes; urgent phrases | Speak-again from history |
| Processing delay, hearing fatigue, second language | - | Captions; simpler wording on request | Summary |

Aphasia practice supports written keywords and a written recap, and warns that support used
when it is not needed feels patronising **[R]**. A paper on autism technology reports that most
studies treat autistic traits as deficits to fix **[R]**. No study was found that asks autistic
adults about live conversation aids, so H12 is the only real evidence this product will have.

## 3. Dignity rules

These bind every feature, prompt, test and line of copy below.

1. **Describe, do not grade.** "This may sound blunt to some people", never "inappropriate",
   "wrong" or "rude". The owner's "appropriate or not" is delivered as "how this may land".
2. **Nothing is forced.** No tip, note or reading blocks, delays or changes speech. The user's
   own words are always the first option, the same size as any other, and never filtered.
3. **About the conversation, not about people.** "Voices are louder", not "she is angry".
   "Unclear" is a normal state.
4. **No diagnosis, treatment or score.** No streaks, grades, progress charts or comparison with
   "normal". No condition name or identity label appears in any model prompt or output.
5. **No pressure to mask.** Tips offer options, and the options always include being direct,
   stating a boundary, pausing and leaving. No tip says the user caused a problem.
6. **The user's goal drives the help.** The user picks the goal (be clear, keep the peace, set
   a boundary, ask for time, end the conversation) and which kinds of tip they want.
7. **Calm by default.** At most one tip, never mid-sentence, no sound, no red, nothing flashes.
8. **Others have a say.** People near the microphone can see that the app listens and can
   pause it.

Research behind rules 4 to 6 **[R]**: a 2026 audit found language models told that a user is
autistic steer them away from social events and confrontation; camouflaging is linked to worse
mental health. Sources are in section 14.

## 4. The conversation screen

The first destination of the app. iPad landscape, four fixed zones whose positions never move.
Portrait and narrow windows stack the same zones in the same order.

| Zone | Content | Rules |
|---|---|---|
| Top strip, "The conversation" | Up to three items: Tone (from the words), Sound (louder, faster, overlapping), Waiting (who, or "a question is open") | Each state has its own word and shape and stays distinct in greyscale. A reading holds for a minimum time and fades between states. Tap an item for the reason. Colour only repeats the word; red is not used |
| Centre, "What was said" | Captions, newest last. The last question or request is pinned as "What was asked" | Large type. The user's and other people's lines differ by position and label. Tap a line for "What might they mean?", "That was me" or "That was them" |
| Side card, "One tip" | Nothing, or one tip with "Why?" and "Not helpful" | Changes only at a turn boundary. Never while the user speaks or writes |
| Bottom, "My reply" | Talk and type, the mode (Choose, Quick, Live), options with a "how this may land" note, own words first | Stop always visible. Never covered by another zone |
| Fixed edge row | Pause listening, "I need a moment" phrases, the listening indicator another person can read, End | No model needed. Reachable by Switch Control |

Load controls:

- **Three detail levels**, picked in first run and switched in one tap: Simple (captions,
  Waiting, reply), Standard (adds the strip and the tip), Full (adds reasons and topic).
- **Quiet screen:** one tap leaves only captions and the reply area.
- Each strip item and each kind of tip can be hidden.
- VoiceOver reads the strip as one element on request and announces no change by default.

A **session** is one conversation. The user starts it, optionally with a label for who it is
with, and ends it. Listening is never on at launch and never restarts by itself.

## 5. Feature catalogue

Release: **1.0** is in the first release. **1.0 if** ships only when the named step says yes;
the fallback is given. **Later** is after 1.0.

### 5.1 Before

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| Setup card | Who (a free label, no identification), where, today's goal, which tips | 1.0 | CA2-5 |
| My points | A short checklist kept on screen; tap to speak or tick | 1.0 | CA2-5 |
| Scripts | Openers, requests, refusals and exits for the goal, editable, saved as phrases | 1.0 | CA2-5 |
| Partner notice and support card | One tap speaks or shows "I use this app to follow conversations"; a full-screen "Please give me time" card | 1.0, wording after H11 | CA2-5, CA3-1 |
| Last time | The stored summary for this label | 1.0 | CA5-1 |
| Rehearsal with the app as the other person | - | Later | - |

### 5.2 During: understanding

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| Captions | Large text of what was said, in memory only | 1.0 | CA3-2 |
| What was asked | The last question or request in plain words, and whether a reply is expected | 1.0 | CA3-3 |
| Waiting and topic | "Waiting for: you". Topic in Full level | 1.0 if CA0-4 can tell voices apart; else "A question is open" | CA3-3 |
| Catch me up | Two or three lines on the last minute, on request | 1.0 | CA3-3 |
| What might they mean? | For one line: plainer wording, possible readings, a flag for a likely joke or figure of speech, and "ask them" | 1.0 | CA3-3 |
| Tone | Positive, Negative, Neutral, Mixed or Unclear, from the words, with a reason | 1.0 if CA4-2 passes; else hidden | CA4-2 |
| Sound | Steady, Louder, Faster, Overlapping or Unclear, compared with the start of the session | 1.0 if CA4-1 passes; else hidden | CA4-1 |
| Balance | "You have spoken most of the last two minutes", only if asked for | 1.0 if CA0-4 passes; else Later | CA3-3 |
| Laughter and other sound events | - | Later | - |

### 5.3 During: tips and ready sentences

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| One tip | A reviewed sentence chosen for what just happened ("They asked twice. A short answer may help.") | 1.0 | CA1-3, CA3-4 |
| De-escalation set | Offered when Sound is Louder or Tone turns Negative: acknowledge, slow down, ask for a pause, state a boundary, leave, ask for help | 1.0 | CA2-6, CA3-4 |
| Clarify, pause, exit and repair phrases | "Can you say that another way?", "I need a minute", "I am leaving now", "That came out harsher than I meant" | 1.0, with no model | CA2-6 |
| Parked thought; discreet haptic cue | - | Later | - |

### 5.4 During: my reply

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| Choose, Quick, Live | As `17` section 3 | 1.0, each behind its gate | R2, R3 |
| How this may land | A note on each option: "direct", "warm", "short", "may sound sharp after what they said" | 1.0 | CA1-5 |
| Different words | One tap: softer, firmer, shorter, clearer. Own words stay first | 1.0 | CA3-5 |
| Reply starters | Two or three drafts that answer the waiting question, marked as suggestions | 1.0; never spoken without a tap | CA2-3 |
| Note on something already said aloud | In review only | Later, after H12 | - |

### 5.5 After, and chat

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| History and speak again | Everything typed, heard as the user's, and spoken; tap to speak again or save as a phrase | 1.0 | CA2-1, CA5-2 |
| Summary | Topic, what was agreed, what the user promised, open questions. Marked as made by the app; editable; deletable | 1.0 | CA5-1 |
| Follow-ups to Reminders; reflection ("what I might try") | - | Later, after H12 | - |
| Copy, share, drag | On every sentence, with a "Copied" confirmation | 1.0 | CA2-4 |
| Chat mode | Paste a received message; get what was asked, what it might mean, tone and reply drafts; copy the reply out | 1.0 | CA2-3 |
| Beside a chat app | Vocalis in a window next to it | 1.0, text only unless CA0-6 shows the microphone keeps working | CA0-6 |
| Share a summary or draft with someone the user chooses | By the share sheet; asks first if it contains other people's words | 1.0 | CA5-3 |
| Share into Vocalis; Shortcuts action; Vocalis keyboard (saved text only) | - | Later | - |
| Reading other apps' chats; hearing phone or video calls; listening in the background; anything that reports to another person without the user sending it | - | Not planned (section 8) | - |

## 6. Architecture and on-device pipeline

### 6.1 Modules

Additions to `17` section 4.1. Everything in the first row is pure Swift and runs on Linux.

| Module | Change | Contents |
|---|---|---|
| `VocalisAssist` | New package target. Replaces the planned `VocalisMood`, whose contents move here | `ConversationState`, `InsightParser`, `TipPolicy` and the tip library, `DraftNotes`, `SummaryKeeper`, sound features, smoothing, the "unclear" rule |
| `VocalisContracts` | Extend | `ConversationTurn`, `TurnInsight`, `Tip`, `DraftNote`, `AssistGoal`, `AssistantModel`, `DeviceTier`, `ConversationRecord`, the output classes of section 7.1 |
| `VocalisAI` | Extend | Insight, restatement and summary prompts (en, pt-BR); two `AssistantModel` providers: Apple's system model and the MLX runtime of P3-4 |
| `VocalisSpeech` | Extend | Continuous recognition of everything heard during a session; speaker attribution |
| `VocalisFeatures/Conversation` | New; absorbs the planned `Listen` screen | The screen of section 4, setup card, Chat mode |
| `VocalisPersistence` | Extend | Conversation records with summary; no field exists for another person's words |

### 6.2 Pipeline

```
microphone -> frames -> voice activity -> turns -> recognizer -> ConversationTurn (me / other / unknown)
pasted chat message ----------------------------------------> ConversationTurn (other)
frames -> sound features (no model) -------------------------> Sound reading

each closed turn of another person:
  ConversationState (last turns + rolling summary, in memory)
    -> AssistantModel.insight()  -> TurnInsight: asked, reply expected, tone, situation, topic
    -> TipPolicy (rules, the user's goal and tip choices) -> no tip, or one reviewed tip
each of the user's options:  DraftNotes -> note (never delays Speak)
the user's own turn:  17 section 4.5 unchanged -> rules -> judge -> gate -> speak
every few turns:  SummaryKeeper updates the rolling summary; on End it is saved, the turns are cleared
```

Rules of the pipeline:

- **One model, one job at a time.** Priority: the user's reply path, then draft notes, then
  insight for another person's turn, then the summary. Lower jobs are cancelled when a higher
  one arrives. Every result carries a turn ID and a stale result is dropped.
- **The model classifies; reviewed text advises.** `TurnInsight.situation` is one of a closed
  list (question waiting, asked twice, louder, overlapping, tone turned negative, possible
  figure of speech, topic changed, long turn of mine). `TipPolicy` maps it to a sentence from a
  library reviewed by H10 and H12. The model does not write advice in 1.0 (owner decision O4).
- **Closed vocabularies.** Tone, Sound and draft notes are enumerations with reviewed wording.
  Apple recommends restricting output to predefined options for safety **[V]**.
- **Free text the model does write** (what was asked, what might they mean, catch-up, summary,
  reply starters, scripts) is checked with the judge of `17` section 7.3 in a separate request
  type: does the restatement say only what the source turn says? A failure shows the original
  line instead.
- **The summary is kept up to date during the session,** so ending a session, locking the
  device or leaving the app needs no model call: the latest summary is saved and the turns are
  cleared. Whether a model can run after the app leaves the foreground is **[U]**.
- **Analysis runs once per closed turn,** never continuously, and is throttled on thermal state
  and Low Power Mode.

### 6.3 Interfaces

Sketches, frozen in CA1-1. They sit beside the contracts of `17` section 4.2.

```swift
public enum Speaker: Sendable { case me(MeSource), other, unknown }
public enum MeSource: Sendable { case spokenByApp, typed, aloud }
public struct ConversationTurn: Sendable {
  var id: TurnID; var speaker: Speaker; var text: String; var confidence: Confidence
}
public struct TurnInsight: Sendable {       // nil or .unclear whenever the model is not sure
  var asked: String?                        // restated; checked against the source turn
  var replyExpected: Bool?
  var tone: Tone?                           // from the words only
  var situation: Situation?                 // closed list; drives TipPolicy
  var topic: String?
}
public protocol AssistantModel: AppService {
  var tier: DeviceTier { get }
  func insight(_ state: ConversationSnapshot) async -> TurnInsight          // never throws
  func restate(_ turn: ConversationTurn, as kind: RestatementKind) async -> Restatement?
  func summarise(_ state: ConversationSnapshot, previous: String?) async -> String?
}
public enum SpeakableText: Sendable {       // section 7.1
  case ownWords(String)
  case rewrite(String, of: TurnID)          // the only case AutoSpeakGate accepts as a rewrite
  case suggestion(String)                   // has no initializer path into AutoSpeakGate
}
public protocol TipDeciding: Sendable {
  func tip(for insight: TurnInsight, sound: SoundReading, goal: AssistGoal,
           enabled: Set<TipKind>, at boundary: TurnBoundary) -> Tip?         // zero or one
}
```

`FaithfulnessRequest` of `17` is unchanged: it has no field that can hold another person's
words, so partner speech cannot reach the judge that guards automatic speech.

### 6.4 Device tiers

The app picks a tier at runtime from measured free memory and API availability (CA0-1), not
from a list of models.

| Tier | Devices | Model | What the user gets |
|---|---|---|---|
| A | iPadOS 26 or later with Apple Intelligence on: iPad mini (A17 Pro), iPads with M1 or later **[V]** | Apple's system model through the Foundation Models framework; no download | Everything. A refusal falls back to tier B if installed, else to "Unclear" |
| B | The same hardware on iPadOS 18, or with Apple Intelligence off | One 4-bit model through MLX, 1.7B to 3B class, chosen in CA0-2 | Everything, if the chosen model passes CA6-1 in both languages **[U]** |
| C | iPads without Apple Intelligence that can load a 1B-class model **[U]** | 1B-class model, or none | Captions if a recognizer runs, tone by Apple's sentiment score, rule-based tips, Choose only |
| D | The rest, including iPad (7th generation), which stops at iPadOS 18 **[V]** | None | Phrases, typing, history, speech output, copy and share |

Budgets to design for:

- **Context:** Apple's system model has 4,096 tokens per session, counting instructions,
  prompts, typed-output schemas and responses **[V]**. Each call uses a fresh session:
  instructions and schema 500, rolling summary 250, recent turns 900, output 250. Tier B uses
  the same budget so behaviour matches.
- **Memory:** developers report the per-app limit on 8 GB iPads fell from about 6 GB to about
  3 GB in iPadOS 26.4 and 26.5; Apple has not confirmed it **[R]**. Plan for 2.5 GB in total:
  recognizer about 0.6 GB **[U]**, model 1.2 to 2.2 GB, the rest for the app. The
  increased-memory entitlement is not available on every device **[R]**.
- **Latency (targets, none measured):** caption no more than 1 s behind speech with a
  streaming recognizer, or 1.5 s after a turn closes with a batch one; insight within 3 s of a
  closed turn for 9 in 10 turns; draft note within 1.5 s and never before Speak is enabled. The
  user's own reply path keeps the figures of `17` section 6.

### 6.5 Speech recognition and who spoke

- **Recognizer.** `SpeechTranscriber` on iPadOS 26 or later gives interim results **[R]**;
  Apple publishes no device list and says to check availability at runtime **[V]**; pt-BR is
  **[U]**. Parakeet TDT v3 is the baseline on 18: 25 European languages including Portuguese
  **[V]**, batch only, licence stated as CC-BY-4.0 in two places and as NVIDIA's open model
  licence in one **[R]**. Recognition of a person one metre from the iPad is unmeasured for
  every option. CA0-3 decides.
- **Who spoke,** cheapest first: (1) what the app spoke is the user's; (2) a turn the user
  opened by touch is the user's; (3) a level threshold set during setup, shown as "probably
  you"; (4) a streaming diarizer from FluidAudio, whose code is Apache 2.0 and whose model
  licences vary **[V]**; (5) "That was me" or "That was them" on any line, always available.
  Apple has no diarization API **[R]**. Comparing every voice with a stored voiceprint of the
  user is not planned for 1.0 (section 7.4, owner decision O14).
- If CA0-4 says no, captions are unlabelled except by rules 1, 2 and 5, "Waiting for: you"
  becomes "A question is open", and Balance moves to Later.

## 7. Safety and privacy design

### 7.1 Four classes of text

| Class | Examples | Content comes from | Spoken without a tap | Check |
|---|---|---|---|---|
| Own words | Heard text, typed text, phrases | The user | Yes, by the user's setting (`17` 7.4) | None. Never filtered |
| Rewrite | Rephrase; softer, firmer, shorter, clearer | The user's words of this turn | Yes in Quick and Live, when rules and judge pass | `17` section 7, unchanged |
| Suggestion | Reply starters, scripts, de-escalation and clarify sentences | The app; may use what others said | Never | Marked "suggestion"; library reviewed by H10 and H12 |
| Advice | Tips, notes, strip, "what might they mean", summary | The app | Not spoken | Closed vocabularies, restatement check, "Unclear" |

This replaces decision 19 and rule 6 of `17` section 13.4: what others said may inform advice
and suggestions. It may never add a fact to a sentence spoken as the user's, and it never
reaches the gate or the judge. The separation is in the types (section 6.3) and in a
decision-table test (CA1-6).

### 7.2 Advice that cannot censor

- Speak is enabled before any note arrives; a test asserts the order (CA1-5).
- A model refusal, guardrail error, timeout or unparseable answer shows "Unclear" or nothing.
  It never blocks the user's own words. Apple's system model checks input and output and can
  refuse; its permissive mode applies only to plain text, not to typed output **[V]**. Refusal
  rates on swearing, anger, medical and distress content are measured in CA0-2.
- A wording test fails the build if a tip, note or prompt contains a verdict word
  ("inappropriate", "wrong", "rude", "should have") or a condition name (CA1-4, CA1-5).
- De-escalation sentences never blame the user and always include leaving and asking for help.
- If the user says something about harm, the app does not report, diagnose or lecture. It
  offers the user's own "people I can contact" card, if they set one up.

### 7.3 Other people's data

| Data | Where | Kept until |
|---|---|---|
| Sound | Memory, a few seconds | Overwritten |
| Other people's words | Memory | End, "pause and clear", leaving the app, or device lock |
| Sound features and readings | Memory | End of session; no mood history |
| Summary | Local store, with the conversation | The user's retention setting; editable; one-tap delete |
| A voice sample or voiceprint of another person | Never | - |
| A pasted chat message | Memory | Chat mode is cleared; only the user's reply and the summary are saved |

Rules: a session starts only when the user starts it; a labelled indicator another person can
read is shown whenever analysis runs; one tap speaks a notice; anyone can pause and clear;
nothing runs in the background or on the lock screen; nothing leaves the device. The summary is
written from the user's side of what was discussed, with no label for a named person's feelings
or character. Summaries are encrypted at rest, sit behind the optional app lock, and are left
out of device backup by default (owner decision O9), because App Store guideline 5.1.3(ii) bars
personal health information in iCloud **[V]**.

### 7.4 Legal design choices, pending H11

- **Tone comes from the words; the sound channel reports only what is audible.** The EU AI Act
  defines emotion recognition as inference from biometric data, and summaries of the
  Commission's guidelines say inference from written text is outside the ban on emotion
  recognition at work and in education **[V, secondary]**. No screen, prompt or page says
  "angry", "sad" or "calm" about a voice. This is why Sound uses "Steady" where `17` used
  "Calm".
- The duty to tell people exposed to an emotion recognition system (Article 50(3)) has applied
  since 2 August 2026; high-risk duties for emotion recognition apply from 2 December 2027
  **[V, secondary]**. Whether this design is such a system at all is for the lawyer.
- **Recording laws** (several US states, German criminal law) may treat live transcription as
  recording even when nothing is saved **[R]**. The indicator, the spoken notice and a
  first-run statement that the user tells people are the design answer. No use on calls.
- **Voiceprints.** EU guidance on voice assistants advises against analysing every voice in a
  room to find the enrolled user, and voiceprint lawsuits exist in Illinois **[R]**. Hence no
  enrolment in 1.0.
- **Medical-device boundary.** Qualification turns on what is claimed **[R]**; App Store
  guideline 1.4.1 gives extra scrutiny to apps that "could be used for diagnosing or treating"
  **[V]**. Copy says "helps you follow conversations and say what you mean". It does not say
  treat, therapy, improve social skills or detect emotions, and it names needs, not conditions.
- **App Store.** Guideline 2.5.14 requires explicit consent and a clear visual or audible
  indication when using the microphone **[V]**.
- **Control by another person.** History and summaries could be used to watch the user. The
  app lock belongs to the user, there is no remote access, and nothing runs unseen.

## 8. Platform and model facts

| Fact | Status | Consequence |
|---|---|---|
| Foundation Models: on-device model, 4,096 tokens per session; guardrails on input and output; `guardrailViolation` and `refusal` errors; permissive mode is for plain text only; Apple updates the model with the OS and says to re-run prompt tests | **[V]** | Tier A needs a fallback and a refusal measurement; prompt tests rerun on each OS update |
| Apple Intelligence on iPad mini (A17 Pro) and iPads with M1 or later; Portuguese (Brazil) since iPadOS 18.4 | **[V]** search results of Apple pages | Matches the owner's hardware; check language support at runtime |
| iPadOS 27 exists, with a Core AI framework for running custom models and a Foundation Models protocol for other models | **[V]** Apple page; release on 14 September 2026 **[R]** | "26 extras" means 26 or later. No 27-only API in 1.0 (O11); CI is pinned to Xcode 26.6 (D1) |
| `SpeechTranscriber` pt-BR; behaviour at table distance | **[U]** | CA0-1, CA0-3 |
| No speaker diarization in Apple's speech API, including the 2026 sessions | **[R]** | Section 6.5 |
| `NLTagScheme.sentimentScore`: from -1.0 to 1.0, iPadOS 13 or later | **[V]**; Portuguese support **[R]** from a 2019 Apple session | Tier C tone, and a baseline to compare the model against |
| SoundAnalysis classes for laughter and shouting | **[U]** | Later feature only |
| `UIPasteControl` pastes with no permission alert (iPadOS 16 or later); reading the clipboard in code raises one | **[V]** | Chat mode uses the Paste button |
| `UIPasteboard` items can be local-only and can expire | **[V]**; expiry is reported not to reach a Mac **[R]** | Copy uses local-only |
| A keyboard extension has no microphone; it must work without full access and must not launch other apps | **[V]** guideline 4.4.1; microphone **[R]** | The keyboard, Later, offers saved text only |
| An app cannot read other apps' messages, hear the far side of a call, or start the microphone in the background | **[R]** | Not planned |
| iPadOS 26 windowing replaced Split View; the microphone next to another app | **[R]**; **[U]** | CA0-6 |
| MLX model sizes (4-bit): about 1.1 GB at 1.7B, 2.2 GB at 3B, 2.9 GB at 4B; licences differ | **[R]** | CA0-2 records licence and size before any download |
| Speech-emotion models: one common model is non-commercial; none ships with FluidAudio | **[R]**; FluidAudio **[V]** | Not used |

## 9. Roadmap

Where and Size as in `17` section 8 (S under half a day, M one to two days, L three to five).

### CA0: prove and decide (no product code)

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| CA0-1 | Capability probe app: free memory and the per-app limit, with and without the entitlement; `SpeechTranscriber` availability and locales; on-device `SFSpeechRecognizer` for en and pt-BR; Foundation Models availability and language; sentiment score for Portuguese; SoundAnalysis labels | A table in `evidence/` for the owner's Mac and iPad; every **[U]** row of section 8 it can answer is answered | Mac, Device | H1 | S |
| CA0-2 | Text assistant bench, section 12 row 2 | Table per model and language; one model named per tier, or a written no | Mac, Device | H2 licence record, first 40 items per language of CA1-9 | M |
| CA0-3 | Table-distance recognition bench, section 12 row 3 | Word error rate for the other speaker at 0.5, 1 and 1.5 m, time and memory, per recognizer | Device, Human | H1, consent wording | M |
| CA0-4 | Who spoke, on the CA0-3 recordings: rules 1 to 3 of section 6.5 against one diarizer. Extends R0-6 | Share of turns labelled correctly; share of other people's turns labelled as the user's; yes or no | Device | CA0-3, licence check | M |
| CA0-5 | Soak: 30 minutes of recognition, insight per turn and the reply path. Extends R0-4 | No termination; peak memory; thermal state; battery per 30 minutes; reply latency | Device | CA0-2, CA0-3 | M |
| CA0-6 | Beside a chat app on iPadOS 18 and 26: microphone, drag, copy, paste | Yes or no per item and per system | Device | H1 | S |
| CA0-7 | Legal brief (H11): `17` section 13.7 plus section 7.4 here, the summaries, and the words "school" and "work". Extends R6-1 | Written answers; approved notice and first-run text; where 1.0 may ship | Human | Owner decision O12 | M |
| CA0-8 | Advisers (H12): at least five neurodivergent adults and one speech and language professional review the tip library, labels and a screen mock | Written findings before CA2-2 is built | Human | Owner decision O12 | M |

### CA1: assistant core, pure Swift

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| CA1-1 | Contracts of section 6.3, fakes, change note on `17` section 4.2 | Contract tests; the UI target imports no Apple audio or model framework | Linux, CI | R1-1 | M |
| CA1-2 | `ConversationState`: recent turns, rolling summary, token budget, clear | A snapshot never exceeds the budget; after clear nothing is retrievable (test) | Linux | CA1-1 | M |
| CA1-3 | `TipPolicy` and tip library, en and pt-BR | Decision table: never more than one tip, none while composing, none in Simple, only enabled kinds; "Not helpful" lowers a kind | Linux, Human (H3) | CA1-1 | M |
| CA1-4 | Insight, restatement and summary prompts and parsers | Parser tests for every field and for garbage; refused or unparseable gives "unclear"; prompt snapshot holds no condition name | Linux, CI | CA1-1 | M |
| CA1-5 | `DraftNotes` with a closed vocabulary | Wording test of section 7.2; an event-order test shows Speak enabled before any note | Linux, CI | CA1-1 | M |
| CA1-6 | Output classes | No code path gives a suggestion to `AutoSpeakGate`; `FaithfulnessRequest` cannot hold another person's words (compile-time, plus a decision table) | Linux, CI | R1-8, R1-9 | S |
| CA1-7 | Sound features, smoothing, the "unclear" rule. This is R6-4 with the labels of section 5.2 | As R6-4 | Linux | R1-1 | M |
| CA1-8 | `SummaryKeeper` and retention | The stored record contains the summary and none of the source turns (file snapshot test) | Linux, CI | CA1-2, R1-8 | M |
| CA1-9 | Assist corpus: 150 conversation snippets per language with expected insight, plus must-not outputs (blaming, appeasing, masking pressure, verdict words) | Loads and validates; reviewed by a second person, an adviser (H12) and a native pt-BR speaker (H3) | Linux, Human | CA1-4 | L |

### CA2: the assistant on text (first build a tester can use; no microphone)

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| CA2-1 | History saves typed and suggested sentences (`PlaceholderCandidateSaving` in `ios/Vocalis/App/LiveComposition.swift`; P2-1); speak again | Hosted test: a typed sentence is in history after speaking and speaks again | CI | P0-2 | S |
| CA2-2 | Conversation screen with fakes: zones, levels, quiet screen | E2E-12 family; accessibility audit clean; greyscale screenshot test | CI | CA1-1, CA0-8 | L |
| CA2-3 | Chat mode: Paste button, insight, "what might they mean", reply starters, notes | E2E-13: paste, see what was asked, pick a starter, copy; a starter is never spoken without a tap | CI | CA2-2, CA1-4 to CA1-6 | M |
| CA2-4 | Copy, share and drag on every sentence | UI test; pasteboard item is local-only | CI | CA2-2 | S |
| CA2-5 | Setup card, goals, my points, scripts, support card, notice | UI tests; goals and tip choices persist | CI | CA2-2 | M |
| CA2-6 | Clarify, pause, exit, repair and de-escalation sets, en and pt-BR | Work with no model installed; reviewed (H3, H10) | CI, Human | P1-6 | S |
| CA2-7 | Model providers and tier selection; refusal fallback | Fake-driven tests for each tier and for refusal; the app builds for iPadOS 18 with the Apple provider behind an availability check | CI | P3-4, CA0-1, CA0-2 | L |
| CA2-8 | Device gate, text assistant | Section 12 row 2 thresholds met on the owner's iPad with the chosen model | Device, Human | CA2-3, CA2-7 | M |

### CA3: live conversation

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| CA3-1 | Session start and end, indicator, spoken notice, pause and clear, foreground only. This is R6-9 without "off by default" | E2E-15: indicator present in every state where analysis runs; nothing restarts by itself | CI | CA2-2, R2-1 | M |
| CA3-2 | Captions from continuous recognition; speaker attribution; "That was me" | Fixture audio gives the expected lines and labels; no caption text on disk | CI, Device | R2-2, R2-3, CA0-3, CA0-4 | L |
| CA3-3 | Live insight: what was asked, waiting, topic, catch-up, what might they mean | Fake-driven UI tests; a stale insight never replaces a newer one | CI | CA3-2, CA1-4 | M |
| CA3-4 | Tips and the de-escalation set, live | A tip appears only at a turn boundary (event-order test) | CI | CA3-3, CA1-3 | M |
| CA3-5 | Reply area: the three modes with notes and "different words" | E2E-09 to E2E-11 of `17` still pass on this screen | CI | R2-4, R2-8, CA1-5 | M |
| CA3-6 | Tiers C and D | Each tier's screen has no dead control; simulator covers D | CI | CA2-7 | M |

### CA4: tone and sound

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| CA4-1 | Sound strip. This is R6-6 with acoustic labels | As R6-6 on the R6-3 set | Linux, Device | CA1-7, R2-2, R6-3 | M |
| CA4-2 | Tone strip. This is R6-7, with the model compared against Apple's sentiment score | As R6-7, per language | CI, Device | CA3-2, R6-3 | L |
| CA4-3 | Strip display. This is R6-10 inside the top strip | As R6-10 | CI, Human (H5) | CA2-2 | M |

### CA5: after

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| CA5-1 | Summary on End: stored, marked as made by the app, editable; "last time" on the setup card | E2E-14: after End the summary is in history and no source turn is on disk | CI | CA1-8, CA3-2 | M |
| CA5-2 | Conversations in history: speak again, save as phrase, delete one or all, retention setting, app lock | UI tests; delete-all leaves no conversation file | CI | CA2-1, P5-2 | M |
| CA5-3 | Share a summary or draft; confirm when it holds other people's words | UI test | CI | CA5-1 | S |

### CA6: gates for 1.0

| ID | What | Acceptance | Where | Deps | Size |
|---|---|---|---|---|---|
| CA6-1 | Assist quality on the real model, per tier and language, over CA1-9 | Zero must-not outputs; typed output parses for at least 99%; "what was asked" judged correct by two reviewers for at least 90%; no summary states something absent from its turns | CI or Mac, Human | CA1-9, CA2-7 | M |
| CA6-2 | Privacy: file snapshot and ten-minute network audit of a live session | No other person's words on disk; zero requests; logs hold no content | CI | CA3-2, CA5-1 | S |
| CA6-3 | Review with users (H12). This is R6-11 | Ship, change or stop, in writing | Human | CA3-4 on a device | M |
| CA6-4 | Legal sign-off (H11) for regions, notices and store and page copy | Written | Human | CA0-7 | M |
| CA6-5 | Device gate. This is R6-12 with the assistant running | Reply figures of `17` section 6 still met; no termination on 8 GB; owner's signature | Device, Human | CA3, CA4, CA0-5 | M |

## 10. Order, releases and size

- **Start now, no owner input, on Linux:** CA1-1 to CA1-8, the first slice of CA1-9, CA2-1,
  CA2-6, and the document changes of section 11, beside R1.
- **Needs the owner's Mac and iPad:** all of CA0. CA0-1 and CA0-2 need no recordings and no
  legal answer, so they come first.
- **Critical path to a tester using the assistant on text:** P1-1, P1-2, P3-1, P3-4, H2,
  CA0-1, CA0-2, CA1, CA2. It needs no microphone and no data about other people.
- **Critical path to the live screen:** the above, then CA0-3, CA0-4, R2-1 to R2-3, CA3, CA5,
  CA6. CA0-4 is the step most likely to say no; section 6.5 says what ships then.
- Tone and Sound (CA4) do not block 1.0 (owner decision O7).
- **Releases:** Beta A (no model) gains CA2-1, CA2-4 and CA2-6. Beta B becomes the text
  assistant (CA2). Beta C adds the live screen with Choose. Beta D adds Quick, Live, Tone and
  Sound as their gates pass. 1.0 follows CA6 and P5.
- **Size:** 42 steps: 8 S, 29 M, 5 L. That is roughly 45 to 90 working days of effort on top
  of the `P` and `R` steps they depend on. It is not a calendar estimate: CA0, CA2-8 and CA6
  wait on devices, recordings and outside people.

## 11. Changes to existing documents and tickets

Not applied by this commit.

| File | Change |
|---|---|
| `01-product-definition.md` | Vision: section 1 here. Target users: add the person who speaks aloud and wants help following conversations, as a primary user. Jobs: add "help me follow what is being said", "tell me what I am being asked", "give me words when it gets tense", "let me send it as a message". Principles: add the rules of section 3; extend principle 9 to "no score of the user". Scope: the assistant is P0; move FR-041, FR-042 and FR-052 out of Later. Non-goals: remote monitoring, reading other apps, call audio. Assumptions: replace "8 GB iPad" with the tiers. Metrics: drop anything that scores the user |
| `02-requirements.md` | The FR-112 to FR-114 proposed in `17` are rewritten: the conversation view is the main screen and runs in a session the user starts; other people's words stay in memory and only a summary is stored. New: FR-115 captions; FR-116 what was asked, waiting, topic, catch-up; FR-117 one tip, kinds chosen by the user, never blocking; FR-118 ready sentences with no model; FR-119 "how this may land" notes; FR-120 different words; FR-121 reply starters never spoken without a tap; FR-122 Chat mode, copy, share, drag; FR-123 setup card, goals, points, scripts; FR-124 summary, retention, edit, delete; FR-125 history of typed, heard and spoken with speak-again; FR-126 detail levels and quiet screen; FR-127 device tiers; FR-128 speaker attribution with correction. NFR-061 assistant latency; NFR-062 advice wording; NFR-063 other people's data lifecycle; NFR-064 assist quality gate; NFR-065 a model refusal never blocks own words. FR-043 points to FR-119. FR-052 becomes a free label, P0. NFR-040 becomes the tier table. NFR-050 adds "no score" |
| `11-version-map.md` | The tag `v1.0.0-mvp` moves from V8 to the last gate. New versions after V7, in order of risk: V9 assistant on text (CA1, CA2), V10 listening and the live screen (R1, R2, CA3, CA5), V11 Quick and Live (R3), V12 tone and sound (CA4), V13 atypical speech (R4); V8 hardening runs last and includes CA6. E2E-12 conversation screen, E2E-13 Chat mode, E2E-14 summary and history, E2E-15 session privacy. The V5 line on tone hints points to CA1-5. "What does not count as done" adds: an assistant feature shown without its gate |
| `17-roadmap-to-original-vision.md` | Decision 17: superseded, in 1.0. Decision 19 and section 13.4 rule 6: replaced by section 7.1 here. Section 13.5: "off by default" becomes "starts with a session"; "not used for the user's sentences" becomes the class rule. Section 7.1 principle 3 stays for the gate; advice is a separate channel. Section 7.2 check 5 and R0-6: now a 1.0 spike (CA0-4). Section 13.6 intensity words: section 5.2 here. Decision 16: tone and sound as section 7.4; the summary is the one thing kept. `VocalisMood` becomes `VocalisAssist`. R6-1, R6-4, R6-6, R6-7, R6-9, R6-10, R6-11, R6-12 are carried by CA0-7, CA1-7, CA4-1, CA4-2, CA3-1, CA4-3, CA6-3, CA6-5; R6-5 by CA1-5; R6-8 by CA3-3 and CA5-1; R6-2 by CA0-2 to CA0-4. R5-3 is done by CA1-2. Section 12: order as section 10 here |
| `14-human-gates.md` | Add H9 to H12, which `17` uses and the register lacks. H10 also reviews tips and de-escalation sentences. H11 and H12 are required for the 1.0 tag |
| `16-production-plan.md`, `09` | New decisions: the assistant is the product; four classes of text; tiers; the app's first destination is Conversation. D29 releases as section 10 |
| `03`, `04`, `05`, `06`, `07`, `00`, `HANDOFF.md`, `README.md` | As `17` section 10, with `VocalisAssist`, the tiers, the data table of section 7.3, the screen of section 4, and the glossary terms session, tip, note, suggestion, summary |
| `tickets/V1-shell.md` | Conversation is the first destination; Communicate becomes its "My reply" zone and stays reachable for typing alone |
| `tickets/V2`, `V3` | Conversation records in the store; history lists typed, heard and spoken (CA2-1) |
| `tickets/V5-personalization-ptbr.md` | The tone-hint ticket becomes draft notes (CA1-5); goals and tip choices join Personalize; the partner label; as `17`, the personal instructions and the ranker |
| `tickets/V6-speech-stt.md` | As `17`, plus: recognition runs for a whole session, not only the user's turn; the transcript review screen stays for push-to-talk only |
| `tickets/V7-model-manager-offline.md` | A tier with Apple's system model shows "no download needed"; manifests per tier; recognizer and diarizer artifacts with licence records |
| `tickets/V8-mvp-hardening.md` | Delete-all, app lock, export and the privacy summary cover conversations and summaries; summaries are left out of export and backup by default; the manual audit covers the conversation screen |
| `tickets/` | New `V9` to `V13` files as above, replacing the four files proposed in `17`. `POST-MVP-backlog.md`: remove FR-041, FR-042, FR-052; add rehearsal, share into Vocalis, the keyboard, follow-ups, reflection. Rebuild `tickets.json` and `state.json` with `scripts/swarm/tickets.py` |
| `index.html`, `translations.js` | Owned by the landing page work. Copy follows section 7.4: follow conversations and say what you mean; no claim to read feelings; "school" and "work" only after H11 (O8) |

## 12. What the first prototypes must prove

Run on the owner's Mac first where possible, then on the iPad. Each ends in a short result
under `evidence/`. Pass marks are proposals.

| # | Prototype | Question | Pass | If it fails |
|---|---|---|---|---|
| 1 | Capability probe (CA0-1) | What do this Mac and this iPad actually offer? How much memory may the app use? | The table exists | Nothing to fail; it sets the tier and the memory budget |
| 2 | Text assistant (CA0-2): 60 messages per language, including swearing, anger, medical and distress content, sarcasm and figures of speech; Apple's model and two MLX candidates | Can a small on-device model say what was asked and how it reads, in en and pt-BR, without inventing or refusing? | Typed output parses for 99%; "what was asked" correct for 90% (two reviewers); no invented fact; every refusal falls back cleanly; insight within 3 s for 9 in 10 on the iPad; fits the memory found in row 1 with a recognizer loaded | Try the next model size; if none passes, 1.0 gives captions, phrases and rule-based tips, and the owner is asked |
| 3 | Recognition at table distance (CA0-3): ten two-person conversations per language | Can the iPad's microphone caption the other person well enough to read? | Word error rate for the other speaker at 1 m no worse than 20% in a quiet room, per language | An external microphone as a recommendation; captions marked "may be inaccurate"; the live screen waits |
| 4 | Who spoke (CA0-4) | Can the app tell the user's voice from another person's? | 95% of turns labelled correctly, and no other person's turn offered for automatic speech | Section 6.5 fallback; Live stays behind its gate |
| 5 | Soak (CA0-5) | Does it last a real conversation? | 30 minutes, no termination, thermal state below serious, reply latency within `17` section 6 | Analyse fewer turns; a smaller model; captions only on battery saver |
| 6 | Beside a chat app (CA0-6) | Does the microphone keep working next to another app; do drag and copy work? | Yes or no | Chat use is text only |

Rows 1 and 2 need no recordings and no legal answer.

## 13. Owner decisions

Numbered `O` so they do not collide with the decisions of `17`.

| # | Question | Recommendation | Alternative |
|---|---|---|---|
| O1 | How is "appropriate or not" shown? | As "how this may land": a description, never a verdict, never blocking | A stronger "this may not be appropriate" label, which works against "do not censor" |
| O2 | May what others say inform tips and reply suggestions? (changes decision 19) | Yes, with the four classes of section 7.1 | No: tips could only react to sound and to the user's own words |
| O3 | "Show them or fix them": may Quick or Live change wording by themselves because the conversation is tense? | Not in 1.0. The app offers "softer" and the others in one tap | Yes, as an opt-in. It is automatic masking and needs H10 and H12 first |
| O4 | Who writes the tips? | A reviewed library, chosen by the situation the model detects | The model writes them: more varied, and able to produce the stereotyped advice of section 3 |
| O5 | Comments on what the user already said aloud | In review only, on request | Live, as an opt-in, after H12 |
| O6 | If voices cannot be told apart (CA0-4) | Ship with unlabelled captions, "That was me", and "A question is open" | Hold the live screen until it works |
| O7 | If Tone or Sound miss their marks (CA4), or Live misses its bar (`17` decision 10) | Ship 1.0 without the part that failed and add it when it passes | Hold 1.0 |
| O8 | Words for the sound channel, and "school" and "work" on the page | Audible facts only, everywhere. Keep "school" and "work" off the page until H11 answers | Feeling words from the voice, which is the case the EU rules target |
| O9 | Summaries: how long, and backup | Kept until the user deletes them, as the owner asked, with a setting for a shorter time or "never keep"; left out of backup until H11 answers; app lock offered at setup | A 30-day default; or included in backup like the phrase bank (D16) |
| O10 | Older iPads | Ship tiers C and D as described; test on one pre-M1 iPad if the owner can borrow one | Support only tiers A and B at first |
| O11 | iPadOS 27 features | None in 1.0; look at Core AI after 1.0 | Move the toolchain now, which changes D1 |
| O12 | Reviewers: lawyer (H11), safety reviewer (H10), advisers (H12) | Name them now; none of the live features reaches an outside tester before them | Owner review only, which this plan advises against |
| O13 | Is Conversation the app's first screen? | Yes; typing and phrases stay one tap away | Keep Communicate first and add Conversation as a tab |
| O14 | Enrol the user's voice to tell voices apart | Not in 1.0 | Yes, after H11 answers the voiceprint question |

## 14. Sources

Read or searched on 2026-12-23. Model cards on `huggingface.co`, Apple support pages and the
legal texts themselves were not opened (the reviews report those hosts as blocked); they were
seen through search results and law-firm summaries only.

Verified here:

- Foundation Models safety, guardrails and refusals: https://developer.apple.com/documentation/foundationmodels/improving-the-safety-of-generative-model-output
- Context window: https://developer.apple.com/documentation/technotes/tn3193-managing-the-on-device-foundation-model-s-context-window
- iPadOS 27 and Core AI: https://developer.apple.com/ipados/whats-new/
- Apple Intelligence devices and languages (search results only): https://support.apple.com/121115 and https://www.apple.com/newsroom/2025/03/apple-intelligence-features-expand-to-new-languages-and-regions-today/
- `SpeechTranscriber` device support: https://developer.apple.com/forums/thread/802863
- Sentiment score: https://developer.apple.com/documentation/naturallanguage/nltagscheme/sentimentscore
- Paste button: https://developer.apple.com/documentation/uikit/uipastecontrol ; pasteboard options: https://developer.apple.com/documentation/uikit/uipasteboard/optionskey
- App Review guidelines 1.4.1, 2.5.14, 4.4.1, 5.1.3(ii): https://developer.apple.com/app-store/review/guidelines/
- FluidAudio: https://github.com/FluidInference/FluidAudio
- Parakeet TDT v3 languages and licence statements: https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3 and https://build.nvidia.com/nvidia/parakeet-tdt-0_6b/modelcard (search results only)
- iPad (7th generation) and iPadOS 26: https://www.macrumors.com/2025/06/09/ipados-26-compatible-ipads/
- EU guidelines on emotion recognition, summaries: https://cms.law/en/bgr/legal-updates/eu-commission-issues-guidelines-on-prohibited-ai-practices-part-ii
- AI Act dates after the 2026 changes: https://www.ropesgray.com/en/insights/viewpoints/2026/08/102nfqm/you-talkin-to-me-operationalising-the-eu-ai-acts-transparency-obligations and https://www.paulweiss.com/insights/client-memos/next-stop-on-the-digital-omnibus-ai-act-reforms-and-new-commission-guidance

Reported, not re-checked:

- Memory limit on 8 GB iPads: https://developer.apple.com/forums/thread/826325
- No diarization in Apple's API: https://developer.apple.com/forums/thread/829621
- `SpeechAnalyzer`: https://developer.apple.com/videos/play/wwdc2025/277/
- iPadOS 27 release date: https://9to5mac.com/2026/09/09/ipados-27-will-be-launched-on-september-14/
- Sentiment languages: https://developer.apple.com/videos/play/wwdc2019/232/
- Keyboard and microphone: https://developer.apple.com/forums/thread/742601 ; background recording: https://developer.apple.com/forums/thread/774784 ; calls: https://developer.apple.com/forums/thread/770698
- iPadOS 26 windowing: https://9to5mac.com/2025/06/09/psa-iPadOS-26-removes-split-view-and-slide-over-multitasking-features/
- Model sizes and licences: https://resources.rework.com/tools/ai-data-infra/best-small-language-models-2026 ; speech-emotion licence: https://github.com/audeering/w2v2-how-to
- Recording law: https://justia.com/50-state-surveys/recording-phone-calls-and-conversations and https://www.gesetze-im-internet.de/stgb/__201.html
- Voice assistants and voiceprints: https://www.edpb.europa.eu/system/files/2026-12/edpb_guidelines-at-a-glance_virtual_voice_assistants_en.pdf and https://www.americanbar.org/groups/litigation/resources/newsletters/class-actions-derivative-suits/voiceprints-ai-bipa-new-trends-biometric-privacy-litigation/
- Medical-device guidance: https://health.ec.europa.eu/latest-updates/update-mdcg-2019-11-rev1-qualification-and-classification-software-regulation-eu-2017745-and-2025-06-17_en
- Language models and autistic users: https://arxiv.org/html/2601.12690 and https://arxiv.org/html/2601.17946v1 ; camouflaging: https://pmc.ncbi.nlm.nih.gov/articles/PMC7502035
- Autism technology and deficit framing: https://link.springer.com/article/10.1007/s10803-021-05392-z ; aphasia practice: https://www.aphasia.ca/?p=20618
