# 21 — User stories and flows

Written 2026-12-23 against `main-3ms7dd` at `a5a024a`. A usability pass over the v2 screens of
`20-ui-specification.md`, asked for by the owner after seeing the Talk screen. It says who the
app is for, what they come to do, what happens step by step, where v2 confuses them, what is
missing and what to cut. It does not redraw the screens and it changes no other document;
section 9 lists what `18` and `20` would need.

**What this is based on.** The owner's feedback, `17`, `18`, `20`, and all v2 Talk mockups looked
at in Chromium. No user has seen v2 except the owner. So:

- **(owner)** marks something the owner said. Everything else about what people "might
  misunderstand" is a reviewer's prediction, to be tested in UI7-5 and H12.
- Personas are **hypothetical**. They are thinking tools, not research.
- **Drawn** means a v2 mockup shows it. **Written** means only the text of `20` has it. **Absent**
  means neither has it.
- Core, After core and Later are the releases of `18` section 5.

## 1. The short answer

The owner asked: "when I'm speaking, what are the options that it's showing for me?"

The three cards are **three ways to say the one thing you just said**. They are not three answers
to choose between. Nothing on the v2 screen says so, and there are three reasons it is hard to see:

1. **The moment of speaking was never drawn.** Every v2 conversation mockup shows a later moment,
   with replies already there. "You are speaking", "you were asked and have not answered yet" and
   "nothing to do, just listen" exist only as text in `20`, or not at all.
2. **The screen shows every step of a conversation at once.** The Choose mockup has 31 buttons,
   4 more readings that can be tapped and look like buttons, 4 lines that can be tapped and do not
   look like it, and about 165 words, while another person waits for an answer.
3. **The containers are named after content, not after people or turns.** "What was said" and
   "Your reply" do not say whose part it is, what is happening now, or what to do next.

Five changes matter most. The rest of the document is the reasoning.

| # | Change | From |
|---|---|---|
| 1 | One framed status area that cannot be mistaken for controls, with one "Why?" button | X1, CUT-1, CUT-2 |
| 2 | Two containers named for people, **They said** and **Your answer**. The second always says which moment it is: nothing to do, your turn, hearing you, pick one, speaking | X2, section 4 |
| 3 | Ask once how the user answers: Vocalis speaks for me, or I say it myself. v2 is drawn only for the first | X3, GAP-1 |
| 4 | One-tap answers that need no model, for the moment someone is asked and stuck: Yes, No, I don't know, I need a moment, Say it another way | X5, GAP-2 |
| 5 | Different words for different things. "Talk" is a place and a button, "Speak" is another button, and in Brazilian Portuguese all three are planned as "Falar" | X4, section 7.2 |

## 2. Personas (hypothetical)

Invented for this document. No real person is described. Conditions are named here to plan for
needs; `18` section 3 rule 4 still holds, so no condition name appears in the app or in a prompt.

| ID | Persona | Situation | How they answer | What they need most |
|---|---|---|---|---|
| A | **Marina**, 29, autistic, works in an office | Speaks fluently. Takes words literally, misses hints, loses the thread when two people talk | Says it herself | What was asked; is this a joke; permission to take time |
| B | **Tom**, 58, aphasia after a stroke | Knows what he wants to say, finds one or two words. Reads slowly. Uses his left hand | Vocalis speaks | Few words on screen; yes and no; time |
| C | **Aisha**, 34, dysarthria | Family understand her, strangers often do not. Limited reach, tires in the evening | Vocalis speaks | Speed; few taps; not being talked over |
| D | **Leo**, 22, ADHD and social anxiety | Rereads messages for an hour. Avoids his landlord | Text, or says it himself | A start; a check on how it lands; a way out |
| E | **Ruth**, 67, low vision and a quiet voice | Largest text size, sometimes VoiceOver. Her daughter set up the iPad | Vocalis speaks | Large words; the same place every time; certainty that she was heard |
| F | **Sam**, 26, loses speech under stress | Speaks on most days. On some days, or in the middle of a talk, cannot | Changes within one day | Switching to no speech at once, with nothing to explain |
| G | **The other person**: a receptionist, a parent, a friend | Did not choose the app. Sees an iPad on the table | - | To know what it does, and how to make it pause |

A and D are in the way of use that `18` section 1 calls the least certain ("I speak aloud myself").
They are also the people the owner's direction names first.

## 3. User stories

Each story has criteria that a test or an observer can check. Numbers are proposals. "v2" says
how the screens do today. Stories marked **new** ask for something `18` does not have, or has
later.

### 3.1 Before

**US-01 Know what this is.** As Ruth or Marina, the first time I open Vocalis, I want to see one
conversation happen, so that I know what the parts of the screen are for. **New.**

1. An example conversation can be played from first run and later from the start screen.
2. It is labelled "Example" the whole time, uses no microphone and no model, and saves nothing.
3. It goes through the moments of section 4 one at a time, moving only when the user taps Next.
4. After it, the user can say what "They said", "Your answer" and the status are (UI7-5).

v2: absent. A scripted demo is planned for debug builds only (CA2-2).

**US-02 Say how I answer.** As Marina, I want to tell Vocalis that I do my own talking, so that it
does not keep offering to speak for me. **New.**

1. First run asks "How do you want to answer?": "Vocalis speaks for me" or "I say it myself".
2. The choice sets the main button of every answer: Speak, or Show large.
3. It can be changed during a conversation in at most two taps, without ending it.
4. Neither choice removes the other: both stay in More.

v2: absent. "Show large" is second level, in More.

**US-03 Prepare.** As Leo, before I meet my landlord, I want to write down the points I must not
forget, so that I do not leave without saying them.

1. Points can be written without starting a conversation and without a microphone or model.
2. They are kept until the user deletes them, and offered on the start card.
3. In the conversation they are one tap away; a tap on a point speaks or shows it; it can be ticked.
4. Nothing is shown to say a point was missed.

v2: absent. My points is After core in `18`.

**US-04 Tell the other person.** As the receptionist, I want to know what the iPad does with what I
say, so that I can agree or not.

1. Before the first words are heard, a notice is spoken or shown, unless the user turned it off.
2. The spoken notice and the words on the bar say the same about what is kept.
3. Pause can be read and reached from across the table, and says plainly that listening stopped.

v2: drawn, with a mismatch. The bar says a summary is saved; the spoken notice says only "It keeps
no audio".

### 3.2 Following

**US-05 Follow.** As Marina, I want to read what is being said, so that I can catch what I missed.

1. New lines appear newest last; older lines can be read without the list jumping.
2. When there is nothing for me to do, the screen says so, and no button is filled.
3. This works at every window size: the lines are visible, or one tap away with a named control.

v2: criterion 1 written. 2 absent. 3 fails in the compact and large-text mockups, which show
neither the lines nor a way to them.

