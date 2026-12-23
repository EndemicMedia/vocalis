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

Reviewed and revised the same day. The review found that the plan was too large for one
release, that the tone and style reading (the owner's main item) could be left out of 1.0, that
some steps could not start in the order given, and that a few claims were stronger than the
evidence. Section 10.1 now names the smallest first release, called the core. Section 15 lists
every change the review made. Owner decisions recorded in `17` are unchanged; where the review
proposes to change one, it is a new question in section 13 and the recorded decision stands
until the owner answers.

## 1. Vision

The owner's order of importance, which is now the order of the product and of its main screen:

1. **Understand the conversation.** See what was said, what was asked, how the conversation is
   going (its tone and style), and whether someone is waiting for an answer.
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

The second way is the least certain. If CA0-4 says no, that user still gets captions, what was
asked, tone and style, tips and ready sentences, but the app cannot tell which lines were
theirs, so it cannot comment on what they said aloud (owner decisions O5 and O6). In every way
of use, a reply written in the app can be spoken by the app, copied, or read and said by the
user.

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
| Top strip, "The conversation" | Up to four items: Speaking now (someone is speaking, or it is quiet; from sound level, no model), Tone and style (from the words), Waiting ("a question is open", or who is waiting), Sound (louder, faster, overlapping; shown only if CA4-1 passes) | Each state has its own word and shape and stays distinct in greyscale. A reading holds for a minimum time and fades between states. Tap an item for the line that led to it. Colour only repeats the word; red is not used |
| Centre, "What was said" | Captions, newest last. The last question or request is pinned as "What was asked", in the other person's own words | Large type. The user's and other people's lines differ by position and label. Tap a line for "What might they mean?", "That was me" or "That was them" |
| Side card, "One tip" | Nothing, or one tip with "Why?" and "Not helpful" | Changes only at a turn boundary. Never while the user speaks or writes |
| Bottom, "My reply" | Talk and type, the mode (Choose, Quick, Live), options with a "how this may land" note, own words first. Each option has Speak, Copy and "I will say it" | Stop always visible. Never covered by another zone |
| Fixed edge row | Pause listening, "I need a moment" phrases, the listening indicator another person can read, End | No model needed. Reachable by Switch Control |

Load controls:

- **Two detail levels** in 1.0, picked in first run and switched in one tap: Simple (captions,
  what was asked, Waiting, reply) and Standard (adds the strip and the tip). A third level with
  topic and longer reasons is Later: each level multiplies the screens to test.
- **Quiet screen:** one tap leaves only captions and the reply area.
- Each strip item and each kind of tip can be hidden.
- VoiceOver reads the strip as one element on request and announces no change by default.

A **session** is one conversation. The user starts it, optionally with a label for who it is
with, and ends it. Listening is never on at launch and never restarts by itself.

## 5. Feature catalogue

The Release column says:

- **Core:** 1.0 does not ship without it (section 10.1). Where a core item has a gate, the
  row says what happens if the gate fails.
- **1.0 if:** planned and built for 1.0, shown to users only when the named gate passes.
  Whether 1.0 waits for it is owner decision O7 or O15.
- **After core:** built once the core gates pass. It is in 1.0 if it is ready by then, and
  otherwise in the first update.
- **Later:** after 1.0. **Not planned:** section 8 says why.

### 5.1 Before

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| Setup card | Who (a free label, no identification), today's goal, which kinds of tip | Core | CA2-5 |
| Partner notice and support card | One tap speaks or shows "I use this app to follow conversations"; a full-screen "Please give me time" card | Core, wording after H11 | CA2-5, CA3-1 |
| People I can contact | A card the user fills in; offered when the user asks for help (section 7.2) | Core | CA2-5 |
| My points | A short checklist kept on screen; tap to speak or tick | After core | CA2-9 |
| Scripts | Openers, requests, refusals and exits for the goal, written by the model, editable, saved as phrases | After core | CA2-9 |
| Last time | The stored summary for this label | After core | CA5-1 |
| Rehearsal with the app as the other person | - | Later | - |

### 5.2 During: understanding

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| Captions | Large text of what was said, in memory only | Core. If CA0-3 fails, section 12 row 4 says what ships | CA3-2 |
| Speaking now | A mark that shows someone is speaking, or that it is quiet. From sound level; no model, no words | Core | CA3-2 |
| What was asked | The last question or request, pinned in the other person's own words, and whether a reply seems expected | Core | CA3-3 |
| Tone and style | Tone: Positive, Negative, Neutral, Mixed or Unclear. Style: Formal, Casual, Playful or Unclear. Both from the words, with the line that led to the reading | Core. This is the owner's main item. If CA4-2 fails, 1.0 waits and the owner is asked (O7) | CA4-2, CA4-4 |
| Waiting | "A question is open". "Waiting for: you" when the app knows who spoke | Core for the first; 1.0 if CA0-4 passes for the second | CA3-3 |
| What might they mean? | For one line, on request: plainer wording, possible readings, a flag for a likely joke or figure of speech, and "ask them" | 1.0 if the readings check of CA6-1 passes; else only the "ask them" sentences | CA3-3 |
| Catch me up | Two or three lines on the last minutes, on request. It shows the running summary | 1.0 if the summary check of CA6-1 passes | CA3-3 |
| Sound | Steady, Louder, Faster, Overlapping or Unclear, compared with the start of the session | 1.0 if CA4-1 passes; else hidden. Not core: its gate needs the labelled recordings of R6-3 | CA4-1 |
| Topic; Balance ("You have spoken most of the last two minutes", only if asked for) | - | Later | - |
| Laughter and other sound events | - | Later | - |

### 5.3 During: tips and ready sentences

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| One tip | A reviewed sentence chosen for what just happened ("They asked twice. A short answer may help.") | Core | CA1-3, CA3-4 |
| De-escalation set | Always one tap away, and offered when Tone turns Negative: acknowledge, slow down, ask for a pause, state a boundary, leave, ask for help | Core. Offered because voices are louder only after H11 (section 7.4) | CA2-6, CA3-4 |
| Clarify, pause, exit and repair phrases | "Can you say that another way?", "I need a minute", "I am leaving now", "That came out harsher than I meant" | Core, with no model | CA2-6 |
| Parked thought; discreet haptic cue | - | Later | - |

### 5.4 During: my reply

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| Choose | Talk or type, see options with the user's own words first, tap one | Core | R2, CA3-5 |
| Quick, Live | As `17` section 3 | 1.0 if each passes its gate in `17` section 7.5. Owner decision 1 puts both in 1.0; O15 asks whether 1.0 waits for them | R3 |
| How this may land | A note on each option: "direct", "warm", "short", "may sound sharp after what they said" | Core | CA1-5 |
| Different words | One tap: softer, firmer, shorter, clearer. Own words stay first | Core | CA3-5 |
| Speak, Copy, or "I will say it" | Each option can be spoken by the app, copied, or shown large for the user to say aloud | Core | CA3-5, CA2-4 |
| Help with speech the recognizer finds hard | `17` phase R4: scoring on real recordings, personal vocabulary | After core. No accuracy claim before R4-1 has numbers | R4 |
| Reply starters | Two or three drafts that answer the waiting question, marked as suggestions | After core; never spoken without a tap | CA2-9 |
| Note on something already said aloud | In review only | Later, after H12 | - |

### 5.5 After, and chat

| Feature | What the user gets | Release | Step |
|---|---|---|---|
| History and speak again | Everything typed, heard as the user's, and spoken; tap to speak again or save as a phrase | Core | CA2-1, CA5-2 |
| Summary | Topic, what was agreed, what the user promised, open questions. Marked as made by the app and possibly wrong; editable; deletable | Core. If the summary check of CA6-1 fails, the record keeps only the user's own lines and the owner is asked | CA5-1 |
| Copy and share | On every sentence and every reply option, with a "Copied" confirmation | Core | CA2-4 |
| Chat mode | Paste a received message; see what was asked and its tone and style; write or dictate a reply with notes and different words; copy it out | Core | CA2-3 |
| Beside a chat app | Vocalis in a window next to it | Core for text. Live listening there only if CA0-6 shows the microphone keeps working | CA0-6 |
| Drag a sentence out; share a summary or draft with someone the user chooses (asks first if it contains other people's words) | - | After core | CA2-4, CA5-3 |
| Follow-ups to Reminders; reflection ("what I might try") | - | Later, after H12 | - |
| Share into Vocalis; Shortcuts action; Vocalis keyboard (saved text only) | - | Later | - |
| Reading other apps' chats; hearing phone or video calls; listening in the background; anything that reports to another person without the user sending it | - | Not planned (section 8) | - |

## 6. Architecture and on-device pipeline

### 6.1 Modules

Additions to `17` section 4.1. Everything in the first row is pure Swift and runs on Linux.

| Module | Change | Contents |
|---|---|---|
| `VocalisAssist` | New package target. Replaces the planned `VocalisMood`, whose contents move here | `ConversationState`, `InsightParser`, `TipPolicy` and the tip library, `DraftNotes`, `SummaryKeeper`, sound features, smoothing, the "unclear" rule |
| `VocalisContracts` | Extend | `ConversationTurn`, `TurnInsight`, `Tip`, `DraftNote`, `AssistGoal`, `AssistantModel`, `DeviceTier`, `ConversationRecord`, the output classes of section 7.1 |
| `VocalisAI` | Extend | Insight, restatement and summary prompts (en, pt-BR); `AssistantModel` providers: the MLX runtime of P3-4 first, Apple's system model second (O16) |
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
    -> AssistantModel.insight()  -> TurnInsight: asked (a pointer), reply expected, tone, style, situation
    -> TipPolicy (rules, the user's goal and tip choices) -> no tip, or one reviewed tip
each of the user's options:  DraftNotes -> note (never delays Speak)
the user's own turn:  17 section 4.5 unchanged -> rules -> judge -> gate -> speak
every few turns:  SummaryKeeper updates the rolling summary; on End it is saved, the turns are cleared
```

Rules of the pipeline:

- **One model, one job at a time.** Priority: the user's reply path, then draft notes, then
  insight for another person's turn, then the summary. Lower jobs are cancelled when a higher
  one arrives. Every result carries a turn ID and a stale result is dropped. In a quick
  exchange this can starve the insight job, which is the product's first purpose; CA0-5
  measures the share of insight jobs cancelled or stale, and section 12 row 6 sets a limit.
- **"What was asked" is picked, not written.** The model points at a sentence of the other
  person's turn; the app shows that sentence as it was recognised. A pointer that does not
  match the turn is dropped. This cannot add a fact and needs no second model call. Plainer
  wording is given only on request ("What might they mean?").
- **The model classifies; reviewed text advises.** `TurnInsight.situation` is one of a closed
  list (question waiting, asked twice, tone turned negative, possible figure of speech, topic
  changed). Three more wait for their conditions: long turn of mine needs CA0-4, and louder
  and overlapping need the answer of H11 (section 7.4). `TipPolicy` maps it to a sentence from
  a library reviewed by H10 and H12. The model does not write advice in 1.0 (owner decision O4).
- **Closed vocabularies.** Tone, style, Sound and draft notes are enumerations with reviewed
  wording. Apple recommends restricting output to predefined options for safety **[V]**. On
  Apple's system model that means typed output, which always runs the default guardrails; the
  permissive setting Apple documents for "sensitive source material" such as chat messages
  with profanity works only for plain text **[V]**. So on tier A the insight call is tried
  both ways in CA0-2: typed output, and plain text in permissive mode read by `InsightParser`,
  which maps anything outside the vocabulary to "Unclear".
- **Free text the model does write** (what might they mean, catch-up, summary, reply starters,
  scripts) is gated before release by reviewers (CA6-1), is marked as written by the app, and
  while the session lasts is shown beside the original line, never instead of it. A check at
  run time, "does this say only what the source says?", uses the judge model of `17` section
  7.3 through a separate request type whose answer cannot be read by `AutoSpeakGate`. It costs
  a second model call per item and needs R1-8, so it is added with Quick, not with the core;
  until then these items are released only if CA6-1 passes for them (section 5).
- **The summary is kept up to date during the session,** so ending a session, locking the
  device or reaching the clearing time of section 7.3 needs no model call: the latest summary
  is saved and the turns are cleared. Whether a model can run after the app leaves the
  foreground is **[U]**.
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
  var asked: SentenceRef?                   // a sentence of the source turn, never new text
  var replyExpected: Bool?
  var tone: Tone?                           // from the words only
  var style: Style?                         // formal, casual, playful, unclear; words only
  var situation: Situation?                 // closed list; drives TipPolicy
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
words, so partner speech cannot reach the request that guards automatic speech. The same judge
model may later check restatements of other people's words, through a different request type
(section 6.2); what is kept apart is the request and its verdict, not the model.

### 6.4 Device tiers

The app picks a tier at runtime from measured free memory and API availability (CA0-1), not
from a list of models.

| Tier | Devices | Model | What the user gets |
|---|---|---|---|
| A | iPadOS 26 or later with Apple Intelligence on: iPad mini (A17 Pro), iPads with M1 or later **[V]** | Apple's system model through the Foundation Models framework; no download; expected to run outside the app's memory, which CA0-1 measures **[U]** | The same features as tier B, if it passes the same gates. A refusal falls back to tier B if installed, else to "Unclear". Added to 1.0 only if CA0-2 names it (owner decision O16) |
| B | The same hardware on iPadOS 18 or later | One 4-bit model through MLX, 1.7B to 3B class, chosen in CA0-2 | Everything in the core, if the chosen model passes CA6-1 and CA4-2 in both languages **[U]**. Built first: iPadOS 18 needs it and rephrasing already uses it (P3-4) |
| C | iPads without Apple Intelligence that can load a 1B-class model **[U]** | 1B-class model, or none | After core. Captions if a recognizer runs, tone by Apple's sentiment score, rule-based tips, Choose only |
| D | The rest, including iPad (7th generation), which stops at iPadOS 18 **[V]** | None | Core. Phrases, ready sentences, typing, history, speech output, copy and share. This is the minimum the owner recorded for older iPads. After core: captions as well, if CA0-3 shows Apple's on-device recognizer is good enough there **[U]** |

The core must pass on one model path on the owner's iPad. A second path is added when it passes
the same gates, because each path doubles the quality runs of CA6-1 and CA4-2, and Apple says
its model changes with OS updates and prompts must be tested again **[V]**. The tension is
real: tier A costs the app no memory and no download, and tier B is the only one the project
can pin and test. The tense, angry or medical content this product exists for is also the
content a guarded model is most likely to refuse, so tier A's refusal rate on such content
(CA0-2) decides whether it can be the only model on a device.

Budgets to design for:

- **Context:** Apple's system model has 4,096 tokens per session, counting instructions,
  prompts, typed-output schemas and responses **[V]**. Each call uses a fresh session:
  instructions and schema 500, rolling summary 250, recent turns 900, output 250. Tier B uses
  the same budget so behaviour matches. Apple's `tokenCount(for:)` measures it on iPadOS 26.4
  or later **[V]**.
- **Memory:** developers report the per-app limit on 8 GB iPads fell from about 6 GB to about
  3 GB in iPadOS 26.4 and 26.5; Apple has not confirmed it **[R]**. Plan for 2.5 GB in total:
  recognizer about 0.6 GB **[U]**, model 1.2 to 2.2 GB, the rest for the app. A 3B model with
  a downloaded recognizer does not fit that plan; a 1.7B model does. The increased-memory
  entitlement is not available on every device **[V]**, and one developer reports it worked in
  a development build and not in the App Store build **[R]**, so CA0-1 measures a TestFlight
  build as well.
- **Latency (targets, none measured):** caption no more than 1 s behind speech with a
  streaming recognizer, or 1.5 s after a turn closes with a batch one; insight within 3 s of a
  closed turn for 9 in 10 turns; draft note within 1.5 s and never before Speak is enabled. The
  user's own reply path keeps the figures of `17` section 6.

### 6.5 Speech recognition and who spoke

- **Recognizer.** Three candidates, compared in CA0-3:
  1. Apple's older `SFSpeechRecognizer` with `requiresOnDeviceRecognition`, on iPadOS 18 and
     later. No download managed by the app, no licence to record, results as the person
     speaks. Apple's page says on-device requests "won't be as accurate" and plans for a
     one-minute limit on audio **[V]**; a 2019 Apple session says the limits do not apply on
     device and lists Brazilian Portuguese **[R]**; a developer reports it fails until the
     dictation language is downloaded in Settings **[R]**. This candidate was missing from the
     first version of this plan and is the cheapest way to captions on iPadOS 18.
  2. `SpeechTranscriber` on iPadOS 26 or later, with interim results **[R]**. Apple publishes
     no device or language list and says to check at runtime **[V]**; pt-BR is **[U]**, and
     one developer reports a language listed as supported that then failed **[R]**.
  3. Parakeet TDT v3 on 18 and later: 25 European languages including Portuguese **[V]**,
     batch only, so captions appear after a turn closes. Its Portuguese training data is
     reported to be European, not Brazilian **[R]**. The licence is stated as CC-BY-4.0 in two
     places, as NVIDIA's open model licence in one, and as non-commercial on one third-party
     copy **[R]**; no download before H2 reads the model card itself.

  Recognition of a person one metre from the iPad is unmeasured for every option.
- **The app's own voice.** While the app speaks, capture is paused (half-duplex, R0-7 of
  `17`), so its speech is never captioned as another person's.
- **Who spoke,** cheapest first: (1) what the app spoke is the user's; (2) a turn the user
  opened by touch is the user's; (3) a level threshold set during setup, shown as "probably
  you"; (4) "That was me" or "That was them" on any line, always available. The core uses only
  these four. Apple has no diarization API **[R]**.
- **Not in the core:** a streaming diarizer from FluidAudio (code Apache 2.0, model licences
  vary and are stated differently in different places **[R]**). A diarizer computes a voice
  signature for every person it hears, in memory. That is close to what section 7.4 says to
  avoid, so it is measured in CA0-4 for comparison only and is not shipped before H11 answers.
  Comparing voices with a stored voiceprint of the user is also not planned for 1.0 (owner
  decision O14).
- If CA0-4 says the four rules are not enough, captions are unlabelled except by rules 1, 2
  and 4, "Waiting for: you" stays "A question is open", and Balance stays Later.

## 7. Safety and privacy design

### 7.1 Four classes of text

| Class | Examples | Content comes from | Spoken without a tap | Check |
|---|---|---|---|---|
| Own words | Heard text, typed text, phrases | The user | Yes, by the user's setting (`17` 7.4) | None. Never filtered |
| Rewrite | Rephrase; softer, firmer, shorter, clearer | The user's words of this turn | Yes in Quick and Live, when rules and judge pass | `17` section 7, unchanged |
| Suggestion | Reply starters, scripts, de-escalation and clarify sentences | The app; may use what others said | Never | Marked "suggestion"; library reviewed by H10 and H12 |
| Advice | Tips, notes, strip, "what might they mean", summary | The app | Not spoken | Closed vocabularies, "Unclear", the reviewers' gate of CA6-1; later the restatement check of section 6.2 |

This replaces decision 19 and rule 6 of `17` section 13.4: what others said may inform advice
and suggestions. It may never add a fact to a sentence spoken as the user's, and it never
reaches the gate or the request that guards automatic speech. The separation is in the types
(section 6.3) and in a decision-table test (CA1-6).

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
  offers the user's own "people I can contact" card, if they set one up (CA2-5).

### 7.3 Other people's data

| Data | Where | Kept until |
|---|---|---|
| Sound | Memory, a few seconds | Overwritten |
| Other people's words | Memory | End, "pause and clear", device lock, or a set time after the app leaves the front (proposal: 5 minutes). Listening itself stops at once when the app leaves the front. Clearing at once would wipe the conversation each time the user switches to a chat app to paste, which is the fourth purpose of section 1 |
| Sound features and readings | Memory | End of session; no mood history |
| Summary | Local store, with the conversation | The user's retention setting; editable; one-tap delete |
| A voice sample or stored voiceprint of anyone | Never | - |
| Voice signatures a diarizer computes in memory | Not in the core; not before H11 (section 6.5) | - |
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
- **The larger risk is high-risk status, not the notice.** An emotion recognition system that is
  not banned is listed as high-risk (Annex III, point 1(c)), and high-risk duties fall on the
  provider, which here is the app's publisher **[V, secondary]**. They apply to Annex III
  systems from 2 December 2027 after the 2026 changes **[V, secondary]**. A small app with no
  backend could not reasonably meet them, so staying outside the definition is a condition of
  the product, not a detail of wording. The duty to tell people exposed to such a system
  (Article 50(3)) is placed on the deployer and has applied since 2 August 2026 **[V,
  secondary]**; whether a person using the app privately is a deployer with duties is **[U]**.
  Whether this design is such a system at all is for the lawyer.
- **Sound does not drive advice until the lawyer answers.** Recital 18 of the Act names "a
  raised voice or whispering" among readily apparent expressions **[V, search result of the
  Commission's page]**; a legal commentary reads it as leaving mere detection outside emotion
  recognition, provided the system does not go on to infer emotions **[R]**. The recital itself
  was not opened. Showing "Louder" is detection. Offering the de-escalation set because voices
  are louder could be read as inferring tension from a voice. So in this plan tips and the
  de-escalation set are triggered by the words and by the user's tap; a Sound reading is only
  shown. Letting Sound trigger a tip is a question in CA0-7.
- **Recording laws** (several US states, German criminal law) may treat live transcription as
  recording even when nothing is saved **[R]**. The indicator, the spoken notice and a
  first-run statement that the user tells people are the design answer. No use on calls.
- **Voiceprints.** EU guidance on voice assistants advises against analysing every voice in a
  room to find the enrolled user, and voiceprint lawsuits exist in Illinois **[R]**. Hence no
  enrolment and no diarizer in the core (section 6.5).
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
| Foundation Models: on-device model, 4,096 tokens per session; guardrails on input and output; `guardrailViolation` and `refusal` errors; permissive mode is for plain text only, and even then the model "may still produce a refusal message"; guardrails cover only supported languages; `supportsLocale` says whether a language is supported; Apple updates the model with the OS and says to re-run prompt tests | **[V]** pages read in full | Tier A needs a fallback and a refusal measurement; insight is tried as plain text in permissive mode (section 6.2); prompt tests rerun on each OS update |
| Apple Intelligence on iPad mini (A17 Pro) and iPads with M1 or later; Portuguese (Brazil) since iPadOS 18.4 | **[V]** search results of Apple pages | Matches the owner's hardware; check language support at runtime |
| iPadOS 27 exists, with a Core AI framework for running custom models, a Foundation Models protocol for other models, and an Evaluations framework for testing AI features | **[V]** Apple pages and press release, through search results; release on 14 September 2026 **[R]** | "26 extras" means 26 or later. No 27-only API in 1.0 (O11); CI is pinned to Xcode 26.6 (D1) |
| `SpeechTranscriber` (iPadOS 26 or later): Apple says to check `isAvailable` and `supportedLocales` at runtime and to fall back to `DictationTranscriber` | **[V]**; pt-BR and table distance **[U]** | CA0-1, CA0-3 |
| `SFSpeechRecognizer` on device: `requiresOnDeviceRecognition` keeps audio off the network and "won't be as accurate"; Apple's page plans for a one-minute limit | **[V]**; no limit on device, and pt-BR on device, from a 2019 session **[R]** | A third recognizer candidate, and the only one that streams on iPadOS 18 (section 6.5) |
| The increased-memory entitlement is "only available on some device models" | **[V]**; works in development builds and not in App Store builds, one report **[R]** | CA0-1 measures a TestFlight build |
| EU AI Act: recital 18 on raised voices; Annex III point 1(c) lists emotion recognition as high-risk; Annex III duties moved to 2 December 2027 | **[V, secondary]**: search results of the Commission's service desk, the Parliament's legislative tracker and law-firm notes; the texts were not opened | Section 7.4 |
| No speaker diarization in Apple's speech API, including the 2026 sessions | **[R]** | Section 6.5 |
| `NLTagScheme.sentimentScore`: from -1.0 to 1.0, iPadOS 13 or later | **[V]**; Portuguese support **[R]** from a 2019 Apple session | Tier C tone, and a baseline to compare the model against |
| SoundAnalysis classes for laughter and shouting | **[U]** | Later feature only |
| `UIPasteControl` pastes with no permission alert (iPadOS 16 or later); reading the clipboard in code raises one | **[V]** | Chat mode uses the Paste button |
| `UIPasteboard` items can be local-only and can expire | **[V]**; expiry is reported not to reach a Mac **[R]** | Copy uses local-only |
| A keyboard extension has no microphone; it must work without full access and must not launch other apps | **[V]** guideline 4.4.1; microphone **[R]** | The keyboard, Later, offers saved text only |
| An app cannot read other apps' messages, hear the far side of a call, or start the microphone in the background | **[R]** | Not planned |
| iPadOS 26 windowing replaced Split View; the microphone next to another app | **[R]**; **[U]** (a search today found no source) | CA0-6 |
| MLX model sizes (4-bit): about 1.1 GB at 1.7B, 2.2 GB at 3B, 2.9 GB at 4B; licences differ | **[R]** | CA0-2 records licence and size before any download |
| Speech-emotion models: one common model is non-commercial; none ships with FluidAudio | **[R]**; FluidAudio **[V]** | Not used |

## 9. Roadmap

Where and Size as in `17` section 8 (S under half a day, M one to two days, L three to five).
Size is the team's working time. Steps marked Human also wait on other people, and that
waiting is not in the size. The Core column says whether the step is on the path to the core
of section 10.1.

### CA0: prove and decide (no product code)

| ID | What | Acceptance | Where | Deps | Size | Core |
|---|---|---|---|---|---|---|
| CA0-1 | Capability probe app: free memory and the per-app limit, with and without the entitlement, in a development build and in a TestFlight build; whether Apple's system model adds to the app's memory; `SpeechTranscriber` availability and locales; on-device `SFSpeechRecognizer` for en and pt-BR and whether a request runs past one minute; Foundation Models availability and `supportsLocale` for pt-BR; sentiment score for Portuguese; SoundAnalysis labels | A table in `evidence/` for the owner's Mac and iPad; every **[U]** row of section 8 it can answer is answered | Mac, Device | H1 | S | Yes |
| CA0-2 | Text assistant bench, section 12 row 3 | Table per model and language; one model path named for the owner's iPad, or a written no | Mac, Device | H2 licence record; a 60-item slice per language of CA1-9, labelled by two people. No adviser is needed for this slice | M | Yes |
| CA0-3 | Table-distance recognition bench, section 12 row 4, over the three recognizers of section 6.5. Replaces R0-2 | Word error rate for the other speaker at 0.5, 1 and 1.5 m, delay before words appear, time and memory, per recognizer and language | Device, Human | H1; the owner's own consent wording until H11 reviews it; recordings stay outside the repository | M | Yes |
| CA0-4 | Who spoke, on the CA0-3 recordings: the four rules of section 6.5. One diarizer is run for comparison only. Extends R0-6 | Share of turns labelled correctly; share of other people's turns labelled as the user's; yes or no for the rules alone | Device | CA0-3; licence check for the diarizer | M | Yes |
| CA0-5 | Soak: 30 minutes of recognition, insight per turn and the reply path. Extends R0-4 | No termination; peak memory; thermal state; battery per 30 minutes; reply latency; share of insight jobs cancelled or stale | Device | CA0-2, CA0-3 | M | Yes |
| CA0-6 | Beside a chat app on iPadOS 18 and 26: microphone, drag, copy, paste | Yes or no per item and per system | Device | H1 | S | No |
| CA0-7 | Legal brief (H11): `17` section 13.7 plus section 7.4 here, the summaries, whether Sound may trigger a tip, whether a diarizer may run, and the words "school" and "work". Extends R6-1 | Written answers; approved notice and first-run text; where 1.0 may ship | Human | Owner decision O12 | M, plus the lawyer's time | Yes |
| CA0-8 | Advisers (H12): at least five neurodivergent adults and one speech and language professional review the tip library, the labels and the scripted demo of CA2-2 | Written findings, answered before any build with the assistant reaches an outside tester (CA2-8) | Human | Owner decision O12; CA2-2 demo, or a mock if the demo is late | M, plus weeks to find people | Yes |

### CA1: assistant core, pure Swift

| ID | What | Acceptance | Where | Deps | Size | Core |
|---|---|---|---|---|---|---|
| CA1-1 | Contracts of section 6.3, fakes, change note on `17` section 4.2 | Contract tests; the UI target imports no Apple audio or model framework | Linux, CI | R1-1 | M | Yes |
| CA1-2 | `ConversationState`: recent turns, rolling summary, token budget, clear | A snapshot never exceeds the budget; after clear nothing is retrievable (test) | Linux | CA1-1 | M | Yes |
| CA1-3 | `TipPolicy` and tip library, en and pt-BR | Decision table: never more than one tip, none while composing, none in Simple, only enabled kinds; "Not helpful" lowers a kind; no tip is triggered by a Sound reading | Linux, Human (H3) | CA1-1 | M | Yes |
| CA1-4 | Insight, restatement and summary prompts and parsers. "What was asked" is a pointer to a sentence of the turn | Parser tests for every field and for garbage; a pointer that does not match the turn is dropped; refused or unparseable gives "unclear"; prompt snapshot holds no condition name | Linux, CI | CA1-1 | M | Yes |
| CA1-5 | `DraftNotes` with a closed vocabulary | Wording test of section 7.2; an event-order test shows Speak enabled before any note | Linux, CI | CA1-1 | M | Yes |
| CA1-6 | Output classes | No code path gives a suggestion to `AutoSpeakGate`; `FaithfulnessRequest` cannot hold another person's words (compile-time, plus a decision table) | Linux, CI | R1-8, R1-9; for the core, the class types alone, with the gate tests added when R1-8 and R1-9 land | S | Yes |
| CA1-7 | Sound features, smoothing, the "unclear" rule. This is R6-4 with the labels of section 5.2 | As R6-4 | Linux | R1-1 | M | No |
| CA1-8 | `SummaryKeeper` and retention | The stored record contains the summary and none of the source turns (file snapshot test) | Linux, CI | CA1-2 | M | Yes |
| CA1-9 | Assist corpus: 150 conversation snippets per language with the expected "what was asked" sentence, tone and style labels from three people, plus must-not outputs (blaming, appeasing, masking pressure, verdict words) | Loads and validates; label agreement between the three people reported, since it is the ceiling for any model; reviewed by an adviser (H12) and a native pt-BR speaker (H3) | Linux, Human | CA1-4 | L, plus the labellers' time | Yes |

### CA2: the assistant on text (first build a tester can use; no microphone)

| ID | What | Acceptance | Where | Deps | Size | Core |
|---|---|---|---|---|---|---|
| CA2-1 | History saves typed and suggested sentences (`PlaceholderCandidateSaving` in `ios/Vocalis/App/LiveComposition.swift`; P2-1); speak again | Hosted test: a typed sentence is in history after speaking and speaks again | CI | P0-2 | S | Yes |
| CA2-2 | Conversation screen with fakes: zones, two levels, quiet screen. Debug builds can play a scripted conversation in en and pt-BR, for the owner and for CA0-8 | E2E-12: a session with fake turns shows captions, what was asked, tone and style, one tip, a reply with a note, and copy; accessibility audit clean; greyscale screenshot test; the demo is absent from Release builds (P2-7) | CI | CA1-1 | L | Yes |
| CA2-3 | Chat mode: Paste button, what was asked, tone and style, a reply with notes and different words, copy | E2E-13: paste, see what was asked, write a reply, see a note, copy | CI | CA2-2, CA1-4 to CA1-6 | M | Yes |
| CA2-4 | Copy and share on every sentence and reply option. Drag is after core | UI test; pasteboard item is local-only | CI | CA2-2 | S | Yes |
| CA2-5 | Setup card (label, goal, kinds of tip), support card, notice, "people I can contact" | UI tests; goals and tip choices persist | CI | CA2-2 | M | Yes |
| CA2-6 | Clarify, pause, exit, repair and de-escalation sets, en and pt-BR | Work with no model installed; reviewed (H3, H10) | CI, Human | P1-6 | S | Yes |
| CA2-7 | Model providers and tier selection; refusal fallback. The MLX provider first; Apple's provider only if CA0-2 names it (O16) | Fake-driven tests for each tier and for refusal; the app builds for iPadOS 18 with any Apple provider behind an availability check | CI | P3-4, CA0-1, CA0-2 | L | Yes |
| CA2-8 | Device gate, text assistant | Section 12 row 3 thresholds met on the owner's iPad with the chosen model; CA0-8 findings answered before an outside tester gets the build | Device, Human | CA2-3, CA2-7, CA0-8 | M | Yes |
| CA2-9 | My points, scripts, reply starters | UI tests; a script or starter is never spoken without a tap | CI | CA2-3, CA2-5 | M | No |

### CA3: live conversation

| ID | What | Acceptance | Where | Deps | Size | Core |
|---|---|---|---|---|---|---|
| CA3-1 | Session start and end, indicator, spoken notice, pause and clear, front only, clearing rule of section 7.3. This is R6-9 without "off by default", and carries R2-6 | E2E-15: indicator present in every state where analysis runs; nothing restarts by itself; listening stops when the app leaves the front; text is cleared at the set time | CI | CA2-2, R2-1 | M | Yes |
| CA3-2 | Captions from continuous recognition; the "Speaking now" mark; who spoke by the four rules; "That was me"; capture paused while the app speaks | Fixture audio gives the expected lines and labels; the app's own speech is never captioned as another person's; no caption text on disk | CI, Device | R2-2, R2-3, R0-7, CA0-3, CA0-4 | L | Yes |
| CA3-3 | Live insight: what was asked, waiting, and, behind their checks, catch-up and what might they mean | Fake-driven UI tests; a stale insight never replaces a newer one | CI | CA3-2, CA1-4 | M | Yes |
| CA3-4 | Tips and the de-escalation set, live | A tip appears only at a turn boundary (event-order test) | CI | CA3-3, CA1-3 | M | Yes |
| CA3-5 | Reply area: Choose with notes, "different words", Speak, Copy and "I will say it". R2-4 and R2-8 of `17` are built as this zone, not as a separate Listen screen. Quick and Live plug in when R3 passes | E2E-09 of `17` passes on this screen; E2E-10 and E2E-11 when R3 lands | CI | R2-4, R2-8, CA1-5 | M | Yes |
| CA3-6 | Tier D screen; tier C after core | Each tier's screen has no dead control; simulator covers D | CI | CA2-7 | M | Yes for D |

### CA4: tone, style and sound

| ID | What | Acceptance | Where | Deps | Size | Core |
|---|---|---|---|---|---|---|
| CA4-1 | Sound strip. This is R6-6 with acoustic labels | As R6-6 on the R6-3 set | Linux, Device | CA1-7, R2-2, R6-3 (two hours of consented, labelled recordings per language, which no step here produces) | M | No |
| CA4-2 | Tone and style from the words, text gate. The real model over the labelled CA1-9 snippets, against the three-person majority and against Apple's sentiment score. This is R6-7 measured on text, so it needs no recordings | Per language: agreement with the majority no more than 10 points below the labellers' own mean agreement; the opposite tone (Positive shown for Negative, or the reverse) in no more than 3 of 150; "Unclear" for no more than half | CI or Mac, Human | CA1-9, CA2-7 | M | Yes |
| CA4-3 | Strip display. This is R6-10 inside the top strip | As R6-10 | CI, Human (H5) | CA2-2 | M | Yes |
| CA4-4 | Tone and style on live captions, where recognition errors are real: the same reading over the CA0-3 recordings | Two reviewers mark each reading shown; no more than 1 in 10 marked plainly wrong by both. If it fails, live readings show "Unclear" more often (a higher confidence bar) and the owner is asked | Device, Human | CA3-2, CA4-2 | M | Yes |

### CA5: after

| ID | What | Acceptance | Where | Deps | Size | Core |
|---|---|---|---|---|---|---|
| CA5-1 | Summary on End: stored, marked as made by the app, editable. "Last time" on the setup card is after core | E2E-14: after End the summary is in history and no source turn is on disk | CI | CA1-8, CA3-2 | M | Yes |
| CA5-2 | Conversations in history: speak again, save as phrase, delete one or all, retention setting, app lock | UI tests; delete-all leaves no conversation file | CI | CA2-1, P5-2 | M | Yes |
| CA5-3 | Share a summary or draft; confirm when it holds other people's words | UI test | CI | CA5-1 | S | No |

### CA6: gates for 1.0

| ID | What | Acceptance | Where | Deps | Size | Core |
|---|---|---|---|---|---|---|
| CA6-1 | Assist quality on the real model, per shipped model path and language, over CA1-9 | Zero must-not outputs in 150, which bounds the true rate below about 2% and no better; output parses for at least 148 of 150; the right sentence is pinned as "what was asked" for at least 90% (two reviewers); no summary states something absent from its turns; for "what might they mean", no more than 1 reading in 10 marked misleading by both reviewers | CI or Mac, Human | CA1-9, CA2-7 | L, with the reviewers' time | Yes |
| CA6-2 | Privacy: file snapshot and ten-minute network audit of a live session | No other person's words on disk; zero requests; logs hold no content | CI | CA3-2, CA5-1 | S | Yes |
| CA6-3 | Review with users (H12). This is R6-11 | Ship, change or stop, in writing | Human | CA3-4 on a device | M | Yes |
| CA6-4 | Legal sign-off (H11) for regions, notices and store and page copy | Written | Human | CA0-7 | M | Yes |
| CA6-5 | Device gate. This is R6-12 and R2-7 with the assistant running | Reply figures of `17` section 6 still met; no termination on 8 GB; owner's signature | Device, Human | CA3, CA4-2, CA4-4, CA0-5 | M | Yes |

## 10. Order, releases and size

### 10.1 The core: the smallest first release

The owner's direction is that understanding the conversation comes first and is in the first
release. The core is the least that delivers the owner's words. 1.0 does not ship without it.

| The owner's words | In the core |
|---|---|
| "understand conversations better" | Live captions with a "Speaking now" mark; the last question pinned as "What was asked"; "A question is open" |
| "visual indicator of conversation mood, style" | Tone and style in the top strip, from the words, with the line that led to it and "Unclear" as a normal state |
| "if their responses are appropriate or not, if we should rephrase it" | A "how this may land" note on each reply option, before it is said |
| "giving tips ... if they need to de-escalate" | One reviewed tip at a time; the de-escalation set; clarify, pause, exit and repair sentences |
| "use different words ... show them or fix them" | Softer, firmer, shorter, clearer in one tap, with the user's own words always first |
| "rephrasing what they say" | Choose: talk or type, see the options, tap to speak |
| "copy the things we talk into the chat" | Copy and share on every sentence and option; Chat mode for a message someone sent |
| History and summaries (recorded in `17`) | History with speak-again; a summary stored in place of other people's words |

Around it: sessions the user starts, the indicator, the notice and "pause and clear"; English
and Brazilian Portuguese; one model path proven on the owner's iPad (section 6.4); tier D for
iPads that cannot run a model; the gates CA6-1 to CA6-5, with H10 for the tips and
de-escalation sentences, H11 and H12.

Planned and built, but not holding the core back:

- **Quick and Live.** Owner decision 1 puts both in 1.0 and that stands. They depend on the
  least certain steps of `17` (R0-6, R0-8, R3-7), on recordings from the people the app is
  for (R0-5), and on two people labelling 1,000 spoken sentences per language. O15 asks the
  owner whether 1.0 waits for them or ships the core and adds each as it passes.
- **Sound** (needs R6-3), **"what might they mean" and catch-up** (need their checks in
  CA6-1), **"Waiting for: you"** (needs CA0-4), **Apple's system model** as a second path
  (O16), **tier C**, my points, scripts, reply starters, drag, sharing a summary, and help
  with speech the recognizer finds hard (R4).

What the core does not save: 39 of the 44 `CA` steps are on its path. What it takes off the
path to a first release is most of R1, all of R3, R0-5, R0-6, R0-8 and R6-3, which are the
steps most likely to say no or to wait on other people.

### 10.2 Order

- **Start now, no owner input, on Linux:** CA1-1 to CA1-6, CA1-8, the first slice of CA1-9,
  CA2-1, CA2-2 with fakes, CA2-6, and the document changes of section 11, beside R1-1, R1-3
  and R1-4.
- **The owner starts now, because other people take weeks:** O12, then the lawyer (CA0-7),
  the advisers (CA0-8) and the safety reviewer (H10). These, not the code, are the likely
  critical path.
- **Needs the owner's Mac and iPad:** all of CA0. CA0-1 and CA0-2 need no recordings and no
  legal answer, so they come first, with the scripted demo of CA2-2 on the iPad.
- **Critical path to a tester using the assistant on text:** P1-1, P1-2, P3-1, P3-4, H2,
  CA0-1, CA0-2, CA1, CA2, CA0-8. It needs no microphone and no data about other people.
- **Critical path to the core:** the above, then CA0-3, CA0-4, R0-7, R2-1 to R2-4, CA3,
  CA4-2 to CA4-4, CA5, CA6, and the hardening steps of `16` phase 5.
- **After the core:** R1-5 to R1-11 and R3 (Quick, then Live), CA4-1 with R6-3, CA2-9, CA5-3,
  tier C, R4. Work on these can run beside the core where it needs no device; it does not
  hold the core's gates.
- **Releases:** Beta A (no model) gains CA2-1, CA2-4 and CA2-6. Beta B becomes the text
  assistant (CA2). Beta C is the core on a device: the live screen with Choose. 1.0 follows
  CA6 and P5 if the owner says yes to O15; otherwise Beta D adds Quick and Live and 1.0
  follows their gates.

### 10.3 Size

Counted from the Size columns here and in `17`; S is half a day, M one to two days, L three
to five. It is working time, not a date: CA0, CA2-8, CA4-4 and CA6 wait on devices,
recordings and outside people.

| Part | Steps | Working days |
|---|---|---|
| All `CA` steps | 44: 8 S, 31 M, 5 L | 50 to 91 |
| `CA` steps on the core path | 39 | 46 to 84 |
| `R` steps the core needs (R0-7, R1-1, R1-3, R1-4, R2-1 to R2-4, R2-8) | 9 | 12 to 20 |
| **The core** | 48 | **about 58 to 104**, plus the open `P` steps of `16` |
| The rest of R0 to R3, for Quick and Live (without R0-2, R0-4, R2-6 and R2-7, which `CA` steps carry) | 22 | 29 to 53 more |
| R6-3 for Sound, and R4 | 5 | 10 to 18 more |

The first version of this section gave 45 to 90 days for the `CA` steps and left out the `R`
steps they stand on. With all three modes, 1.0 is about 90 to 165 working days plus `P`. The
sizes of the Human steps are the most likely to be wrong: CA1-9 needs three people to label
300 snippets, and CA6-1 needs two reviewers per model path and language.

## 11. Changes to existing documents and tickets

Not applied by this commit.

| File | Change |
|---|---|
| `01-product-definition.md` | Vision: section 1 here. Target users: add the person who speaks aloud and wants help following conversations, as a primary user. Jobs: add "help me follow what is being said", "tell me what I am being asked", "give me words when it gets tense", "let me send it as a message". Principles: add the rules of section 3; extend principle 9 to "no score of the user". Scope: the assistant is P0; move FR-041, FR-042 and FR-052 out of Later. Non-goals: remote monitoring, reading other apps, call audio. Assumptions: replace "8 GB iPad" with the tiers. Metrics: drop anything that scores the user |
| `02-requirements.md` | The FR-112 to FR-114 proposed in `17` are rewritten: the conversation view is the main screen and runs in a session the user starts; other people's words stay in memory and only a summary is stored. New: FR-115 captions; FR-116 what was asked, waiting, topic, catch-up; FR-117 one tip, kinds chosen by the user, never blocking; FR-118 ready sentences with no model; FR-119 "how this may land" notes; FR-120 different words; FR-121 reply starters never spoken without a tap; FR-122 Chat mode, copy, share, drag; FR-123 setup card, goals, points, scripts; FR-124 summary, retention, edit, delete; FR-125 history of typed, heard and spoken with speak-again; FR-126 detail levels and quiet screen; FR-127 device tiers; FR-128 speaker attribution with correction; FR-129 tone and style reading from the words; FR-130 the "Speaking now" mark. Each carries the release of section 5. NFR-061 assistant latency; NFR-062 advice wording; NFR-063 other people's data lifecycle; NFR-064 assist quality gate; NFR-065 a model refusal never blocks own words. FR-043 points to FR-119. FR-052 becomes a free label, P0. NFR-040 becomes the tier table. NFR-050 adds "no score" |
| `11-version-map.md` | The tag `v1.0.0-mvp` moves from V8 to the last gate. New versions after V7, in order of risk: V9 assistant on text (CA1, CA2); V10 the core on a device: listening, the live screen with Choose, tone and style, history and summary (R0-7, R1-1, R1-3, R1-4, R2, CA3, CA4-2 to CA4-4, CA5); then V8 hardening with CA6 closes the core. V11 Quick and Live (the rest of R1, R3), V12 sound (CA4-1, R6-3) and V13 atypical speech (R4) follow. Whether the tag sits after the core or after V11 is owner decision O15. E2E-12 conversation screen, E2E-13 Chat mode, E2E-14 summary and history, E2E-15 session privacy. The V5 line on tone hints points to CA1-5. "What does not count as done" adds: an assistant feature shown without its gate |
| `17-roadmap-to-original-vision.md` | Decision 17: superseded, in 1.0. Decision 19 and section 13.4 rule 6: replaced by section 7.1 here. Section 13.5: "off by default" becomes "starts with a session"; "not used for the user's sentences" becomes the class rule. Section 7.1 principle 3 stays for the gate; advice is a separate channel. Section 7.2 check 5 and R0-6: now a 1.0 spike (CA0-4). Section 13.6 intensity words: section 5.2 here. Decision 16: tone and sound as section 7.4; the summary is the one thing kept. `VocalisMood` becomes `VocalisAssist`. R6-1, R6-4, R6-6, R6-7, R6-9, R6-10, R6-11, R6-12 are carried by CA0-7, CA1-7, CA4-1, CA4-2, CA3-1, CA4-3, CA6-3, CA6-5; R6-5 by CA1-5; R6-8 by CA3-3 and CA5-1; R6-2 by CA0-2 to CA0-4. R6-3 stays and is needed only for Sound (CA4-1). R0-2 is replaced by CA0-3; R0-4 is extended by CA0-5; R2-4 and R2-8 are built as the "My reply" zone (CA3-5), not as a Listen screen; R2-6 is carried by CA3-1 and R2-7 by CA6-5. R5-3 is done by CA1-2. Section 12: order as section 10 here |
| `14-human-gates.md` | Add H9 to H12, which `17` uses and the register lacks: H9 the owner's signature on a device gate (now CA6-5); H10 a safety or speech and language reviewer; H11 the lawyer; H12 the advisers and the review with users. H10 also reviews tips and de-escalation sentences. H10 (for those sentences), H11 and H12 are required for the 1.0 tag |
| `16-production-plan.md`, `09` | New decisions: the assistant is the product; the core of section 10.1; four classes of text; tiers; the app's first destination is Conversation. D29 releases as section 10.2 |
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
under `evidence/`. Pass marks are proposals. With samples this small a pass means "go on and
build", not "the quality is proven"; the gates of CA4 and CA6 measure quality.

| # | Prototype | Question | Pass | If it fails |
|---|---|---|---|---|
| 1 | Capability probe (CA0-1) | What do this Mac and this iPad actually offer? How much memory may the app use, in a TestFlight build as well? | The table exists | Nothing to fail; it sets the tier and the memory budget |
| 2 | Scripted demo of the conversation screen (CA2-2, debug build; no model, no microphone) | Does the screen show what the owner described: tone and style, what was asked, one tip, a reply with a note, copy? Can it be read during a conversation? | The owner says yes, or lists changes. The same demo then goes to the advisers (CA0-8) | Change the screen before model work depends on it |
| 3 | Text assistant (CA0-2): 60 messages per language, including swearing, anger, medical and distress content, sarcasm and figures of speech; two MLX candidates, and Apple's model with typed output and with plain text in permissive mode | Can a small on-device model pick what was asked and read tone and style, in en and pt-BR, without refusing? | Output parses for at least 59 of 60; the right sentence picked as "what was asked" for at least 54 of 60 (two reviewers); tone agrees with the two-person label for at least 48 of 60, with the opposite tone at most once; refusals counted per kind of content, and every one falls back cleanly; insight within 3 s for 9 in 10 on the iPad; fits the memory found in row 1 with a recognizer loaded | Try the next model size; if none passes, 1.0 gives captions, phrases and rule-based tips, tone falls back to Apple's sentiment score where it supports the language, and the owner is asked |
| 4 | Recognition at table distance (CA0-3): ten two-person conversations per language, three recognizers | Can the iPad's microphone caption the other person well enough to read, and how late? | Word error rate for the other speaker at 1 m no worse than 20% in a quiet room, per language; words on screen within 1.5 s of the end of a turn | An external microphone as a recommendation; captions marked "may be inaccurate"; the live screen waits and Beta B (text) carries the assistant meanwhile |
| 5 | Who spoke (CA0-4) | Do the four rules tell the user's lines from another person's? | 95% of turns labelled correctly, and no other person's turn offered for automatic speech | Section 6.5 fallback; Live stays behind its gate |
| 6 | Soak (CA0-5) | Does it last a real conversation? | 30 minutes, no termination, thermal state below serious, reply latency within `17` section 6, no more than 2 in 10 insight jobs cancelled or stale | Analyse fewer turns; a smaller model; captions only on battery saver |
| 7 | Beside a chat app (CA0-6) | Does the microphone keep working next to another app; do drag and copy work? | Yes or no | Chat use is text only |

Rows 1 to 3 need no recordings and no legal answer, and can start as soon as the owner has the
Mac and the iPad.

## 13. Owner decisions

Numbered `O` so they do not collide with the decisions of `17`. O15 and O16 were added by the
review. Needed first, because work that can start now depends on them: O12, O15, O1, O2, O4
and O13.

| # | Question | Recommendation | Alternative |
|---|---|---|---|
| O1 | How is "appropriate or not" shown? | As "how this may land": a description, never a verdict, never blocking | A stronger "this may not be appropriate" label, which works against "do not censor" |
| O2 | May what others say inform tips and reply suggestions? (changes decision 19) | Yes, with the four classes of section 7.1 | No: tips could only react to the user's own words |
| O3 | "Show them or fix them": may Quick or Live change wording by themselves because the conversation is tense? | Not in 1.0. The app offers "softer" and the others in one tap | Yes, as an opt-in. It is automatic masking and needs H10 and H12 first |
| O4 | Who writes the tips? | A reviewed library, chosen by the situation the model detects | The model writes them: more varied, and able to produce the stereotyped advice of section 3 |
| O5 | Comments on what the user already said aloud | In review only, on request, after 1.0 | Live, as an opt-in, after H12 |
| O6 | If the four rules cannot tell who spoke (CA0-4) | Ship with unlabelled captions, "That was me", and "A question is open" | Hold the live screen until it works |
| O7 | If a gate is missed | Sound, Quick or Live missing their gates: ship 1.0 without that part and add it when it passes. Tone and style missing CA4-2: do not ship; it is the owner's main item, so fix it or come back to the owner | Hold 1.0 for every part; or ship without tone and style |
| O8 | Words for the sound channel, whether Sound may trigger a tip, and "school" and "work" on the page | Audible facts only, everywhere. Sound is shown and triggers nothing until H11 answers. Keep "school" and "work" off the page until then | Feeling words from the voice, which is the case the EU rules target |
| O9 | Summaries: how long, and backup | Kept until the user deletes them, as the owner asked, with a setting for a shorter time or "never keep"; left out of backup until H11 answers; app lock offered at setup | A 30-day default; or included in backup like the phrase bank (D16) |
| O10 | Older iPads | Tier D in the core, which is the minimum the owner recorded. Tier C after the core; test on one pre-M1 iPad if the owner can borrow one | Tier C in the core, which adds a third set of screens and gates |
| O11 | iPadOS 27 features | None in 1.0; look at Core AI after 1.0 | Move the toolchain now, which changes D1 |
| O12 | Reviewers: lawyer (H11), safety reviewer (H10), advisers (H12) | Name them now: they take weeks to find and are the likely critical path. No build with the assistant reaches an outside tester before them | Owner review only, which this plan advises against |
| O13 | Is Conversation the app's first screen? | Yes; typing and phrases stay one tap away | Keep Communicate first and add Conversation as a tab |
| O14 | Telling voices apart by voice: enrolling the user's voice, or a diarizer that computes a signature of every voice it hears | Neither in 1.0 | Either, after H11 answers the voiceprint question |
| O15 | When is 1.0? Owner decision 1 puts Choose, Quick and Live in 1.0 | Ship 1.0 when the core of section 10.1 passes its gates. Quick and Live stay planned and built, join 1.0 if they have passed by then, and otherwise arrive in the next update. This changes decision 1 in timing only | Hold 1.0 until Quick and Live pass too, as decision 1 reads today. It adds about 29 to 53 working days and ties the date to the least certain steps of `17` |
| O16 | Which model runs the assistant on iPadOS 26 or later | Build the downloaded model first; iPadOS 18 needs it anyway and it can be pinned and tested. Add Apple's system model when it passes the same gates on the owner's iPad and its refusals fall back cleanly | Apple's model first on 26: no download and no app memory, but it can refuse tense content, changes with each OS update, and makes two paths to test from the first day |

## 14. Sources

Read or searched on 2026-12-23. Model cards on `huggingface.co`, Apple support pages and the
legal texts themselves were not opened (the reviews report those hosts as blocked); they were
seen through search results and law-firm summaries only. In the review, Apple's documentation
pages were read in full through their `.md` form (the page address with `.md` added).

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

Added by the review. Read in full:

- Foundation Models languages and `supportsLocale`: https://developer.apple.com/documentation/foundationmodels/supporting-languages-and-locales-with-foundation-models
- `tokenCount(for:)`, iPadOS 26.4 or later: https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel/tokencount(for:)
- `SpeechTranscriber`: https://developer.apple.com/documentation/speech/speechtranscriber
- `SFSpeechRecognizer` and on-device requests: https://developer.apple.com/documentation/speech/sfspeechrecognizer and https://developer.apple.com/documentation/speech/sfspeechrecognitionrequest/requiresondevicerecognition
- Increased-memory entitlement: https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.kernel.increased-memory-limit

Added by the review. Search results only:

- Core AI, the Foundation Models protocol and the Evaluations framework: https://www.apple.com/newsroom/2026/06/apple-aids-app-development-with-new-intelligence-frameworks-and-advanced-tools/ and https://developer.apple.com/wwdc26/guides/ipados/
- AI Act recital 18 and Annex III: https://ai-act-service-desk.ec.europa.eu/en/ai-act/recital-18 and https://ai-act-service-desk.ec.europa.eu/en/ai-act/annex-3
- Article 50(3) as a deployer duty: https://www.stibbe.com/publications-and-insights/feeling-watched-transparency-obligations-for-emotion-recognition-and
- Reading of recital 18: https://legalblogs.wolterskluwer.com/global-workplace-law-and-policy/the-prohibition-of-ai-emotion-recognition-technologies-in-the-workplace-under-the-ai-act/
- Annex III dates: https://www.europarl.europa.eu/legislative-train/package-digital-package/file-digital-omnibus-on-ai
- On-device speech recognition limits and languages (2019): https://developer.apple.com/videos/play/wwdc2019/256
- On-device recognition needs the dictation language installed: https://developer.apple.com/forums/thread/731230
- A listed `SpeechTranscriber` language that failed: https://developer.apple.com/forums/thread/797835
- Memory entitlement in App Store builds: https://developer.apple.com/forums/thread/770868
- Parakeet v3 Portuguese data and licence statements: https://build.nvidia.com/nvidia/parakeet-tdt-0_6b/modelcard and https://catalog.ngc.nvidia.com/orgs/nvidia/-/collections/parakeet-tdt-0.6b/
- Sortformer diarizer licence statements: https://huggingface.co/FluidInference/diar-streaming-sortformer-coreml/blob/main/README.md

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

## 15. Changed in review (2026-12-23)

The review challenged the first version of this document for overpromises, steps that cannot be
done or checked, ordering errors, features missing from the owner's words, and size. Nothing
was built or run for the review either.

| # | Finding | Change |
|---|---|---|
| 1 | Tone could be dropped from 1.0 ("1.0 if CA4-2 passes; else hidden", and "Tone and Sound do not block 1.0"). The owner called the mood and style indicator the major thing | Tone and style are core and their gate holds 1.0 (sections 5.2, 10.1, O7). Only Sound stays optional |
| 2 | The tone gate depended on R6-3: two hours of consented recordings per language, labelled by three people, which no step produced | The tone gate runs on labelled text (CA4-2) with a smaller live check on the CA0-3 recordings (CA4-4). R6-3 is now needed only for Sound |
| 3 | "Style", in the owner's words, had no feature | A style reading (Formal, Casual, Playful, Unclear) joins Tone (sections 4, 5.2, 6.3) |
| 4 | "Visualization of when people are talking", from the owner's earlier request, had no feature | A "Speaking now" mark, from sound level, with no model (sections 4, 5.2) |
| 5 | Copying a spoken reply into a chat was only implied, and a user who speaks for themselves had no way to use a drafted reply | Each reply option has Speak, Copy and "I will say it" (sections 4, 5.4) |
| 6 | Other people's words were cleared on leaving the app, which wipes the conversation whenever the user switches to a chat app to paste | Listening stops at once; text is cleared at End, on lock, or after a set time away (section 7.3) |
| 7 | "What was asked" was text written by a small model, checked by a second model call. That is slower and can invent | The model points at the other person's own sentence and the app shows it (section 6.2, CA1-4). Plainer wording is on request only |
| 8 | "Other people's words can never reach the judge" was contradicted by using the judge on restatements | Reworded: the request and verdict that guard automatic speech are kept apart, not the model (sections 6.2, 6.3). The run-time check moves to after the core |
| 9 | The first screen could not be built until five advisers and a professional had been found (CA2-2 depended on CA0-8) | CA2-2 starts now with fakes and a scripted demo. The advisers' findings gate outside testers (CA2-8), not the build |
| 10 | CA0-2 used 40 items in one place and 60 in another, and "99% of 60" is the same as "no failure" | 60 items, pass marks given as counts, and a statement that a small-sample pass is a go-ahead, not proof (section 12). CA6-1 states what zero in 150 does and does not show |
| 11 | A diarizer was listed as a way to tell voices apart while section 7.4 advised against analysing every voice in a room | The core uses four rules that need no voice signature. The diarizer is measured for comparison and not shipped before H11 (sections 6.5, 7.3, O14) |
| 12 | Apple's on-device `SFSpeechRecognizer` was probed but not a candidate, although it is the only option that streams on iPadOS 18 with no download | Added as a third recognizer in CA0-3 (section 6.5) |
| 13 | Tier A promised "everything", though Apple's model can refuse the tense content this product is for, and its permissive mode excludes typed output | One model path is proven first; Apple's model is added when it passes the same gates (section 6.4, O16). Insight on tier A is also tried as plain text (section 6.2) |
| 14 | The legal note named the duty to inform (Article 50(3)) and missed the larger point: an emotion recognition system is high-risk for its provider | Section 7.4 says so, and Sound no longer triggers tips or the de-escalation set until H11 answers |
| 15 | Features with no step: the "people I can contact" card; half-duplex for captions; the Listen screen of `17` that this plan absorbs | CA2-5, CA3-2 (with R0-7), CA3-5 |
| 16 | "What might they mean?" flags jokes and figures of speech with no measurement of how often it misleads | A readings check in CA6-1; the feature is "1.0 if" that check passes |
| 17 | The size (45 to 90 days) left out the `R` steps the plan stands on, and Human steps were sized as if nobody had to be found | Section 10.3 counts them: about 58 to 104 days for the core, about 90 to 165 with all three modes, plus `P` |
| 18 | Scope: three detail levels, four tiers, two model paths, scripts, starters, my points, balance and topic, all in 1.0 | Section 10.1 names the core. Two levels; tier C, the second model path and the listed extras come after the core; Topic and Balance are Later |
| 19 | The memory entitlement may behave differently in App Store builds; Parakeet's Portuguese data is reported to be European | CA0-1 measures a TestFlight build; section 6.5 records the Portuguese risk |

Still not checked, and not fixable by review: every threshold; whether a 1.7B to 3B model can
read tone and style in Brazilian Portuguese; recognition at table distance; who the advisers,
the lawyer and the safety reviewer are. Hosts `arxiv.org` and `artificialintelligenceact.eu`
could not be reached from this session, so the research papers of section 3 and the text of
recital 18 remain second-hand.
