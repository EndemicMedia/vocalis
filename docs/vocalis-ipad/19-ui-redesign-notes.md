# 19 — UI redesign notes

Written 2026-12-23 against `main-3ms7dd` at `e690bcf`. Nothing here is built. Step IDs start
with `U`. What the assistant says and when is the subject of `18-conversation-assistant.md`;
this document covers where it goes on screen and how the user gets around.

**Recommendation in short.** Replace the sidebar with a narrow rail of four labelled buttons:
Talk, Phrases, History, Settings. Put Urgent below them, apart, because it is an action and not
a place. Make Talk a conversation screen: how it is going first, one tip, then the user's reply.
Keep Talk, Type and Stop in one bar that never moves. Group History by conversation and export
from there. Before any of that, fix four defects that the current design already has (step U0).

## 1. How this was reviewed

These notes were written without a Mac, so **the app was not seen running**. Findings come from the SwiftUI code, the
string tables and the tests. The repository holds no screenshots.

Not seen, so not claimed: real spacing and sidebar width, how `List` and the toolbar draw on
iPadOS 18 or 26, focus rings, what VoiceOver says, the Switch Control scan order, animation, and
the keyboard covering the screen. Findings marked *inferred* follow from the code but need
one look on a simulator or device.

Paths are shortened: `App/` is `ios/Vocalis/App/`, `Features/` is
`ios/Packages/VocalisKit/Sources/VocalisFeatures/`, `Design/` is
`ios/Packages/VocalisKit/Sources/VocalisDesignSystem/`.

## 2. Findings

Severity: **High** blocks or misleads the user, **Medium** slows them down, **Low** is polish.

### 2.1 Sidebar and navigation

| # | Severity | Finding | Where |
|---|---|---|---|
| N1 | High | Two of the five items lead nowhere. Personalize and Settings always show "Coming in a future version." | `Features/Placeholders/DestinationRootView.swift:107-112` |
| N2 | High | Changing place loses work. The detail view gets a new identity for each destination, and the Talk screen keeps its text and suggestions in view state, so a visit to Phrases should clear both. *Inferred* | `App/Shell/VocalisShellView.swift:99`, `Features/Communicate/ExpansionView.swift:25` |
| N3 | Medium | Rows do not look like buttons. Each is regular-weight body text and a small icon in a plain list. Only the selected row has a fill | `App/Shell/VocalisShellView.swift:85-92`, `:110-129` |
| N4 | Medium | The selected row uses the same solid blue as "Show suggestions", so "you are here" and "do this next" look the same | `App/Shell/VocalisShellView.swift:129`, `ExpansionView.swift:195` |
| N5 | Medium | All five items have equal weight, with no grouping. "Communicate" is vague, and "Personalize" and "Settings" overlap | `Design/Resources/en.lproj/Localizable.strings:7-11` |
| N6 | Medium | A full-height column holds five rows and nothing else. It takes width from the conversation, most of all in portrait. No column width is set, although width tokens exist | `App/Shell/VocalisShellView.swift:84-101`, `Design/Tokens/VocalisSpacing.swift:69` |
| N7 | Medium | Rows are held to the 44 pt minimum. The 56 pt primary size is not used for the main way around the app | `App/Shell/VocalisShellView.swift:128` |
| N8 | Medium | No urgent control exists anywhere, although `06` section 3.2 says it is always reachable | no use of `UrgentPhraseProvider` in `Features/` |
| N9 | Low | There are two shells. The app uses `VocalisShellView`. `ShellNavigationView` is used only by tests and previews, and has different icons, width and compact bar, so part of the navigation tests check a shell nobody sees | `App/ContentView.swift:15`, `Features/Shell/ShellNavigationView.swift:29`, `App/Shell/ShellIdentifiers.swift:38-53` against `Features/Shell/ShellNavigationItem.swift:54-62` |
| N10 | Low | The code comment calls the sidebar persistent, but its visibility is a writable binding, so the system toggle can hide it. *Inferred* | `App/Shell/VocalisShellView.swift:37`, `:84` |

### 2.2 Talk (today: "Expand your text")