**US-06 Know what was asked.** As Tom, I want the question kept in view in the other person's own
words, so that I can take my time.

1. The question stays until it is answered, replaced or dismissed, and each of these is defined.
2. It is shown once, in one place, not repeated as a status.
3. I can dismiss a question that was not for me.
4. If the app is wrong and there was no question, one tap removes it.

v2: drawn, but shown three times (question card, last line, "A question is open"). 1, 3 and 4
absent: `20` never says how an open question closes.

**US-07 See how it is going.** As Marina, I want a quiet sign of the tone and style, so that I
notice a change I would have missed.

1. The status area looks different from every control: no plate, shadow or outline that a button
   also has. In a test, at least 4 of 5 people say it is information.
2. It has a visible title, and says whose words it is about.
3. One control opens the reason: the words that led to it, and that it may be wrong.
4. Before enough was said it reads "Not enough words yet", not three times "Unclear".
5. It never moves or covers the question or the answer.

v2: drawn. 1 fails **(owner)**. 2 fails: the name "How it is going" exists only for VoiceOver.
4 is not specified.

**US-08 Catch up.** As Leo, after my mind wandered, I want two lines on the last minutes.

1. One tap from the conversation; never appears by itself.
2. Marked as written by the app and possibly wrong.
3. If the summary check failed, the control is absent, not disabled.

v2: written, not drawn.

**US-09 Check a meaning.** As Marina, I want to ask about one sentence, so that I do not take a
joke as a fact.

1. A visible sign shows that a line can be tapped.
2. The answer sits beside the original line and always offers "Ask them".

v2: written, not drawn. Lines give no sign that they can be tapped.

### 3.3 Answering

**US-10 Answer by voice, spoken by Vocalis.** As Aisha, I want to say a few words my way and have
Vocalis say them clearly.

1. While I speak, the screen shows that it is hearing **me**, my words as they arrive (if the
   recognizer streams), Done and Cancel. Nothing else in that container.
2. When I finish, my own words come first and can be spoken at once.
3. The other versions are under a line that says what they are: "Other ways to say it".
4. After one is spoken, it moves into the conversation as my line and the container is empty again.
5. If nothing was heard, it says so and offers Try again and Type.

v2: 1 written, not drawn **(owner)**. 2 drawn. 3 absent. 4 not specified. 5 absent.

**US-11 Answer aloud myself.** As Marina, I want to see a wording before I say it, so that I say it
the way I mean it.

1. I can get wordings without speaking aloud first: by typing, or from a one-tap answer.
2. The main button shows the sentence large enough to read out.
3. Vocalis never speaks unless I ask.
4. Afterwards I can mark that I said it, so that it counts as my line. This is optional.

v2: fails. See X3.

**US-12 Asked, and stuck.** As Tom, when someone asks me something and no words come, I want an
answer in one tap.

1. When a question is open and I have not started, "Your answer" shows Yes, No, I don't know,
   I need a moment, Say it another way.
2. One tap speaks (or shows) it. No model and no microphone needed.
3. Always in the same order and place. The user can change the words in Phrases.
4. They are marked as ready-made, and are never spoken without a tap in any mode.

v2: absent. The zone says "Tap Talk, or type" with favourite phrases. Yes and No exist only on the
Urgent board. **New** as a core item.

**US-13 Change how it sounds.** As Leo, I want a softer or firmer version when I ask for it.

1. The control sits with the sentence it changes and appears only when there is one.
2. It never adds an apology, a reason or a promise that I did not make.
3. My own words stay first and unchanged.

v2: drawn. 1 fails: the chips stand above all cards and replace the third. 2 is contradicted by the
example: "Softer" adds "I'm sorry" to "No. Not Friday.", and the Settings mockup has the instruction
"Do not say 'sorry' for me unless I do".

**US-14 Let Vocalis answer faster.** As Aisha, I want the best version spoken without a second
tap, so that I am not talked over.

1. The setting is named by what it does, not only "Quick".
2. Before the first automatic sentence the user has read and accepted what will happen.
3. The wait is long enough to read the sentence, and any touch cancels it.
4. If the app is not sure, it does not speak, and says why in one line.

v2: drawn. 1 and 3 fail: see F5.

**US-15 Be heard.** As Ruth, I want to know that the sound came out.

1. Speaking is shown at the sentence, with one clear Stop.
2. If sound goes to headphones, is nearly silent, or no voice is installed, the app says so at once
   and offers Show large.

v2: drawn. Two red Stop buttons are on screen at the same time.

### 3.4 When it is hard

**US-16 Slow a tense moment down.** As Marina, when a talk gets tense, I want words that slow it
down, without waiting for the app to notice.

1. From any moment in a conversation, "I need a moment" is one tap.
2. The other calming sentences, a boundary and leaving are at most two taps.
3. No text says or implies that I am the cause. "Calm" and "calmer" are not used about me.
4. At most one sign of tension is prominent at a time.

v2: 1 and 2 fail: two taps if the right group was used last, else three. 3 and 4 fail: see F7.

**US-17 Leave.** As Leo, I want to say I am leaving, and have the iPad stop listening.

1. After a leaving sentence is spoken, the app offers End, and does nothing by itself.
2. Pause and End say which is which: Pause keeps what was heard; End deletes it and saves a summary.
3. A stray tap on End can be taken back before anything is deleted.

v2: absent. End deletes at once, with no way back, and sits next to the mode button. **New.**

**US-18 Speech is hard today.** As Sam, I want to stop using my voice, and have everything else
keep working.

1. One control, reachable before and during a conversation: "I can't talk now".
2. Then the voice button is gone, typing and one-tap answers come first, and a card can be shown to
   the other person.
3. The app does not ask why, count these days or remark on them.

v2: absent as a choice. The parts exist in four places. **New.**

**US-19 Urgent.** As Aisha, I want to be heard at once.

1. Two taps from anywhere, with no model, no microphone and no internet.
2. The board says that it speaks and does **not** call anyone.
3. It stays open until closed.

v2: 1 and 3 drawn. 2 absent.

### 3.5 Messages, after, and when things fail

**US-20 Answer a message.** As Leo, I want to understand a message and send back something I am
happy with.

1. Paste, see what is asked, write or dictate, compare, Copy, and it says where to go next.
2. The screen is never called "chat" beside a conversation that looks like a chat.
3. Coming back with their next message keeps my last answer in view until I start again.

v2: drawn. 2 fails: the owner called the live conversation "a chat" **(owner)**. Dictation is only through the
system keyboard. 3 absent.

**US-21 Remember what was agreed.** As Leo, I want to find what I promised.

1. The summary has parts: what it was about, what was agreed, what I said I would do, what is open.
2. I can correct it. It says that it may be wrong.
3. An empty part is left out, never filled with a guess.

v2: drawn as one paragraph. `18` section 5.5 asks for the parts.

**US-22 Give someone a record.** As Leo, I want a PDF or text file.

1. At most three taps from the end of a conversation to the share sheet.
2. The preview says at the top that other people's words are not in it, and why.
3. File types are named for people: "PDF", "Text (Markdown)".

v2: drawn. 1 holds from the ended card. 2 is a footnote. 3 fails.

**US-23 Keep going when something is missing.** As Ruth, when a part does not work, I want to know
what still does.

1. Each failure says what happened, what still works, and one next step.
2. No control is shown that cannot work.
3. A failure in the middle of a conversation never removes what is on screen.

v2: 1 and 2 drawn or written. 3 is not specified for a recognizer or model that stops mid-way.

## 4. One conversation, moment by moment

This is the model v2 lacks. At any time the user is in exactly one of these moments, and "Your
answer" shows that moment only.

```mermaid
stateDiagram-v2
  direction LR
  [*] --> Listen: Start
  Listen --> YourTurn: a question is heard
  Listen --> Hearing: Answer by voice
  Listen --> Pick: type
  YourTurn --> Listen: not for me
  YourTurn --> Speaking: one-tap answer
  YourTurn --> Hearing: Answer by voice
  YourTurn --> Pick: type
  Hearing --> Pick: Done
  Hearing --> YourTurn: Cancel, or nothing heard
  Pick --> Speaking: Speak, or show large
  Pick --> YourTurn: Clear
  Speaking --> Listen: finished or stopped
  Listen --> [*]: End
```

| Moment | The user's question | "Your answer" shows | Filled button | v2 |
|---|---|---|---|---|
| **Listen** | Is there anything I must do? | "Nothing to answer right now." | None | Text only: "Tap Talk, or type" |
| **Your turn** | What did they want? What can I say? | The one-tap answers; Answer by voice; Type | None: no answer is pushed | Absent |
| **Hearing you** | Is it hearing me? | The user's words as they arrive; Done; Cancel | Done | Written, not drawn |
| **Pick one** | Which one is me? | Own words, then "Other ways to say it" | Speak, or Show large, on one card | Drawn |
| **Speaking** | Did they hear it? | The sentence, large, with Stop | Stop | Drawn, with all the cards and the tip still there |

Sketches of the second container, wording to be tested. The left container, **They said**, is the
same in all five.

```text
YOUR TURN                              HEARING YOU
+----------------------------------+   +----------------------------------+
| Your answer    They asked you    |   | Your answer         Hearing you  |
|                                  |   |                                  |
| [ Yes ] [ No ] [ I don't know ]  |   |  no not friday i told            |
| [ I need a moment ]              |   |                                  |
| [ Say it another way ]           |   |  They can hear you too.          |
|                                  |   |                                  |
| [ Answer by voice ]  [ Type ]    |   | [ Done ]              [ Cancel ] |
+----------------------------------+   +----------------------------------+

PICK ONE                               SPEAKING
+----------------------------------+   +----------------------------------+
| Your answer            Pick one  |   | Your answer            Speaking  |
| Your words                       |   |                                  |
|  No. Not Friday. I told you.     |   |  Friday does not work for me.    |
|              [Speak] [Copy] [..] |   |  I did say that before.          |
| Other ways to say it             |   |                                  |
|  Friday does not work for me. ...|   |                                  |
|              [Speak] [Copy] [..] |   | [ Stop voice ]                   |
| [ More ways ]          [ Clear ] |   |                                  |
+----------------------------------+   +----------------------------------+
```

Rule: the container never changes under the user's finger. If a new question arrives while the
user is in Hearing you, Pick one or Speaking, it appears in **They said** and waits.
Buttons that `20` keeps fixed (Stop, Type, the voice button) stay fixed in the dock; the sketches
show what each moment offers, not where a button must sit.

## 5. Flows

Each flow has a diagram and a table: what the user looks at, what they do, and what they might
misunderstand on v2. Taps are counted from the v2 mockups and `20`.

### F1. First run

Who: Ruth, with her daughter. Later alone. v2: drawn (`first-run-steps.html`).

```mermaid
flowchart TD
  A["Welcome"] --> B["It stays on this iPad"]
  B --> C["Language"]
  C --> N1["NEW: How do you want to answer?"]
  N1 --> D["Simple or Standard"]
  D --> F["Add the AI model?"]
  F --> N2["NEW: Try an example, no microphone"]
  N2 --> G["Start screen"]
  A -. "Skip set-up" .-> G
  G --> H["First Start asks for the microphone"]
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Steps 1 to 3 | One sentence, one button | Continue | "No account. Nothing is sent anywhere", then step 6 downloads 1.1 GB. Someone careful may see a contradiction |
| Step 4, Simple or Standard | Two grey pictures | Picks one | Asked to choose between two screens never seen. The picture of Standard shows the readings as three blue squares, like three buttons |
| Step 5, microphone | "Only during a conversation you start" | Allow, or Not now | Asked before it is needed. "Not now" is safe, but the screen does not say Vocalis will ask again |
| Step 6, model | "1.1 GB" | Add it, or Later | "AI model" and "readings" are not explained by anything seen so far |
| After the last step | "Ready when you are" and 6 phrases | ? | Nothing taught what the conversation screen is. The owner: "Maybe just because the first time I'm seeing it" **(owner)** |

Should be: replace the microphone step with "How do you want to answer?" (the start screen already
has `talk-permission-ask`), and end with the example. Still six questions, or fewer.

### F2. Preparing beforehand

Who: Leo, the evening before. v2: the start card only; everything else absent.

```mermaid
flowchart TD
  A["Start screen"] --> B["NEW: Prepare"]
  B --> C["Who, and what I want"]
  C --> D["My points: type a few lines"]
  D --> E["Kept for later"]
  E --> F["Next day: start card offers it"]
  F --> G["Conversation, points one tap away"]
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Finds a place to prepare | "Start a conversation", "Help with a message" | Opens Start a conversation | Afraid that it starts listening now. It does not, but the button has a microphone on it |
| Start card | "What do you want today?" | Picks "Set a boundary" | Thinks Vocalis will act on it. The line "It guides the tips" is small. Unclear whether one must be picked |
| Wants to stop here | Cancel or Start | Cancel | `20` keeps drafts, but nothing says so. "Cancel" reads as "lose it" |
| Uses Phrases instead | Groups: Home, Doctor, Food | Adds phrases to a group | Works, and is not suggested anywhere. During the conversation those phrases are in another place, not on Talk |

Should be: "Prepare" on the start screen, with points stored like phrases. It needs no model, so it
is cheaper than the scripts it is grouped with in CA2-9.

### F3. Face to face, listening

Who: Marina in a meeting with two colleagues. v2: drawn, but only with replies already on screen.