| # | Severity | Finding | Where |
|---|---|---|---|
| T1 | High | The main purpose is missing. The screen is a text form with no conversation, mood, tip or reply check | `ExpansionView.swift:123-136` |
| T2 | High | Stop is below every suggestion card in the scrolling column, so it can be off screen while the app speaks | `ExpansionView.swift:128-129`, `:434-492` |
| T3 | High | Leaving the screen does not stop speech, and no other screen has a Stop for it. History does stop on leaving. *Inferred* | no `onDisappear` in `ExpansionView.swift`; compare `Features/History/HistoryView.swift:190` |
| T4 | High | "Speak what I typed" appears only after suggestions fail or come back empty. The live app has no model, so every sentence starts with an error | `Features/Communicate/ExpansionViewModel.swift:265-267`, `App/LiveComposition.swift:214-219` |
| T5 | Medium | Three cards with three buttons each, plus the input and its buttons. All three Speak buttons are filled, so none is recommended | `Features/Communicate/CandidateCardView.swift:73-104` |
| T6 | Medium | There is no way to copy a sentence. The app has no pasteboard or share code at all | no `UIPasteboard` or `ShareLink` under `ios/` |
| T7 | Medium | The words are the developer's: "Expand your text", "Nothing to expand yet", "Type a fragment above" | `Localizable.strings:223`, `:249-250` |
| T8 | Medium | The fallback says the phrase bank is "in the Phrases tab", but offers no button, and at full width there is no tab | `Localizable.strings:272`, `ExpansionView.swift:602` |
| T9 | Low | Favourites are not on this screen (FR-048) | `ExpansionView.swift:123-136` |

### 2.3 History, Phrases, Settings

| # | Severity | Finding | Where |
|---|---|---|---|
| H1 | High | A conversation does not exist in the data. An entry has text, time and source, but nothing that ties it to a conversation, so "export a full conversation" needs a data change first | `ios/Packages/VocalisKit/Sources/VocalisContracts/LocalData/HistoryEntry.swift` |
| H2 | High | "You can turn it back on in Settings" is false today: the switch exists in code but is not on any screen. The same is true of the voice settings | `Localizable.strings:118`, `Features/Settings/HistorySettingsSection.swift`, `TTSSettingsSection.swift` |
| H3 | Medium | The list is one flat run of sentences. What the user first said is stored but not shown | `HistoryView.swift:317-337`, `Features/History/HistoryRowView.swift:67-88` |
| H4 | Medium | Delete sits beside Speak and Save in every row, with the same look. History has a confirmation but no undo; Phrases has both | `HistoryRowView.swift:121-127`, `:189-190` |
| H5 | Medium | "Clear history", which removes everything, is the only button in the toolbar, where the most useful action should be | `HistoryView.swift:105-122` |
| H6 | High | Tapping a phrase speaks it, but nothing visible says so. The text has no icon, label or border; only VoiceOver gets a hint | `Features/Phrases/PhraseRowView.swift:94-106` |
| H7 | Medium | Every phrase always shows Favorite, Edit and Delete, so managing takes more room than speaking | `PhraseRowView.swift:76-82` |
| H8 | Low | Categories exist only as tags in search. There is no filter to tap | `Features/Phrases/PhrasesView.swift:112-126` |

### 2.4 Accessibility, all screens

| # | Severity | Finding | Where |
|---|---|---|---|
| A1 | Medium | No text is marked as a heading, so VoiceOver users cannot jump between sections | no `.isHeader` under `ios/` |
| A2 | Medium | There are no keyboard shortcuts, not even for Stop | no `keyboardShortcut` under `ios/` |
| A3 | Low | A focus ring colour is defined, but only the token gallery draws it | `Design/Tokens/VocalisTokenGallery.swift:96` |
| A4 | Low | The landscape audit skips History, and the largest text size is audited in portrait only | `ios/VocalisUITests/AccessibilitySmokeTests.swift` |

**Worth keeping:** the colour pairs and their contrast checks, status shown as icon plus text,
text that wraps instead of being cut, the 56 pt Speak buttons, the confirmation dialogs, the
stable identifiers, and English and pt-BR strings kept out of the code.

## 3. Where things live

Four places. Names say what the user does there.

| Place | Holds | Change |
|---|---|---|
| **Talk** | The conversation, tips, replies, typing, favourite phrases | Was Communicate |
| **Phrases** | Saved phrases by group | Same |
| **History** | Conversations, speak again, copy, export | Grouped by conversation |
| **Settings** | "Words and style", voice, modes, what the assistant shows, privacy, AI model, accessibility | Takes in Personalize |

Personalize moves into Settings because it is set up once and changed rarely. Its most frequent
control, style, also goes in the "more" menu on a reply.

### 3.1 Options for the navigation

| Option | For | Against |
|---|---|---|
| A. Restyle the sidebar | Smallest change; standard | Still takes a wide column for four buttons, with least room in portrait |
| **B. Labelled rail** (recommended) | Always visible; large targets; gives the width to the conversation; same order as the narrow bar | Custom view, so we own its accessibility and tests |
| C. System tab view at the top | Standard; follows iPadOS 26 styling | Competes with the conversation header. The team recorded that it pages its items at large text sizes (`ShellNavigationView.swift:10-11`; not rechecked) |
| D. Bottom bar at every size | One layout; near the hands | Stacks under the Talk bar and uses height, which landscape lacks |
| E. No navigation, one menu button | Calmest screen | Hides the phrase bank behind an extra step when speech fails |

**B.** Mockup: `mockups/sidebar.html`.

- 112 pt wide. Each button is 96 x 80 pt, icon above its name. Names are never dropped.
- Selected means outline, light fill and bold text, plus the Selected trait. Solid blue is kept
  for the one main action on screen.
- Urgent is at the bottom, past a line, with its own outline. One tap opens the curated phrases
  over the current screen, with no model.
- The rail cannot be hidden, and it has no app title.
- Compact width: the same four in a bottom bar, and Urgent moves to the top right.
- Accessibility text sizes: the bottom bar at every width, two by two. `ShellBottomBar` already
  does this.
- Moving between places keeps typed text, replies and the running conversation.

If the owner prefers a fully standard control, A with four items is the fallback. The screens
below work with either.

## 4. Talk screen

Mockups: `mockups/main-landscape.html`, `main-portrait.html`, `main-narrow.html`.

Order on screen, reading and focus: listening status, how it is going, tip, replies, bottom bar.

1. **Header.** "Listening. No audio is kept." in words, large enough to read across a table.
   Pause stops listening at once, then offers Resume and End conversation. One button shows the
   mode.
2. **How it is going.** Voices (Calm, Lively, Raised, Unclear) and Tone (Positive, Negative,
   Neutral, Mixed, Unclear), each with a word and a shape; a three-step bar for voices. One
   "Why" line. "Hide" folds it to a single line. It describes the
   conversation, never what a person feels.
3. **One tip at a time**, with one action and "Not now". It never opens over the replies, makes
   a sound or moves the page.
4. **What this is about**, and whether someone is waiting for an answer.
5. **Your reply.** The user's own words come first, always speakable. A short note says how each
   may come across: "may sound sharp", "clear and calm". Never "wrong" or "inappropriate": the
   note describes the sentence, and the user decides.
6. **Bottom bar:** Type, Talk, Stop, in fixed positions. Stop is always there and becomes solid
   while the app speaks.

Each reply has Speak, Copy and a "more" menu (edit, save as phrase, change style, show large).
That is still three controls per card, as today. What changes is that only the suggested reply
has a filled button, and Copy replaces two less frequent ones. Copy says "Copied" in text and to
VoiceOver. It never speaks, and it never sends anything to another app.

When no reply is waiting, the cards are replaced by one line ("Tap Talk, or type") and up to six
favourite phrases, and Talk becomes the filled button.

### 4.1 Modes

The button opens a panel with all three modes, each with one sentence. A panel, not a
three-way switch, so nobody turns on automatic speech by a stray tap.

| Mode | One sentence shown to the user | What changes on screen |
|---|---|---|
| Choose | "I show replies. You pick one." | As in the mockups |
| Quick | "I speak the suggested reply after you talk." | The suggested reply appears large with "Speaking in 1 second" and Cancel. The others stay below |
| Live | "I listen all the time and speak when you stop." | "Live is on" stays in the header. The current sentence is large, and Talk is replaced by "Stop Live" |