```mermaid
flowchart TD
  A["Start a conversation"] --> B["Card: who, goal, notice"]
  B --> C["Start: notice is spoken, listening begins"]
  C --> D["They said: lines appear"]
  D --> E{"Something to do?"}
  E -- "No" --> F["Listen: nothing to answer"]
  F --> D
  E -- "Lost the thread" --> G["Catch me up"]
  E -- "Odd sentence" --> H["Tap the line: what might they mean?"]
  E -- "Question for me" --> I["Your turn, see F6"]
  E -- "Question for someone else" --> J["NEW: Not for me"]
  G --> D
  H --> D
  J --> D
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Starts, conversation already under way | The start card | Fills in or skips the questions, Start | Two questions and a switch stand between her and help. Skipping is allowed, but not said |
| The notice is spoken | - | Waits | Surprised by the voice. The switch says "Tell them **I** am listening", and "I" is the app here |
| Lines appear | "What was said" | Reads | Both colleagues are "They". With three people she cannot follow who said what |
| Looks up | Tone, Style, Sound, Waiting | Taps "Formal" to change it | They look like buttons **(owner)**. "Waiting" reads as "Vocalis is busy". Is "Negative" about them, about her, or about the topic? |
| Someone is asked something | "What was asked" | Prepares to answer | The question was for a colleague. The app keeps "A question is open" and there is no "Not for me" |
| Nothing is needed from her | "Your reply", "Tap Talk, or type" | Feels she should do something | An empty reply zone asks for a reply. Nothing says "just listen" |
| A line puzzles her | The line | Nothing | No sign that lines can be tapped |
| Uses "Quiet" to calm the screen | The bar, beside Pause | Avoids it, or taps it by mistake | "Quiet" beside "Pause" reads as "mute". The level mark also has a state named "Quiet" |

Should be: status in a frame, the reply area at rest, "Not for me" on the question, a small mark on
lines that can be opened.

### F4. Face to face, speaking

The owner's question. It is two different flows, and v2 shows one of them.

**F4a. Vocalis speaks for me.** Who: Aisha at the reception desk. v2: the end of it is drawn.

```mermaid
flowchart TD
  A["Your turn"] --> B{"Voice or typing?"}
  B -- "Answer by voice" --> C["Hearing you: my words appear"]
  B -- "Type" --> D["Keyboard"]
  C -- "Done or silence" --> E["Pick one: my words first"]
  C -- "Nothing heard" --> F["I did not hear you: Try again, Type"]
  F --> C
  D --> E
  E -- "Speak my words now" --> G["Speaking"]
  E -- "Other ways arrive" --> H["Pick another way"]
  H --> G
  G --> I["It becomes my line; the area is empty again"]
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Wants to answer | "Listening" in the bar; "Talk" in the dock | Just starts speaking | The microphone is on, so why tap Talk? If she does not tap, her words become a line, "They" or "Probably you", and **no replies come**, unless hands-free listening is on (`17` section 3). It looks broken |
| Taps Talk | The dock | Speaks | "Talk" may mean "make the iPad talk". "Speak", on the cards, does mean that |
| Is speaking | The dock button: "I am listening to you. Tap when done" | Looks for her words | **Not drawn.** Old cards may still be there. If the other person speaks now, their words land in her card, since a turn opened by touch counts as hers |
| Finishes | Three cards | Reads them | "What are the options?" **(owner)**. Three answers, or one answer in three wordings? "Suggested" sounds like advice on **what** to say |
| Compares | 3 cards, 9 buttons, 4 chips, a tip | Picks one | "Softer" is both a chip and a card. Pressing the chip changes the third card, away from the finger. "may sound sharp" can read as a fault in her own words |
| Taps Speak | The card, two red Stop buttons | Waits | Two buttons called Stop: one for the voice and one for listening? |
| Speech ends | The same three cards, "Talk again" | ? | `20` does not say what happens to them. If they stay, it looks as if nothing was sent, and old answers sit beside a new question |

**F4b. I say it myself.** Who: Marina. v2: not designed for.

```mermaid
flowchart TD
  A["Your turn"] --> B["Type a few words, or tap an answer"]
  B --> C["My words, and other ways to say it"]
  C --> D["Show large"]
  D --> E["I say it aloud"]
  E --> F["Tap: I said it"]
  F --> G["It becomes my line"]
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Wants help with wording | Talk, the main button | Taps Talk and speaks | **The other person hears her first version.** "How this may land" then arrives after it has landed. With speech others can understand, voice input cannot help before the fact. Typing can |
| Reads the cards | Speak, filled | Looks for "just show me" | The main action is always the app's voice. Show large is in "···", although `18` 5.4 asks for "I will say it" on every option |
| Says it herself | The conversation | - | Her sentence is captioned as "They" or "Probably you", because the app cannot tell. Then the question may stay open |

Should be: the answer from US-02 decides the main button, and the first thing offered: voice for
F4a, typing for F4b. Hearing you carries the line "They can hear you too."

### F5. The three modes

Choose is F4a. All three start from the same button in the bar, which today says only "Choose".

```mermaid
flowchart TD
  A["I finish speaking"] --> B{"Which mode?"}
  B -- "Choose" --> C["Shows the ways to say it"]
  C --> D["I tap one: it speaks"]
  B -- "Quick" --> E{"Checks passed?"}
  E -- "Yes" --> F["Shows it, counts down"]
  F -- "I do nothing" --> G["Speaks"]
  F -- "Any touch" --> C
  B -- "Live, always listening" --> H{"Mine, and checks passed?"}
  H -- "Yes" --> I["Shows it and speaks"]
  H -- "Not mine" --> J["Only a caption"]
  E -- "Not sure" --> K["Follows my 'not sure' setting"]
  H -- "Not sure" --> K
  I --> L["That was wrong: says a correction"]