When a check fails, the screen follows the user's setting (`17` sections 7.4 and 14) and says
why in one line: "I may have added something." A countdown shows a number and a shrinking bar.
Any touch, key or switch press stops it.

Recommendation: while Switch Control or VoiceOver is on, the countdown does not run and the app
waits. Two to fifteen seconds can be shorter than one scan of the screen, and the user would
lose the choice.

### 4.2 Sizes

| Window | Layout |
|---|---|
| 1000 pt and wider | Rail; assistant left, replies right; bottom bar |
| 600 to 999 pt, regular width | Rail; one column: assistant, then replies |
| Compact width | No rail. The assistant is one strip with the tip; the user's words, the suggested reply and "Show 1 more"; bottom bar; navigation |
| Keyboard open | Assistant folds to its strip; the text field sits above the keyboard with Speak as typed and Suggest |
| Accessibility text sizes | One column at every width; card buttons stack; the bottom bar shows only Talk and Stop, with Type under "more" |

iPadOS 26 windows can take many sizes, so use the measured width inside the regular class and
not only the class.

## 5. History and export

Mockups: `mockups/history.html`, `mockups/history-export.html`.

- **List:** conversations under Today, Yesterday and dates, with search. Title, time, length and
  how many things the user said. Titles are made on the device and can be edited.
- **Detail:** the summary first, marked "It may be wrong", then each sentence with what the user
  first said above what was spoken. Speak again, Copy, more (save as phrase, delete).
- Phrases spoken outside a conversation, and all entries saved before this change, are grouped by
  day under "Single phrases". Old entries are never guessed into conversations.
- Delete is in the "more" menu with confirmation and undo. "Clear history" moves to Settings.
- Portrait shows the list or the detail, not both squeezed. Compact pushes from one to the other.

**Export** opens one panel: PDF or Markdown, what to include, then the system share sheet.

- What was spoken is always included. The user's original words and times are on. **The summary
  is off by default**, because it is about other people and the file leaves the app.
- Mood readings are not exported, because they are not kept (`17` section 13.4 and decision 16).
- The default file name is "Vocalis conversation" and the date, without the title, since names
  show up in share sheets and folders.
- Markdown escapes the user's text so it cannot turn into formatting. The PDF has selectable
  text and headings; whether the chosen API can also write accessibility tags is unverified.
- The temporary file is deleted when the share sheet closes, and leftovers at next launch.

```markdown
# Conversation, 23 December 2026, 14:10

- **14:12** Friday does not work for me. I did say that before.
  - My words: No. Not Friday. I told you.
- **14:15** Can we do Monday instead?
```

## 6. Phrases

```text
+------+--------------------------------------------------+
| rail | Phrases            [Search]   [+ Add]   [Edit]   |
|      | [Favourites] [Home] [Doctor] [Food] [All]        |
|      | +--------------+ +--------------+ +------------+ |
|      | | (speaker)    | | (speaker)    | | (speaker)  | |
|      | | I need a     | | Please speak | | Thank you  | |
|      | | break        | | slowly       | |            | |
|      | +--------------+ +--------------+ +------------+ |
|      | [Speaking: "I need a break"]             [Stop]  |
+------+--------------------------------------------------+
```

- The whole tile speaks, and a speaker icon says so. Tiles are at least 88 pt high: three columns
  in landscape, two in portrait, one in compact and at accessibility text sizes.
- "Edit" is a visible mode. Only then do favourite, change and delete appear, and tiles stop
  speaking.
- Groups are the existing tags, as buttons that wrap. No sideways scrolling.
- Speaking uses a bar at the bottom, not a sheet over the phrases. "Show large" opens the
  full-screen text.

## 7. Settings

A list of sections beside the open section; compact pushes. At most seven rows a section. Each
switch has one sentence below it. Order: most used first.

| Section | Holds |
|---|---|
| Conversation | Mode, wait after talking, what to do when unsure, delay before speaking |
| What I show you | Voices, tone, tips, "how it may come across", what it is about; each can be turned off alone |
| Words and style | Style, my words and names, my instructions (was Personalize) |
| Voice | Voice, speed, test button (exists: `TTSSettingsSection`) |
| History and privacy | Keep history (exists: `HistorySettingsSection`), what is kept, clear history, app lock |
| AI on this iPad | Model, size, ready offline |
| Accessibility | Hold or tap to talk, vibration, spoken mood updates, link to iPad settings |

## 8. Accessibility rules for every screen

**Low cognitive load**
- One filled button per screen, one tip at a time, no more than three replies.
- Controls never change place or name between states. Nothing scrolls or closes on its own.
- Plain words, short sentences, no metaphors ("de-escalate" becomes "try a calmer reply").
- "Unclear" is a normal answer, not an error.

**Targets**
- At least 56 pt for anything in a conversation, 72 pt for Talk and Stop, 44 pt for the rest,
  with 8 pt or more between them. No action needs a swipe, a long press or a drag.

**Switch Control**
- Groups: assistant, each reply, bottom bar, rail. One step enters a group.
- While the app speaks, Stop comes first in the scan. To test on a device.
- No timed choice without the pause in section 4.1.

**VoiceOver**
- Headings on every section. Mood is one element: "Voices raised. Tone probably negative."
- Mood changes are not announced unless the user turns that on (`17` section 13.6).
- "3 replies ready" is announced once. Focus stays where it was.
- **Risk to test early:** the microphone can hear VoiceOver through the speaker. It could be
  read as speech or as a raised voice.

**Not by colour**
- Every state has its own word and shape, and voices also have a bar length. See
  `mockups/mood-states.html`, which includes a greyscale version. Red is used only for Urgent and
  errors, never for "negative". The shapes are a first idea; test them with users (H12).
- Follow Increase Contrast and Differentiate Without Colour. Fades only, none under Reduce Motion.

**Keyboard**
- Shortcuts for Talk, Stop, the three replies and the four places. Visible focus ring.

## 9. Order of work

"CI" runs on a simulator; "Device" needs the iPad and a person. U0 needs no redesign decision.

| ID | What | Done when | Where | Size |
|---|---|---|---|---|
| U0-1 | Keep Talk's state when the place changes | UI test: type, open Phrases, return; text and replies are still there. Same after a resize across the size classes | CI | S |
| U0-2 | Stop in a fixed place; leaving stops speech or keeps Stop visible | UI test at default and largest text, both orientations: Stop is hittable without scrolling whenever speech runs | CI | S |
| U0-3 | "Speak as typed" always offered when there is text | UI test with no model: type, one tap, spoken; no error shown | CI | S |
| U0-4 | Show the existing voice and history sections in Settings | UI test: turn history off and on from Settings; no top-level place shows "Coming in a future version" once U1 lands | CI | S |
| U1 | One shell: rail, bottom bar, Urgent; remove the other shell | Four `tab-*` elements, each at least 80 pt high in the rail; names whole at the largest text; audit clean in both orientations on all four places; Urgent speaks a phrase in two taps with no model | CI | M |
| U2 | Talk layout with typed input and a scripted assistant | Layout tests at 1210, 834, 500, 375 and 320 pt; one filled button; reading order as in section 4; greyscale screenshots tell all states apart | CI | L |
| U3 | Reply cards with Copy | Copied text equals the text on the card exactly; "Copied" is shown and announced; nothing is spoken | CI | S |
| U4 | Phrases tiles, groups and Edit mode | Speak in one tap; no delete control outside Edit; one column at the largest text | CI | M |
| U5 | Conversations in the data, then the History browser | Migration test keeps every old entry; entries in one conversation stay together; delete can be undone | CI | L |
| U6 | Export to PDF and Markdown | Files match a stored example in en and pt-BR; text with `#`, `*`, emoji and line breaks survives; summary absent unless turned on; temporary file gone after sharing; no network | CI, Device for the share sheet | M |
| U7 | Settings sections | Every control named in the app's text exists where the text says | CI | M |
| U8 | Real mood, tips and reply notes in the U2 layout | Gates of `17` phase R6 and of `18` | CI, Device | L |
| U9 | Quick and Live screens | Stop and Cancel hittable in every state; countdown held while Switch Control or VoiceOver is on; gates of `17` section 7.5 | CI, Device | M |
| U10 | Use by people | VoiceOver, Switch Control and keyboard-only: start, reply, copy, stop, find and export. At least five neurodivergent users say in their own words what each state means; findings written down | Device, Human | M |