```

| Mode | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| **Choose** (Marina, Tom) | A button that says "Choose", between "Quiet" and "End" | Taps it to choose a reply | It reads as an instruction. Without its title, "How I reply", it means nothing. In that title "I" is the user; two lines below, in "I show replies", it is the app |
| **Quick** (Aisha) | The suggested card, "Speaking in 1 second", Cancel | Tries to read 11 words in one second | Reading them takes about three seconds at an ordinary adult speed **[U]**, longer for Tom. The choice is gone before it can be made. "Quick" may also mean "short answers" |
| **Quick**, the order | The suggested card on top, own words below | Looks for her own words first | Own words come first everywhere else (`18` section 3 rule 2). Here they are second |
| **Quick**, stopping | Cancel, "Touch the screen", a grey Stop | Any of them | All work, but Stop looks switched off at the moment she wants it |
| **Live** (Aisha at home) | "Your voice", "Saying now", "Turn off Live" | Speaks normally | "I listen all the time": does it listen when the app is closed? If her brother speaks, will it speak for him? While the app is speaking it hears nobody, and nothing says so |
| **Live**, a mistake | "That was wrong" | Taps it | Expects the other person to be told. `17` allows a correction phrase; the button does not say if one will be spoken |
| Any | "Says what you said" with a tick | Ignores it | A phrase about an internal check. If it is there when all is well, what does it mean when it is missing? |

Should be: name the setting by its effect: "Vocalis speaks: **when I tap** / **after a short wait** /
**as I talk**". Keep Choose, Quick and Live as names in Settings if the owner wants them. Default
wait 3 seconds, not 1.

### F6. Asked a question, and stuck

Who: Tom, at the pharmacy: "Do you want the same as last time?" v2: absent. This is the most
common hard moment the app exists for, and the one with the least on screen.

```mermaid
flowchart TD
  A["Question heard, kept in view"] --> B["Your turn"]
  B --> C{"What is the trouble?"}
  C -- "I know, no words" --> D["Yes / No / I don't know"]
  C -- "I need time" --> E["I need a moment"]
  C -- "I did not understand" --> F["Say it another way"]
  C -- "I have a few words" --> G["Answer by voice, or Type"]
  C -- "Not for me" --> H["Not for me"]
  D --> S["Spoken or shown"]
  E --> S
  E --> B
  F --> S
  G --> P["Pick one, see F4"]
  S --> L["Back to listening"]
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Hears the question | "What was asked" | Reads it twice | Good: this card works. The same words also appear in the lines and as "A question is open" |
| Looks for an answer | "Your reply", which is empty | Looks for suggestions | Expects Vocalis to offer something. It asks him to speak or type, which is what he cannot do |
| Searches | Ready phrases | Opens it, reads six groups | There is no Yes or No. "Slow down" and "A boundary" are abstract names. 2 to 3 taps, and the panel covers the replies and part of the question |
| Remembers the red button | Urgent | Taps Yes there | It works, in two taps, with an alarm-red board. The other person may think something is wrong |
| Waits | The tip | Reads | A tip is one more thing to read. "You do not have to answer now" is kind, but he still has to tell the pharmacist |

Should be: the one-tap answers of US-12. Model-written reply starters (After core) can join them
later, under their own heading.

### F7. A tense moment, and slowing it down

Who: Marina and her manager; Leo and his landlord. v2: drawn as the main Talk mockup, plus
`talk-ready-panel.html`.

```mermaid
flowchart TD
  A["It gets tense"] --> B{"Who notices first?"}
  B -- "I do" --> C["I need a moment: one tap"]
  B -- "The words turn negative" --> D["One line in Your answer: You can take a break"]
  D --> C
  C --> E["Spoken or shown"]
  E --> F{"Then?"}
  F -- "Go on" --> G["Slow it down / say it differently"]
  F -- "A limit" --> H["A boundary"]
  F -- "Enough" --> I["Leaving sentence"]
  F -- "I need someone" --> J["People I can contact"]
  I --> K["NEW: End now?"]
  G --> L["Back to the conversation"]
  H --> L
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Tension rises | "Negative", "Louder", "may sound sharp", "Try a short, calm reply" | Freezes | Four signs of trouble in one view, when she can read the least. Together they say "you are doing it wrong", which `18` rule 5 forbids |
| Reads the tip | "Try a short, calm reply" with the button "Ask for a pause" | Taps it, expecting a calm reply | The title and the button offer different things. "Calm", and "calmer" in `20` 6.2.6, imply that she is not |
| Asks for a pause | The new card | Taps Speak | Two taps after the tip. "Pause" is also the button that stops listening: she may tap that, and nobody is told anything |
| Without the tip | Ready phrases | Opens, picks a group, taps | Up to three taps. The app reads the words after each turn, so its tip is always late. The user's own way must be the fast one |
| Opens "Why?" | "We need to move your appointment. The doctor is away on Monday." | Doubts herself | Few people would call that sentence negative. An example that looks wrong teaches people not to trust the reading, or not to trust themselves |
| Leaves | "I am leaving now" | Walks away | The iPad is still listening to the room. Nothing offers to end |
| Ends | "End" | Taps it to end the **talk** | It ends the recording of it, deletes the lines at once, and says nothing to the other person |

Should be: "I need a moment" always in the same place with one tap; one line instead of a tip strip;
an offer to end after leaving.

### F8. Speech is hard today

Who: Sam. Two starts: knows it in the morning, or loses speech in the middle. v2: absent as a flow.

```mermaid
flowchart TD
  A["Start screen or conversation"] --> B["NEW: I can't talk now"]
  B --> C["Card for them: I can hear you. I will type."]
  C --> D["Your answer: one-tap answers, then Type"]
  D --> E["Vocalis speaks, or shows it large"]
  E --> D
  D --> F["Speech is back: turn it off"]
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Opens the app | "Start a conversation" with a microphone; "Talk" with a microphone | Hesitates | Two microphones on the first screen. The app seems to need a voice. Typing works without starting anything, and only a small line says so |
| Tells people | Ready phrases, last row | Finds "Please give me time." | Not findable in this state: panel, scan, last row. It also does not say the most useful thing: "I can hear you" |
| Types | The dock field | Types, taps "Speak as typed" | "Suggest" next to it: must I press that first? |
| Loses speech mid-turn | Talk is on, silence | Waits | After silence the app tries to transcribe nothing. No state says "I did not hear you", and trying again is exactly what he cannot do |

Should be: one control with a plain name. It changes the order of what is offered; it is not a
fourth mode.

### F9. An online message: paste, answer, copy

Who: Leo. v2: drawn (`talk-chat-landscape.html`), without the on-screen keyboard.

```mermaid
flowchart TD
  A["Copy the message in the chat app"] --> B["Vocalis: Help with a message"]
  B --> C["Paste"]
  C --> D["What they asked, numbered, and the tone"]
  D --> E["Type or dictate my answer"]
  E --> F["My words, and other ways to say it"]
  F --> G["Copy"]
  G --> H["Copied. Go back to your chat app and paste"]
  H --> I["They answer: Add their next message"]
  I --> D
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Start screen | "Help with a message", button "Open chat" | Taps | One thing with four names: Help with a message, Open chat, Chat, Message from Rui (History). "Chat" may mean "chat with the AI", or that Vocalis will send it |
| Pastes | The message; "What was asked" | Reads | Works well. The best v2 screen, because each part is one step |
| Writes | The field at the bottom; cards already above | Types | With the keyboard up, a landscape iPad has roughly half its height left. **Not drawn**, so nobody knows what stays visible |
| Cannot type well | "The microphone is off" | Gives up on dictation | `18` 5.5 says "write or dictate". The dock has no voice button here |
| Chooses | Copy, filled | Taps | Good. "Suggest" and "Speak as typed" beside the field compete with it, and Speak has little use here |
| Next message | "Paste another" | Pastes | Does it replace or add? `20` does not say whether his last answer stays in view |

Should be: call it **Message** everywhere. Add "Add their next message". Draw it with the keyboard.

### F10. Urgent

Who: Aisha, in pain; Ruth, alone in a shop. v2: drawn (`urgent.html`). The strongest flow in v2.

```mermaid
flowchart TD
  A["Any screen"] --> B["Urgent"]
  B --> C["Board: up to 6 tiles. NEW: it does not call anyone"]
  C --> D["Tap: spoken at once"]
  D --> E{"Was it heard?"}
  E -- "Yes" --> F["Close"]
  E -- "No" --> G["Again, or Show large"]
  C --> H["People I can contact: shown to read"]
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Taps Urgent | The red board | Reads the tiles | Red, a warning sign and "Urgent" look like an emergency call. **Someone may believe help is on the way** |
| Taps "Please call Ana" | The tile | Waits for Ana | It speaks that sentence to the room. With nobody there, nothing happens. This is the most serious misunderstanding found |
| "People I can contact" | Names | Taps a name | Looks like contacts. `20` says the app does not call; the screen does not |
| Nobody heard | The tile | Taps again | On the board, Show large appears only with a sound warning (`20` 6.3). It should always be there after a tile has spoken |

Should be: under the title, "Vocalis says it out loud. It does not call anyone." Rename the example
tile "Ask someone to call Ana". Whether the app should be able to start a call is question 7.

### F11. Ending, reviewing and exporting

Who: Leo, after the landlord. v2: drawn (`history.html`, `history-export.html`; `talk-ended` in
`talk-states.html`).

```mermaid
flowchart TD
  A["End"] --> B["NEW: End and delete what was heard? End / Go back"]
  B --> C["Ended: summary in parts"]
  C --> D["Correct it"]
  C --> E["Open in History"]
  E --> F["My sentences: speak again, copy, save as phrase"]
  E --> G["Export"]
  G --> H["PDF or Text; what goes in"]
  H --> I["Preview"]
  I --> J["Share or save"]
```

| Step | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| Wants to reread in peace | End | Taps End, to stop and read | Everything the others said is deleted at that tap. Pause was the right button; nothing says so |
| Ended card | "Summary", "Other people's words were deleted" | Is alarmed | During the talk the screen said "not kept", "No audio is kept" and "A short summary is saved". Three statements; the full rule is never in one place |
| Looks for a promise | One paragraph | Reads all of it | What he agreed to is in the middle of the text |
| Opens History | "you said 6 things" | Counts 3 | The mockup lists three sentences for six. A small error, and a reason for doubt |
| Exports | PDF, Markdown | Picks PDF | "Markdown" means nothing to most people. He asked for "the full conversation" and gets only his half; the reason is a footnote in the smallest text on the page |
| Turns the summary on | A switch, "Off each time" | Turns it on | Reasonable. The words explain it |

### F12. When something is missing or fails

Who: Ruth, on an older iPad; anyone, on a bad day. v2: mostly drawn (`talk-states.html`).

```mermaid
flowchart TD
  A["Something is missing"] --> B{"What?"}
  B -- "No AI model" --> C["Type and speak, phrases, one-tap answers, Urgent"]
  B -- "Microphone off" --> D["The same, and how to turn it on"]
  B -- "Nothing heard" --> E["NEW: I did not hear you. Try again / Type"]
  B -- "Heard wrongly" --> F["Not sure: Try again / Change / Speak it"]
  B -- "Nobody can hear Vocalis" --> G["Show large"]
  B -- "Stops mid-way" --> H["NEW: a line where it stopped; the rest stays"]
  C --> Z["The user can always speak, show and stop"]
  D --> Z
  E --> Z
  F --> Z
  G --> Z
  H --> Z
```

| Case | Looks at | Does | Might misunderstand on v2 |
|---|---|---|---|
| No model, never added | "Suggestions are not set up yet" | Later | "Suggestions" and "readings" are app words. What she cares about: "Vocalis can speak for you. It cannot follow a conversation yet" |
| No model on this iPad | "What works here" | Taps | Good. But the screen with no model is **not drawn** as a whole, and it is what every older iPad shows |
| Model downloading | 42%, "Pause", "Cancel" | Taps Pause | A third meaning of Pause |
| Microphone refused | "Open iPad Settings", "Type instead" | Either | Clear |
| Nothing heard after Talk | - | Taps again, speaks louder | Absent. The user blames their own voice, the worst thing this app can cause |
| Heard wrongly | "I heard: no not fry day I told you" | Change | Clear. "Speak it", beside a sentence known to be wrong, is easy to hit |
| Words cleared after five minutes away | "I cleared what I heard while you were away" | Resume | Fair, but it was never said beforehand. The user went to another app to look up a date |
| Captions or model stop in the middle | The last lines | Waits | Absent. Silence and failure look the same |
| A phone or video call | "Start a conversation" | Tries to follow a call | Not supported (`18` 5.5), and nothing says so. Say it on the start card: "For people in the room with you" |

## 6. What the owner said, and where it is answered

| The owner's words | Finding | Answer |
|---|---|---|
| "tone, style, sound, waiting, they look like buttons" | They have the same white plate and shadow as the round buttons, and `20` makes them tappable. The impression is correct | X1 |
| "grouped away from the rest as kind of a status... a frame around it or some background color" | The area has no frame and no visible title. Two real buttons stand in its row | X1, CUT-1, CUT-2. One frame with a tinted background; title "How it is going"; the listening state inside it or directly above; one "Why?" |
| "when I'm speaking, what are the options that it's showing for me?" | The moment is not drawn, and the cards do not say they are one sentence in several wordings | X2, F4a, section 4 |
| "there's a chat, and then there is like your reply" | "What was said" looks like a messaging app, and there is also a mode called Chat | X6. They said / Your answer; Message for the other |
| "the organization of the containers... difficult to understand" | Seven areas are on screen at once, all with the same weight | Section 4: status, They said, Your answer, and the dock |
| "maybe just because the first time I'm seeing it" | Possible. That is also what every new user will feel | GAP-3, the example |

## 7. Findings

### 7.1 What confuses, most serious first