U1 depends on U0-1. U2 and U3 follow U1. U5 comes before U6. U4 and U7 can run beside U2.
U10 should start with the mockups now, before U2 is built.

**Contracts.** Two changes go through the contract owner (A0). `AppDestination` drops
`personalize` (saved state maps to `settings`; `communicate` keeps its raw value and only its
title changes). History gains a conversation, with an identifier, title, start, end and summary.

**Tests that will change.** `E2E01NavigationTests`, `AccessibilitySmokeTests`,
`ShellUITestSupport`, `ShellLayoutTests`, `ShellNavigationLayoutHostedTests` and the contract
tests for destinations all expect five places or the sidebar.

## 10. Conflicts with other documents

Not edited here. They need a decision or a correction.

1. **"Nothing is saved" would be untrue.** `17` section 13.5 uses it for the on-screen notice and
   the spoken one ("It records nothing"). The later decision stores a summary of what others said.
   The mockups say "No audio is kept", which is true but does not mention the summary.
2. `17` section 13.6 makes mood "a compact strip". The owner has since made it the main thing, so
   here it is a full panel that can be folded.
3. `17` section 13.5 has mood off by default, which leaves the main feature hidden. See question 1.
4. `17` decision 19 keeps other people's speech out of the user's sentences. A tip that offers a
   calmer reply because of what others said comes close to that. In this design the tip offers a
   fixed phrase ("Ask for a pause") or asks for a softer version of the user's own words. `18`
   should confirm.
5. `06` section 2 lists five places, and section 3 puts Personalize on its own screen.
6. The legal questions in `17` section 13.7 still apply to anything that reads the mood of people
   nearby, now for the first release.

## 11. Questions for the owner

Each has a recommendation. The mockups follow them, except the longer notice in question 4.

1. **Should the app ask to turn on conversation reading at first start?** Yes: one clear screen
   that explains it, then the user chooses. It stays off until they say yes.
2. **Is the labelled rail right, or do you want a standard sidebar?** The rail.
3. **May Personalize move into Settings?** Yes.
4. **What should the notice to other people say, given that a summary is kept?** "Listening. No
   audio is kept. A short summary is saved." Final wording after legal review.
5. **Should an export include the summary of what others said?** Off each time, and the user can
   turn it on.
6. **Should the countdown wait while Switch Control or VoiceOver is on?** Yes. It changes the
   countdown behaviour you chose, for these users only.
7. **Should copied text reach your other Apple devices?** iPadOS can share the clipboard between
   them. Keep it on this iPad by default, with a setting to share it.
8. **Which chat apps matter most?** Copy works with all of them. A keyboard or share extension
   would save steps, but is separate work.

## 12. Mockups

Self-contained HTML in `mockups/`: no scripts, no network. Open in a browser at the size given.
They use the app's light colour tokens. Text in them is invented, icons are placeholders and not
Apple's symbols, and the font differs from the iPad's. They were drawn and checked in Chromium
only, so they show layout and wording, not how SwiftUI will render.

| File | Shows | Size |
|---|---|---|
| `main-landscape.html` | Talk, Choose mode, replies ready | 1210 x 866 |
| `main-portrait.html` | Same | 834 x 1242 |
| `main-narrow.html` | Same, compact | 375 x 866 |
| `sidebar.html` | Navigation today (redrawn from code), recommended, largest text, narrow | 1210 x 866 |
| `history.html` | Conversation list and detail | 1210 x 866 |
| `history-export.html` | Export panel | 1210 x 866 |
| `mood-states.html` | All states, and in greyscale | 1210 x 600 |

Each height includes a 32 px label that says "MOCKUP". Not drawn: dark mode for whole screens,
Quick and Live, Phrases, Settings, and pt-BR, whose words are often longer.