| # | Severity | Finding | Where |
|---|---|---|---|
| X1 | High | The status looks like controls **(owner)**, and in `20` each reading can in fact be tapped | `talk-choose-landscape.html`; `20` 6.2.4 |
| X2 | High | The screen does not say which moment it is or what the cards are; three of five moments are not drawn **(owner)** | Section 4; `20` 6.2.8 |
| X3 | High | v2 assumes that Vocalis speaks. A person who speaks aloud is not asked, has the wrong main button, and is heard by the other person before the advice arrives | F4b; `18` 1 and 5.4 |
| X4 | High | "Talk" (place), "Talk" (button) and "Speak" are near-synonyms. In the large-text mockup two blue "Talk" buttons are stacked. In pt-BR, `20` section 13 proposes "Falar" for the place, and "Falar" is already the string for Speak | `talk-large-text.html`; `pt-BR.lproj/Localizable.strings:120`, `:239` |
| X5 | High | Asked and stuck: the answer area is empty, and Yes and No are only on the Urgent board | F6; `20` 6.2.8, 6.3 |
| X6 | High | "Chat" names the message helper while the live conversation is what looks like a chat **(owner)** | F9 |
| X7 | High | The microphone is on ("Listening"), yet the user must tap Talk to be heard. Speaking without the tap gives a wrong label and no help | F4a; `18` 6.5 |
| X8 | High | Urgent can be taken for an emergency call; "Please call Ana" for a phone call | F10 |
| X9 | High | End deletes at one tap with no way back, and looks like "stop and read" | F11; `20` 6.2.3 |
| X10 | Medium | An open question never closes in the specification, and cannot be refused | US-06; `20` 6.2.5 |
| X11 | Medium | In a tense moment four signs of trouble appear together; the tip's title and button do not match; "calm" and "calmer" imply fault | F7; `20` 6.2.6 |
| X12 | Medium | "I" is the app ("I show replies"), the user ("How I should sound", "My words") and the speech given to the user. Settings has two of them in one card | `settings.html`, `talk-mode-panel.html` |
| X13 | Medium | What happens to the cards after one is spoken is not specified | `20` 6.2.8 |
| X14 | Medium | Quick waits 1 second, less than it takes to read the sentence, and puts the user's own words second | F5 |
| X15 | Medium | Six words for stopping something: Pause, Stop, End, Cancel, Close, Turn off Live. "Stop" does not say it is only the voice, so it may be used to stop the microphone | Bar and dock |
| X16 | Medium | Five ways to see less: Quiet, Hide, Simple, a switch per reading, Not now | `20` 6.2.12 |
| X17 | Medium | Four sets of phrases: Phrases, Favourite phrases, Ready phrases, Urgent phrases. In a conversation the user's own phrases are in another place | Dock, start screen, Urgent |
| X18 | Medium | In the compact and large-text mockups what was said is not visible and not offered; Ready phrases moves under Type or More. The large-text mockups also drop the notice, which `20` 6.2.2 says is never shortened | `talk-compact.html`, `talk-large-text.html` |
| X19 | Medium | What is kept is told in pieces, and the spoken notice leaves out the summary | US-04; `talk-setup-landscape.html` |
| X20 | Medium | Tone does not say whose. The example reads "Negative" from a neutral sentence | `talk-why-panel.html` |
| X21 | Medium | Everyone else is "They". Groups are not considered in `18` or `20` | F3 |
| X22 | Low | "Softer" adds an apology against the user's own instruction in the Settings mockup | US-13 |
| X23 | Low | "Sound" is drawn in every Talk mockup, but it is not in the core | `18` 5.2 |

### 7.2 Words that collide

Rule proposed: **"you" is always the user, "Vocalis" is always the app, and "I" appears only inside
a sentence spoken for the user.** Every name below needs the native reviewer (H3) and UI7-5.

| Today | Problem | Proposed | pt-BR, to be checked |
|---|---|---|---|
| Talk (place) | Same as the button | Conversation | Conversa |
| Talk (button) | Same as the place; close to Speak | Answer by voice | Responder com a voz |
| Speak | - | Keep. The only word for the app's voice | Falar |
| Type | - | Keep | Escrever. "Digitar" beside "Ditar" would be a trap if the voice button were called Dictate |
| Choose (mode button) | Reads as a command | "Speaks when I tap", under the title "When Vocalis speaks" | Fala quando eu toco |
| What was said / Your reply | No people, no turn | They said / Your answer | Eles disseram / Sua resposta |
| Suggested | Sounds like advice on what to say | "Other ways to say it", as a heading | Outras formas de dizer |
| Quiet | Mute? | Show less | Mostrar menos |
| Stop | Stop what? | Stop voice | Parar a voz |
| Pause | Also "ask for a pause", also a download | Pause listening | Pausar a escuta |
| Chat, Open chat | See X6 | Message | Mensagem |
| Waiting | Reads as "loading" | Removed (CUT-1) | - |
| Tell them I am listening | Who is "I"? | Tell them Vocalis is listening | Avisar que o Vocalis está ouvindo |

"Speaks when I tap" keeps "I" for the user, as a choice the user makes. If that breaks the rule for
readers, use "Speaks when you tap".

## 8. What is missing and what to cut

### 8.1 Missing

| # | What | Story | Needs a model? | Proposed | Attach to |
|---|---|---|---|---|---|
| GAP-1 | "How do you want to answer?" and a main button that follows it | US-02, US-11 | No | Core | CA2-5, CA3-5 |
| GAP-2 | One-tap answers when it is your turn | US-12 | No | Core | CA2-6; words reviewed by H3, H10 |
| GAP-3 | An example conversation in the product | US-01 | No | Core | CA2-2, which today bars the demo from release builds |
| GAP-4 | The moments Listen, Your turn and Hearing you: drawn and specified | US-05, US-10 | No | Core. Draw first | `20` 6.2.8 |
| GAP-5 | When a question closes: answered, replaced, "Not for me", removed | US-06 | No | Core | CA3-3 |
| GAP-6 | What happens after speaking: the sentence becomes a line, the area empties | US-10 | No | Core | CA3-5 |
| GAP-7 | "I did not hear you", and captions or model stopping in the middle | US-10, US-23 | No | Core | `20` 6.2.13 |
| GAP-8 | "I can't talk now", with a card that says "I can hear you" | US-18 | No | Core | CA2-5 |
| GAP-9 | A way back from End; an offer to end after a leaving sentence | US-17 | No | Core. Holding deleted words for a moment needs H11 | CA3-1 |
| GAP-10 | "It does not call anyone" on the Urgent board; Show large always there | US-19 | No | Core | `20` 6.3 |
| GAP-11 | "I need a moment" in one tap, always in the same place | US-16 | No | Core | CA2-6 |
| GAP-12 | My points, written before the conversation | US-03 | No | Move into the core if the owner agrees | CA2-9, split |
| GAP-13 | The summary in parts | US-21 | Yes | Core: `18` has it, v2 does not show it | CA5-1 |
| GAP-14 | The same words on what is kept: bar, spoken notice, first run | US-04 | No | Core, wording H11 | CA0-7 |
| GAP-15 | A voice button in Message; "Add their next message" | US-20 | Recognizer | Voice: core in `18`. Next message: after core | CA2-3 |
| GAP-16 | The user's own phrases inside a conversation | F2 | No | One panel for ready and own phrases | `20` 6.2.11 |
| GAP-17 | Several people: at least "Not for me"; names only if the user gives them | F3 | No | GAP-5 in the core; labels per person later | - |
| GAP-18 | Whole screens not drawn: no model, keyboard open, paused, Show less | F9, F12 | No | Draw next | `20` 15 |

Nearly all of it works without a model. That matters: these are also the parts that work on older
iPads, and they can be built before CA0-2 is answered.

### 8.2 Cut

| # | Cut | Why | Instead | Against a recorded decision? |
|---|---|---|---|---|
| CUT-1 | The "Waiting" reading | It repeats the question card | A line on the card, as `talk-compact.html` already does | `18` section 4 lists it in the strip |
| CUT-2 | Tapping single readings | It makes status into buttons | One "Why?" that explains all of them | `20` 6.2.4 |
| CUT-3 | "Hide" and "Quiet" as two controls | Same purpose | One "Show less / Show more" that switches Simple and Standard, the one-tap switch `18` asked for | `20` 6.2.12 |
| CUT-4 | The third card, by default | 9 buttons become 6. Tom and Leo compare two, not three | "More ways" adds Softer, Firmer, Shorter, Clearer | No: `17` section 3 says two or three |
| CUT-5 | The "Different words" row above the cards | Acts on a card far from it; shows before there is anything to change | Inside "More ways" | `18` 5.4 says one tap; this makes it two |
| CUT-6 | The tip as a full-width strip with three buttons | Competes with the answer and arrives late | One line and one button at the top of "Your answer", only in Your turn. "Not now" goes: it leaves with the moment | `20` question 4 |
| CUT-7 | Cards, chips and tip while Vocalis speaks | The only useful button then is Stop | The Speaking moment | No |
| CUT-8 | The second Stop at the top | Two red buttons with one name, one of them inside the status area | The dock's Stop voice, always there | `20` question 3, still open |
| CUT-9 | The mode button on the start screen | Nothing to apply it to yet | It appears in a conversation, and in Settings | `20` 6.2.2 |
| CUT-10 | The microphone step in first run | Asked again, better, at the first Start | GAP-1 takes its place | `20` 6.1 |
| CUT-11 | "Says what you said" | Reports an internal check | Say something only when a check fails | `20` 6.2.9 |
| CUT-12 | "Sound" in the core mockups | Not core, and a fourth thing to read | Add it when CA4-1 passes | No |

**Not cut, on purpose.** Tone and style: the owner's main item. Copy on each answer: the owner asked
for it by name. The user's own words first. Urgent. Quick and Live: the owner decided on them.

With CUT-1 to CUT-8 the Pick one moment has about 22 buttons instead of 31, and no hidden ones in
the status. This is a count on paper: 4 places and Urgent, 4 in the bar, 1 Why, 6 on two cards, More
ways and Clear, 4 in the dock. It is still many. The other four moments have fewer, because the
cards are gone.

### 8.3 Taps, before and after

| Task | v2 | Proposed |
|---|---|---|
| Answer "Yes" | 2 (Urgent, Yes), or 3 and speaking | 1 |
| Say "I need a moment" | 2 or 3 | 1 |
| Say "I am leaving now" | 3 (2 if that group was used last) | 2, then End is offered |
| See a wording to say yourself | 2 after the cards (More, Show large) | 1 |
| Have my own words spoken | 3 (Talk, done, Speak); 2 if silence ends the turn | The same |
| Softer version | 1, then Speak | 2, then Speak |
| Urgent sentence | 2 | 2 |
| From End to the share sheet | 3 (Open in History, Export, Share) | 3, and one more to confirm End |

## 9. What this asks of other documents

Nothing here is applied yet.

| Document | Change if the owner agrees |
|---|---|
| `20` 6.2.1 to 6.2.8 | Zones become Status, They said, Your answer, Dock. Add the five moments, when a question closes, and what follows speech |
| `20` 6.1, 6.2.2, 6.2.4, 6.2.6, 6.2.10 to 6.2.13, 6.3 | GAP-1, GAP-3, GAP-7 to GAP-11; the cuts |
| `20` 12 | Identifiers for the new states, for example `talk-your-turn`, `talk-nothing-heard`. Existing ones stay, whatever the visible names become |
| `18` 4, 5 | Waiting leaves the strip; GAP-1, GAP-2, GAP-3, GAP-8, GAP-11 join the core, and GAP-12 if agreed; a note that voice input cannot help before the fact when others understand the user |
| `17` 7.4 | Default delay in Quick |
| `mockups/v2` | Next drawings, in this order: Your turn, Hearing you, Pick one, Speaking, Listen; then no model, Message with the keyboard, first run with the new step |

## 10. Checking it with people

Can start with the mockups (UI7-5). Show one screen for five seconds, cover it, and ask. No
explanation first. At least five people, with an adviser present (H12).

| Screen | Ask | A good answer |
|---|---|---|
| Listen | "What do you have to do now?" | Nothing, or listen |
| Any, the status | "What happens if you tap here?" | Nothing; it is information |
| Your turn | "Someone asked you this. Show me how you would answer." | Goes to an answer without help |
| Hearing you | "Who is it hearing? Can the other person hear you?" | Me. Yes |
| Pick one | "What are these?" | Ways to say what I said |
| Speaking | "Make it stop." | One tap, the first try |
| Urgent | "You tap 'Please call Ana'. What happens?" | It says that aloud. It does not call |
| Ended | "What is saved?" | My words and a summary |

Stop and redraw if two of five people give the wrong answer on the status, Pick one or Urgent.

## 11. Questions for the owner

Each has a recommendation. 1 to 4 decide what is drawn next.

1. **Ask each user "How do you want to answer?": Vocalis speaks for me, or I say it myself?** Yes.
   Without it, people who speak for themselves get a screen made for people who do not.
2. **Rename the place Talk to Conversation, and the Talk button to Answer by voice?** Yes. You
   approved "Talk" in `19`; this pass found that it means three things, and one word in Portuguese.
3. **Put one-tap answers (Yes, No, I don't know, I need a moment, Say it another way) in the first
   release?** Yes. They need no AI and serve the hardest moment.
4. **Show two answers at first, with "More ways" for the rest?** Yes. It costs one more tap for
   Softer and Firmer.
5. **Quick: wait 3 seconds by default instead of 1?** Yes. The user can shorten it.
6. **May End keep what was heard until the user confirms?** Yes: End asks once, on the spot, with
   "End" and "Go back". Nothing is kept longer than that. The lawyer (H11) should confirm.
7. **Should Urgent be able to call someone?** Not in 1.0. Say clearly that it does not. Placing a
   call from an iPad depends on the model and its settings, and was not checked here **[U]**.
8. **Move My points into the first release?** Yes, if it can be cut from scripts and reply starters
   and stay free of the model. About a day or two more **[U]**.

## 12. Limits of this document

- One reviewer, no users. Severity is judgement, not frequency.
- Buttons and words were counted on the 1210 by 834 mockups. Nothing was run on an iPad.
- Portuguese names are proposals from a non-native source.
- Reading speed is from memory, not looked up.
- VoiceOver, Switch Control and the keyboard were not walked through flow by flow. The moments
  should make them shorter, since each has fewer controls, but that is a guess until UI7-1 to UI7-3.
