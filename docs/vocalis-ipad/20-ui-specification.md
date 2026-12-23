# 20 — UI specification

Written 2026-12-23 against `main-3ms7dd` at `ff9c88f`. Nothing here is built. Step IDs start
with `UI`. `U` steps are those of `19-ui-redesign-notes.md`, `CA` those of
`18-conversation-assistant.md`, `R` and decisions those of `17-roadmap-to-original-vision.md`.

This is the document to build the interface from. It keeps the findings and the four places of
`19` (Talk, Phrases, History, Settings, with Urgent apart), which the owner approved, and the
content of the conversation screen of `18`. It replaces the layout parts of `19` (sections 3.1,
4, 5, 6 and 7) and the zone positions of `18` section 4. Section 13 lists each difference.

The owner's direction for this document:

> It feels very stiff, doesn't really feel like an iOS application for iPad, looks like a
> website. We need to make it much more organic, much more integrated, something futuristic,
> clean, minimal, but also understandable. People with vision issues, with speech issues, can
> navigate it easily... do more like single-page application instead of opening many modals and
> try to do things more fluid, animating in and out.

**The design in short.** One canvas. Nothing is pushed on top of it by the app: no sheets, no
full-screen covers, no alerts of our own. Four places share the canvas and keep their state. A
small floating layer of glass controls (the place switcher, the conversation bar, the dock)
sits over solid content. Anything secondary opens from the control that was tapped, grows out
of it, and goes back into it. Stop is always on screen while the app speaks. Every state has a
word and a shape; colour and motion only repeat what the words already say.

How to read the labels: **[V]** verified today on Apple's documentation page for that symbol
(name and availability); **[R]** reported second-hand; **[U]** unverified. There is no Mac here,
so **nothing in this document has been compiled or run**, and the mockups were drawn and checked
in Chromium only.

## 1. Sources and limits

- Code read: `ios/Vocalis/App/`, `VocalisFeatures`, `VocalisDesignSystem`, `VocalisContracts`,
  `ios/VocalisUITests/`, `ios/VocalisTests/`.
- Apple pages read today (section 16 has the list): the SwiftUI symbol pages for every API named
  here, "Adopting Liquid Glass", and the Human Interface Guidelines pages on materials,
  modality, motion, tab bars, sidebars, layout, windows and haptics.
- Not known, and not claimed: how Liquid Glass, `matchedGeometryEffect` and the zoom transition
  actually look and perform; real spacing; what VoiceOver says; the Switch Control scan order;
  how the system keyboard and the dock interact; behaviour on iPadOS 18 against 26. Each of
  these has a device step in section 11.
- All sizes are in points at the default text size. All text scales with Dynamic Type.

Three facts from Apple that shape the design:

1. "Liquid Glass forms a distinct functional layer for controls and navigation elements" and
   "Don't use Liquid Glass in the content layer" (HIG, Materials) **[V]**. So glass is used for
   three control surfaces and for panels, and never behind sentences the user reads.
2. "Translucency and fluid morphing animations ... can adapt to people's needs ... If you use
   standard components from system frameworks, this experience adapts automatically. Ensure you
   test your app's custom elements" (Adopting Liquid Glass) **[V]**. Our glass surfaces are
   custom, so each has an explicit fallback (section 3.1). Whether `glassEffect` alone honours
   Reduce Transparency is **[U]**, and the design does not depend on it.
3. "Avoid placing controls or critical information at the bottom of a window", because "people
   often relocate a window in a way that hides its bottom edge" (HIG, Layout and Windows)
   **[V]**. The Talk dock is at the bottom, by the hands, as `19` decided. So Stop is also shown
   at the top whenever the app speaks (section 6.2.7).

## 2. Design principles

Each is a rule a reviewer can check.

1. **One canvas.** The app never presents its own sheet, full-screen cover, alert or popover.
   The only things that appear over the canvas come from iPadOS (section 4.5). A source check
   fails the build otherwise (UI1-4).
2. **Things come from where you tapped.** A control that opens something becomes that thing and
   takes it back. Nothing slides in from an edge that the user did not touch.
3. **Content is solid, controls float.** Sentences, readings and settings sit on opaque
   surfaces. Glass is for the place switcher, the conversation bar, the dock and panels.
4. **A word and a shape for every state.** Colour, motion, sound and vibration repeat a state.
   They never carry one alone.
5. **One filled button.** At most one filled primary button is on screen. Stop, while the app
   speaks, is the only other solid control, and it is red.
6. **Nothing moves by itself.** Positions and names of controls do not change between states.
   No tip, banner or reading moves the page, covers a reply or closes on a timer.
7. **Always a way to speak and a way to stop.** Typing and "Speak as typed", phrases, Urgent and
   Stop work in every state, including no model, no microphone and no internet.
8. **Calm.** Motion is short and follows a tap. Nothing pulses, flashes or bounces for
   attention. Nothing is announced unless the user asked for it.
9. **Describe, do not grade.** All wording follows the dignity rules of `18` section 3.
10. **Same order everywhere.** Reading order, focus order and scan order are the visual order.
    Narrow windows and large text stack the same parts in the same order.

## 3. Visual language

Mockup: `mockups/v2/tokens.html`.

### 3.1 Layers and materials

| Layer | What is on it | iPadOS 26 and later | iPadOS 18 | Reduce Transparency, or Increase Contrast |
|---|---|---|---|---|
| Atmosphere | Soft colour behind everything | `MeshGradient` **[V, iOS 18]**, three slow blobs of the atmosphere tokens | The same | Flat `background`. No gradient under Increase Contrast |
| Content | Cards with sentences, lists, settings | `surface`, radius 24, no border, hairline shadow | The same | `surface` with a 2 pt `border` outline, no shadow |
| Controls | Place switcher, conversation bar, dock, Urgent, search field, panels | `glassEffect(.regular, in:)` inside one `GlassEffectContainer` per group **[V, iOS 26]**; buttons on it use `.regular.interactive()` **[V]** | `Material.regular` **[V, iOS 15]** in the same shape, a 1 pt light edge, one soft shadow | `surface`, 2 pt `border` outline, no blur, no shadow |
| Stage | First run, Urgent board, Show large, app lock | As Controls for the Urgent board; flat `background` for the others | The same | Solid |

Rules:

- All four cells of a row have the same shape, size and position. Only the fill changes, so
  layout tests run once.
- The availability check lives in one place, the `vocalisSurface` modifier (section 10.3).
  Feature code never names `glassEffect` or a material.
- Text on a control surface is `textPrimary` or `primary`. On iPadOS 18 the material is given a
  `surface` tint at 55% so text keeps its contrast over any content **[U, to measure on a
  device]**.
- Content never scrolls under the place switcher or the dock in 1.0: they have their own
  reserved space. Scrolling content under glass (`scrollEdgeEffectStyle(_:for:)` **[V, iOS
  26]**) is polish for UI8.
- No custom blur, no glass on glass, no glass inside a card.
- Panels are glass with a `surface` tint at 84%, because they hold several lines of text.
- `UIDesignRequiresCompatibility` **[V, iOS 26]** is not set: the app takes the new system look
  for the keyboard, menus, the share sheet and system dialogs.

### 3.2 Colour tokens

The fourteen roles of `VocalisColor` stay as they are, with their four audited values. Six
roles are added. "IC" is Increase Contrast.

| Role | Use | Light | Dark | Light IC | Dark IC |
|---|---|---|---|---|---|
| `background` (exists) | Canvas | `#F5F6F8` | `#101317` | `#FFFFFF` | `#000000` |
| `surface` (exists) | Cards | `#FFFFFF` | `#1C2128` | `#FFFFFF` | `#0E1115` |
| `textPrimary` (exists) | Text, icons | `#1B1F24` | `#F2F4F7` | `#000000` | `#FFFFFF` |
| `textSecondary` (exists) | Labels, notes | `#4A5260` | `#B4BCC8` | `#2E3440` | `#D8DEE8` |
| `primary` (exists) | The one filled button, selection outline | `#1F5FBF` | `#6FA3F5` | `#0B3F94` | `#9CC2FF` |
| `secondary` (exists) | Plain button fill | `#E3E8F0` | `#2B3340` | `#D5DCE8` | `#2B3340` |
| `border` (exists) | Outlines | `#7A8494` | `#7C8696` | `#4A5260` | `#B4BCC8` |
| `statusError` (exists) | Errors, Urgent, Stop | `#B3261E` | `#FF8A80` | `#8E1510` | `#FFB3AD` |
| **`accentSoft`** | The user's own lines, tip, summary, selected chip | `#E4EDFB` | `#1A2A44` | `#D6E4FA` | `#14233B` |
| **`separator`** | Hairlines; decoration only | `#D9DEE6` | `#2E3641` | `#4A5260` | `#B4BCC8` |
| **`onUrgent`** | Text on a solid Stop | `#FFFFFF` | `#1B0A08` | `#FFFFFF` | `#000000` |
| **`atmosphereNeutral`** | Atmosphere, default and Neutral | `#D6E3FC` | `#172848` | none | none |
| **`atmosphereWarm`** | Atmosphere, tone Negative | `#F6E4C8` | `#38290F` | none | none |
| **`atmosphereCool`** | Atmosphere, tone Positive | `#CFEFE7` | `#0F2E2B` | none | none |

Unclear uses a grey atmosphere (`#E3E7ED`, dark `#1A1F27`); Mixed uses one warm and one cool
blob. Two fixed companion tints, lilac `#E6DEFA` (dark `#261D44`) and pale teal `#DDF0F4` (dark
`#10302F`), fill the other two blobs so the canvas is never one flat colour. These three are
constants of `Atmosphere`, checked by the same contrast test as the roles.

Contrast of the pairs the new roles create, computed from the values above with the WCAG
formula (the same one `SRGBColor.contrastRatio` uses). Minimum for text is 4.5, or 7 under IC;
for outlines 3, or 4.5 under IC.

| Pair | Light | Dark | Light IC | Dark IC |
|---|---|---|---|---|
| `textSecondary` on the atmosphere tint with the least contrast (light: lilac; dark: warm) | 6.0 | 7.3 | 12.5 | 15.5 |
| `primary` on the same tint | 4.7 | 5.5 | 9.8 | 10.4 |
| `textSecondary` on `accentSoft` | 6.7 | 7.5 | 9.7 | 11.7 |
| `primary` on `accentSoft` | 5.2 | 5.6 | 7.6 | 8.7 |
| `primary` on `surface` | 6.1 | 6.3 | 9.8 | 10.4 |
| `statusError` on `surface` | 6.5 | 7.1 | 9.3 | 11.1 |
| `border` on `background` | 3.5 | 5.1 | 7.9 | 11.0 |

Rules:

- Add each new pair to `VocalisColorPair.audited`; `ColorTokenTests` then checks it (UI0-5).
- **Red means Urgent, Stop or an error.** It is never used for tone, and "Negative" is never red.
- The atmosphere repeats the tone. It is not a reading: no text names it, VoiceOver does not
  mention it, it changes only at a turn boundary, over two seconds, and it can be turned off in
  Settings. It is off under Increase Contrast.
- Status colours (`statusInfo`, `statusSuccess`, `statusWarning`, `statusError`) are used on
  `surface` or `background` only, never on the atmosphere or on glass.
- Reading shapes are drawn in `textPrimary`. A reading never has its own colour.

### 3.3 Type

`VocalisTypography` stays. Every token maps to a text style, scales through the accessibility
sizes and is never capped. Three tokens are added.

| Token | Text style, weight | Size at default | Use |
|---|---|---|---|
| `largeTitle` (exists) | `.largeTitle`, bold | 34 | Place titles: Phrases, History, Settings |
| `title` (exists) | `.title`, bold | 28 | Conversation title, panel titles |
| **`reading`** | `.title2`, bold, rounded design | 22 (drawn at 24 in the mockups) | The word of a reading: "Negative", "Formal" |
| `communication` (exists) | `.title2`, regular | 22 | Any sentence that can be spoken |
| **`caption`** | `.title3`, regular | 20 | What was said; messages |
| `headline` (exists) | `.headline`, semibold | 17 | Card headings, button labels |
| `body` (exists) | `.body`, regular | 17 | Explanations |
| `callout` (exists) | `.callout`, regular | 16 | Notes on a reply, helper lines |
| `footnote` (exists) | `.footnote`, regular | 13 | Times in History only |
| **`display`** | `.largeTitle`, bold, scaled 2.5 times with `@ScaledMetric` **[V]** | 86 | Show large |

Rules:

- Nothing on Talk is smaller than `callout`. `footnote` is for times and file names.
- The rounded design (`Font.Design.rounded` **[V]**) is used for `reading` and for the countdown
  number only. It makes the readings look like one family. Everything else is the default
  design.
- Line length: sentences wrap at the card width; explanations stop at `VocalisContentWidth`.
- No text is truncated. The only exception is the one-line echo of the sentence being spoken in
  the conversation bar and the dock, and the full sentence is always on its card.
- Bold Text (`legibilityWeight` **[V]**): regular becomes medium, semibold becomes bold.
- Numbers that change in place use `monospacedDigit()` **[V]**.

### 3.4 Shape

| Radius | Use |
|---|---|
| Capsule | Everything on the control layer: switcher, bar, dock, buttons, chips, search field |
| 32 | Panels and the Urgent board |
| 24 | Cards, tiles, the selected list row |
| 20 | Insets inside a card: summary, text areas |
| 12 | Fields inside a form row (the existing `VocalisRadius.medium`) |

All corners are continuous. On iPadOS 26 a shape nested in another uses `ConcentricRectangle`
**[V, iOS 26]** behind the availability check; on 18 it uses the table. `VocalisRadius` gains
`card` (24) and `panel` (32); `large` (20) stays.

Minimum sizes: 44 for any control; 56 for anything on Talk, in a reply or in a list row; 72 for
Talk and Stop; 76 for a place in the switcher; 80 for Urgent. At least 8 between two controls.
`VocalisTouchTarget` gains `talk` (72) and `place` (76).

### 3.5 Depth

Three levels, and no more: atmosphere, content, controls. A stage replaces all three.

- Content has no visible shadow in dark mode and under Increase Contrast.
- Controls have one soft shadow (y 12, blur 32, 13% of a dark blue). It is removed with Reduce
  Transparency and Increase Contrast.
- A panel dims the canvas by 10%; a stage by 22%. The canvas under a panel stays live.
- No parallax, no tilt, no motion from the device moving.

### 3.6 Icons

SF Symbols, always beside a visible name. The only controls without a visible name are More
(three dots), Close (a cross) and Quiet screen; each has an accessibility label and the large
content viewer (`accessibilityShowsLargeContentViewer()` **[V]**). The shapes of the readings
are our own drawings (`mockups/v2/reading-states.html`), because no symbol set has one shape
per state that also survives greyscale. Symbol names below are from memory **[U]** and are
checked in the SF Symbols app in UI0-5: `bubble.left` (Talk), `square.grid.2x2` (Phrases),
`clock` (History), `slider.horizontal.3` (Settings), `exclamationmark.triangle` (Urgent), `mic`,
`keyboard`, `stop.fill`, `speaker.wave.2`, `doc.on.doc`, `ellipsis`, `pause.fill`, `play.fill`,
`lightbulb`, `pin`, `hand.raised`, `square.and.arrow.up`, `magnifyingglass`.

### 3.7 Haptics

**No iPad has a haptic engine** **[R: a reply on Apple's developer forum, found by search and
not opened]**. The HIG says only that "Apple Pencil Pro and some trackpads can provide haptic
feedback when connected to certain iPad models" **[V]**. So:

- No state, confirmation or warning may rely on vibration. `19` section 7 lists "vibration"
  under Accessibility settings and `17` section 13.6 an optional haptic for "Raised": both are
  dropped for iPad unless a device test shows a use (UI7-6).
- `sensoryFeedback(_:trigger:)` **[V, iOS 17]** is still attached in four places, because it is
  free and helps people with a Magic Keyboard trackpad or Pencil Pro: `.selection` on a place
  change, `.impact(weight: .medium)` when Talk starts and stops, `.success` on "Copied" and
  "Saved", `.warning` when a check did not pass. Whether these reach those accessories is **[U]**.
- All of it goes through `VocalisFeedback` (section 10.3), which is silent when the user turns
  it off.

### 3.8 Sound

Off by default. The app speaks for the user, and the microphone is open, so sounds are rare.

| Sound | When | Default |
|---|---|---|
| Listening started, listening stopped | The microphone opens or closes for the user's turn | Off; on when VoiceOver is running, because the spoken label would be picked up by the microphone |
| Replies ready | The options appear | Off |
| Copied | After Copy | Off |

- Short (under 150 ms), quiet, two pitches: up for start, down for stop. No melody.
- Never for tips, readings, errors or a conversation going badly.
- Played through the same route as speech; capture is paused while one plays (half-duplex, R0-7).
- Every sound has a visible change and a VoiceOver announcement. None is the only signal.

## 4. Navigation: one canvas

Mockups: `mockups/v2/navigation.html`, `motion.html`.

### 4.1 The parts

| Part | What it is | How many at once |
|---|---|---|
| **Place** | Talk, Phrases, History, Settings. The content of the canvas | Exactly one |
| **Panel** | A small surface that grew from a control and holds one task. The canvas around it stays live | None or one |
| **Stage** | One thing fills the canvas and takes focus: first run, Urgent, Show large, app lock | None or one |
| **System presentation** | Something iPadOS draws: a permission alert, the share sheet, a menu | iPadOS decides |

Always present, outside all four: the place switcher, the Urgent button, the status banner at
the top (`StatusBannerHost`, unchanged), and, while speech runs, Stop.

### 4.2 Places and the place switcher

One component, `PlaceSwitcher`, three looks. It is a custom view, not a `TabView`, for three
reasons. Two are recorded by the team in `ShellNavigationView.swift` and were not rechecked
**[R]**: the system bar does not pass accessibility identifiers on, and it pages its items at
large text. The third: on iPad the system tab bar sits at the top **[V, HIG]**, where the
conversation bar is. If the owner prefers a system control, `TabView` with
`.sidebarAdaptable` **[V, iOS 18]** is the fallback and section 6 still holds.

| Look | When | Geometry |
|---|---|---|
| Rail | Regular width, 600 pt and wider, standard text sizes | A glass capsule 92 wide, 16 from the leading edge, centred a little above the middle. Four items, each 76 by 76, icon 28 above the name. Urgent is a separate circle of 80, 16 from the bottom and leading edges |
| Capsule | Compact width | A glass capsule along the bottom, 10 from the edges, 72 high, four equal items with icon above name. The Talk dock sits directly above it. Urgent is a circle of 56 at the top trailing corner |
| Grid | Accessibility text sizes, at every width | Two by two at the bottom, icon beside name, each cell as high as its text needs. Urgent as in Capsule |

- Order and names never change: Talk, Phrases, History, Settings.
- The selected place has a bright "lens": `surface` fill, a 2 pt `primary` outline, bold name in
  `primary`, and the Selected trait. Solid blue is not used here.
- The lens slides between items (section 7, M1).
- When a conversation is running and the user is on another place, the Talk item shows a small
  dot, and its label for VoiceOver becomes "Talk, conversation running".
- The switcher cannot be hidden. It has no title and no app name.
- `AppDestination` loses `personalize` (a contract change, A0). `communicate` keeps its raw
  value, so `tab-communicate` and `screen-communicate` do not change; only the visible name
  becomes "Talk". A stored `personalize` maps to `settings`.

### 4.3 Panels

A panel is drawn inside the canvas. It is not a sheet: the app does not dim to black, the canvas
behind keeps updating, and Stop, Urgent and the place switcher stay usable.

| Panel | Opens from | Where it sits | Closes by |
|---|---|---|---|
| Mode chooser | The mode button in the conversation bar | Under the button, 470 wide | Picking a mode, Close, tapping outside, Escape |
| Why (a reading) | A reading, or "Why?" | Pushes down from the band, full width | "Why?" again, Close |
| Why (the tip) | "Why?" on the tip | Grows upward from the tip slot | Close |
| Line actions | A line in "What was said" | A row under the line | Tapping the line again |
| Ready phrases | "Ready phrases" in the dock | Grows upward from the button, 520 wide | Speaking one, Close |
| Start card | "Start a conversation" | In place of the two start tiles | Start, Cancel |
| Reply editor | More, Edit on a reply | The reply card itself becomes editable | Save, Cancel |
| Phrase editor | Add, or Change in Edit mode | A card beside the tiles (400 wide); below them in one column | Save, Close |
| Export | Export in a conversation | Replaces the conversation list; the conversation becomes the preview | Back, after sharing |
| Search | The search field | The field takes focus; results replace the list | Clear, Escape |

Rules:

- Opening a panel closes the open one. Drafts are kept in the place's store.
- Changing place closes the panel. If it held unsaved words, they are kept, and the panel
  shows "Draft kept" when it opens again.
- A panel never covers Stop, the dock's Talk button or the place switcher.
- In one-column layouts a panel that would not fit beside its content sits below the content it
  belongs to, in the scroll, never over it. Only the Mode chooser and Ready phrases float.
- A panel moves VoiceOver focus to its title when it opens and back to its opener when it
  closes. It is not marked modal.

### 4.4 Stages

| Stage | Opens from | Closes by | While it is open |
|---|---|---|---|
| First run | First launch, or "Run set-up again" in Settings | Finishing or "Skip set-up" | Urgent stays reachable |
| Urgent board | The Urgent button, from any place, panel or stage | Close, Escape, tapping outside | Speech from a tile cannot be covered; Stop is on the board |
| Show large | More, Show large on any sentence; "Show large" in the speaking capsule | Close, Escape | Speak, Copy and Stop are on it |
| App lock | Launch or return, when the user turned the lock on | The system check passing | Urgent stays reachable (question 5) |

A stage has the modal trait (`AccessibilityTraits.isModal` **[V]**), so VoiceOver and Switch
Control stay inside it. It is still a view in the canvas, drawn by us, and it grows from its
opener.

### 4.5 What iPadOS presents, and why each is unavoidable

| System presentation | When | Why it cannot be in the canvas | What the canvas shows first |
|---|---|---|---|
| Microphone permission alert | First "Allow microphone" | Only iPadOS can ask (`AVAudioApplication.requestRecordPermission` **[V, iOS 17]**) | Our own explanation with one button; the alert follows the tap |
| Speech recognition permission alert | Only if `SFSpeechRecognizer` is the recognizer chosen in CA0-3 (`requestAuthorization` **[V]**) | As above | The same explanation covers both |
| Share sheet | "Share or save…" in Export; More, Share on a sentence | `ShareLink` **[V, iOS 16]** or `UIActivityViewController` **[V]**; the app must not know where the file goes | The export preview and options |
| Paste | Chat: "Paste" | `PasteButton` **[V, iOS 16]** is a system button that pastes with no alert; reading the clipboard in code would raise one | A message card with the button |
| Menus | More on a reply, a sentence, a conversation; language and voice pickers | `Menu` **[V]** is the native, accessible way to show three to six rare actions. It opens from its button and is not a sheet | - |
| Bulk delete confirmation | "Clear all history", "Delete all my data" in Settings | `confirmationDialog` **[V]**, already used by the app: irreversible, rare, and people know this dialog. Single items use Undo instead | The count of what will be deleted |
| App lock check | When the lock is on | `LAContext` **[V]** draws Face ID, Touch ID or the passcode | The lock stage |
| iPad Settings | Microphone refused; adding a voice | The switch is in the Settings app (`UIApplication.openSettingsURLString` **[V]**) | What to change there, in one sentence |
| Keyboard, dictation, text editing menu | Any text field | System | The dock becomes the field (M8) |

Nothing else. In particular the app has no sheet for editing a phrase, editing a reply, the
speaking card, the mode, first run, Urgent, export options or settings, all of which are sheets
or dialogs today or were in `19`.

### 4.6 State machine

Pure Swift, tested on Linux (UI0-4).

```text
CanvasState
  place : talk | phrases | history | settings          exactly one
  panel : none | modeChooser | readingWhy(kind) | tipWhy | lineActions(turn) | readyPhrases
        | startCard | replyEditor(reply) | phraseEditor(phrase?) | export(conversation) | search
  stage : none | firstRun(step) | urgent | showLarge(sentence) | appLock
```

| # | Event | Guard | Result |
|---|---|---|---|
| 1 | `select(place)` | No stage | `place` changes; `panel` becomes none; drafts stay in stores |
| 2 | `select(place)` | A stage is open | Ignored. The switcher is not reachable under a stage |
| 3 | `open(panel)` | No stage; the panel belongs to the current place | `panel` is replaced |
| 4 | `open(panel)` | The panel belongs to another place | `place` changes first, then the panel opens (used by "Open Settings" in the Mode chooser, "Change these phrases" on the Urgent board) |
| 5 | `closePanel()` | - | `panel` becomes none |
| 6 | `present(urgent)` | Always | `stage` becomes urgent; the stage that was open, if any, is remembered and comes back on close |
| 7 | `present(showLarge)` | Not first run or app lock | `stage` becomes showLarge |
| 8 | `present(appLock)` | The lock is on, and the scene became active | `stage` becomes appLock; a remembered stage comes back after the check |
| 9 | `dismissStage()` | Not app lock | `stage` becomes the remembered stage, or none |
| 10 | `escape()` | - | First of: dismiss the stage (first run goes back one step; app lock ignores it); close the panel; in one-column layouts go from detail to list; otherwise nothing. Returns whether anything changed |
| 11 | Window resized, rotated, text size changed | - | No change to `CanvasState`. Only `CanvasMetrics` changes |
| 12 | Scene leaves the foreground | - | No change to `CanvasState`. Talk pauses listening (section 6.2.3) |

What persists:

- Across place changes, resizes and rotation: everything in the stores. Typed text, replies,
  the running conversation, the open conversation in History, the open section in Settings,
  search text, scroll position. This fixes N2 of `19`. Views are recreated; state is not in them.
- Across launches (`SceneStorage` **[V]**): the place, the open History conversation, the open
  Settings section. Not panels, not stages, except the first-run step, which
  `OnboardingStateStore` already keeps.
- Never: a running conversation. Listening never restarts by itself (`18` section 4).

Speech and listening are not part of this machine. They belong to the stores of section 10.2
and continue across every event above.

## 5. Layout, size classes and windows

One policy, `CanvasMetrics`, computed from the canvas size, the horizontal size class and the
text size. No view reads the size class itself.

| Layout | Condition | Place switcher | Talk | Phrases | History and Settings |
|---|---|---|---|---|---|
| Wide | Width 1000 or more, standard text | Rail | Band across; "What was said" (400) beside "Your reply" | 3 columns | List (370) beside detail |
| Medium | Width 600 to 999, standard text | Rail | One column, same order | 2 columns | List (320) beside detail from 760; below that, list or detail |
| Compact | Compact width, or under 600 | Capsule | One column; band and tip fold into a two-line strip | 1 column | List or detail |
| Large text | Any accessibility text size | Grid | One column; dock shows Talk and Stop; Type and Ready phrases under "More" | 1 column | List or detail |

Also:

- **Short** (height under 620, for example a 1100 by 520 window): the band folds into its strip
  and "What was said" shows only the pinned question, with "Show what was said".
- **Keyboard open**: the band folds into its strip, the dock becomes the text field above the
  keyboard, and the reply cards stay visible above it.
- Width is measured with `onGeometryChange(for:of:action:)` **[V, back to iOS 16]** on the
  canvas, because iPadOS 26 windows take any size inside the regular class. `UIRequiresFullScreen`
  is deprecated from iPadOS 26 and "will be ignored in a future release" **[V, TN3192]**, so the
  app must handle every size.
- Smallest supported window: 320 by 480, set with `UIWindowScene.sizeRestrictions` **[V]**.
  Whether iPadOS 26 honours it for every window mode is **[U]**. Below it, content scrolls.
- Sizes every layout test uses (`ShellLayoutTests` already has the first seven): 1210 by 834,
  834 by 1210, 900 by 700, 1100 by 520, 500 by 700, 375 by 600, 320 by 834, and 1366 by 1024.
- Beside another app (Split View on 18, a tiled window on 26): the same rules by width. Whether
  the microphone keeps working there is CA0-6.
- External display and Stage Manager on a display: the same rules; not tested in 1.0.
- Safe areas: the control layer keeps 16 from every edge and respects the safe area; on iPadOS
  26 the window controls take the top leading corner in windowed mode **[R]**, so the
  conversation bar starts after `safeAreaInsets.leading` and is tested in a window (UI8-3).
- Content never extends under the place switcher. The leading inset of content in Wide and
  Medium is 124.

## 6. Screens and states

Every state below has an accessibility identifier (section 12) and a test. "Filled" names the
one filled button of the state.

### 6.1 First run

Mockups: `mockups/v2/first-run.html`, `first-run-steps.html`. A stage. One question per step,
on the canvas, with one filled button. No sheet, no carousel that moves by itself.

| Step | Title | Content | Filled | Other |
|---|---|---|---|---|
| 1 | Welcome to Vocalis | One sentence on what it does; "about two minutes" | Start | Skip set-up |
| 2 | It stays on this iPad | No account; nothing sent; no audio kept; other people's words are not kept, only a short summary | Continue | Back |
| 3 | Which language do you speak here? | English, Português (Brasil) as chips | Continue | Back |
| 4 | What should I show you? | Simple or Standard, each with a small picture; a switch "Read how the conversation is going", off until the user turns it on (`19` question 1) | Continue | Back |
| 5 | May I use the microphone? | When it is used; that the user tells people; iPadOS asks next | Allow microphone | Not now |
| 6 | Add the AI model? | Size, once, over Wi-Fi; what works without it | Add it | Later |

- Progress: six marks and the words "Step 4 of 6". Back is always top leading, "Skip set-up"
  top trailing. Skipping lands on Talk with everything off and nothing downloaded.
- Step 5 leads to the system alert. If refused, step 5 shows "You can turn it on later in iPad
  Settings" and Continue. It never asks twice.
- Step 6 starts the download and goes on at once; progress then shows on Talk (state
  `talk-model-downloading`). On an iPad that cannot run a model (tier D of `18`), step 6 is
  replaced by "What works on this iPad" with Continue. With Apple's system model (tier A, if
  CA0-2 names it), step 6 says "No download needed".
- Accessibility set-up from `06` section 3.1 step 6 is not a step: the app follows the iPad's
  own settings from the first frame. A line on step 1 says so.
- Each finished step is saved (`OnboardingStateStore`), so a relaunch resumes at the same step.
- Urgent is on screen from step 1. Seed phrases are installed before the first frame.
- States: `firstrun-step-1` to `-6`; `firstrun-mic-refused`; `firstrun-model-unsupported`;
  `firstrun-offline` (step 6 with no internet: "You can add it later in Settings", Continue).

### 6.2 Talk

Mockups: `talk-choose-landscape.html` (also `-dark`, `-contrast`), `talk-idle-landscape.html`,
`talk-setup-landscape.html`, `talk-speaking-landscape.html`, `talk-mode-panel.html`,
`talk-quick-landscape.html`, `talk-live-landscape.html`, `talk-chat-landscape.html`,
`talk-portrait.html`, `talk-compact.html`, `talk-large-text.html`, `talk-states.html`.

#### 6.2.1 Zones

Top to bottom. This is also the reading, focus and scan order.

| # | Zone | Layer | Content |
|---|---|---|---|
| 1 | Conversation bar | Control | What the app hears, in words another person can read; Pause; Quiet screen; mode; End |
| 2 | How it is going | On the atmosphere, no box | Up to four readings, each a shape and a word; "Why?"; Hide |
| 3 | What was said | Content | "What was asked", pinned; then the lines, newest last |
| 4 | Your reply | Content | "Different words" chips; up to three reply cards |
| 5 | Tip | Content, `accentSoft` | Nothing, or one tip with one action, "Why?" and "Not now" |
| 6 | Dock | Control | Ready phrases, Type, Talk, Stop |

In Wide, zones 3 and 4 are side by side. Everywhere else they stack in this order. The tip has
a reserved slot above the dock in Wide and Medium, so its coming and going moves nothing. In
`18` the tip was a side card and the edge row was separate; here they are the tip slot, the
conversation bar and the dock.

#### 6.2.2 Conversation bar

A glass capsule, 64 high, across the top of the content.

| State | Leading text | Controls |
|---|---|---|
| No conversation | "Not listening. The microphone is off." | Mode |
| Listening | A level mark, "Listening", and "No audio is kept. A short summary is saved." | Pause; Quiet screen; mode; End |
| Paused | "Paused. Nothing is being heard." | Resume; Quiet screen; mode; End |
| Live | "Live is on. I listen all the time and speak when you stop." | Pause; Quiet screen; mode; End |
| Chat | "Chat. The microphone is off. Nothing is sent anywhere." | Close chat |
| The app is speaking, any of the above | "Speaking" and the sentence on one line | **Stop**, solid red, in the place of Pause |

- The level mark is five bars. They move when someone is speaking and rest as five dots when it
  is quiet. This is the "Speaking now" item of `18`: sound level only, no model. Its VoiceOver
  value is "someone is speaking" or "quiet". Under Reduce Motion the bars do not move; the word
  changes instead.
- The notice text is the one a person across the table reads. Its final wording waits for the
  legal review (H11). It is never shortened to an icon; in Compact it is "Listening".
- Buttons in the bar are 56 high. Pause works for anyone who can reach the iPad.
- The mode button is hidden while only one mode exists in the build (question 9).
- While a conversation runs and the user is on another place, a small copy of the leading part
  ("Listening" and Pause) sits in that place's title row (`session-capsule`). Tapping its text
  returns to Talk.

#### 6.2.3 Conversation states

```text
none --start card--> setup --Start--> listening <--Pause/Resume--> paused
listening | paused --End--> ended --Open in History | Start another | leave Talk--> none
none --Open chat--> chat --Close chat--> none
```

| State | What the canvas shows | Filled |
|---|---|---|
| `talk-idle` | "Ready when you are"; two tiles, "Start a conversation" and "Help with a message"; up to six favourite phrases; the dock | Start a conversation |
| `talk-setup` | The first tile becomes the start card: who it is with (a free label), today's goal (five chips), "Tell them I am listening" (speaks the notice at Start), one line on when the microphone is on | Start |
| `talk-listening` | All six zones. Before anything is said, zone 3 shows "I am listening. What people say will appear here." | Talk, when no reply is waiting |
| `talk-paused` | Zones stay, dimmed to 60%; a card in zone 3: Resume, "Clear what I heard", End | None (Resume is a plain button; nothing happens by accident) |
| `talk-ended` | A card: "Conversation ended", the summary marked "it may be wrong", "Other people's words were deleted", "Open in History", "Start another" | None |
| `talk-chat` | Section 6.2.10 | Copy on the suggested reply |

- Start asks for the microphone if it was never asked (state `talk-permission-ask`).
- Leaving Vocalis, locking the iPad or a call pauses listening at once and shows `talk-paused`
  on return. It never resumes by itself.
- Leaving Talk for another place does not pause. The bar's copy stays visible (6.2.2).
- "Clear what I heard" empties zone 3 and the readings, and keeps the conversation open.
- End with nothing said saves nothing and returns to `talk-idle`.

#### 6.2.4 How it is going

Mockup: `reading-states.html`. Drawn straight on the atmosphere: no card, no border. This is
the owner's main item, so it is the first thing under the bar and the largest words on screen
after the sentences.

| Reading | States | Shown when |
|---|---|---|
| Tone | Positive, Negative, Neutral, Mixed, Unclear | Standard level, and the user turned readings on |
| Style | Formal, Casual, Playful, Unclear | As Tone |
| Sound | Steady, Louder, Faster, Overlapping, Unclear | Only if CA4-1 passes; else absent |
| Waiting | "A question is open"; "Waiting for you" (only if CA0-4 passes); nothing | Simple and Standard |

- Each reading is a rounded plate of 52 with its shape, a small label above ("Tone") and the
  word in `reading`. "probably" follows the word when confidence is medium. Low confidence is
  "Unclear", which has its own shape and is not an error.
- The words and the vocabulary are those of `18` section 5.2. "Calm", "Raised" and "Lively" of
  `19` are not used: the sound channel reports only what is audible (`18` section 7.4).
- A reading changes only at a turn boundary, holds at least 8 seconds, and cross-fades (M23).
- Tapping a reading, or "Why?", opens the Why panel under the band: the line that led to the
  reading, in the other person's words, and "This is my reading of the words. It can be wrong."
  "Not helpful" there lowers that reading's use for tips.
- "Hide" folds the band into one line of shapes and words. It stays folded until "Show".
- In Compact, and whenever the band is folded, it is one strip: shape, word, shape, word, and a
  chevron that unfolds it in place.
- VoiceOver: the band is one element, "How it is going: tone probably negative, style formal,
  sound louder, a question is open", with the actions Why and Hide. Changes are not announced
  unless the user turned that on.

#### 6.2.5 What was said, and what was asked

- **What was asked** is a card pinned at the top of the zone: the last question or request, in
  the other person's own words, in `communication`. When several are open they are numbered.
- **The lines** flow below it, newest last, straight on the canvas with no boxes: a small label
  ("They", or the label the user gave) and the sentence in `caption`. The user's own lines are
  on the trailing side in an `accentSoft` bubble labelled "You, spoken by Vocalis", "You, typed"
  or "You". Position and label carry who spoke; colour only repeats it.
- Older lines fade out at the top edge of the zone and can be scrolled back. New lines do not
  scroll the zone while the user is reading higher up; a "Newest" button appears instead.
- Tapping a line opens its actions under it: "What might they mean?" (if its gate passed),
  "That was me", "That was them", Copy.
- Empty: "I am listening. What people say will appear here." With captions unavailable (no
  recognizer): "I cannot show what people say on this iPad. Tips and phrases still work."
- Nothing in this zone is saved (`18` section 7.3). A line under the zone title says "Not kept".

#### 6.2.6 Tip

- One at a time, in its slot above the dock: a lightbulb, a title, one sentence, one action
  (for example "Ask for a pause"), "Why?" and "Not now".
- It appears and leaves only at a turn boundary, and never while the user talks, types, edits or
  a countdown runs. The slot is empty then.
- The action puts a ready sentence into zone 4 as a card marked "Suggestion". It is never spoken
  without a tap.
- "Why?" grows a panel upward: what the tip reacted to, and "Not helpful", which lowers that
  kind of tip.
- No sound, no badge, no red. VoiceOver reads it in order; it is not announced.
- In Compact the tip is the second line of the strip: the title and a chevron that opens it in
  place.
- Simple level and Quiet screen: no tip, no slot.

#### 6.2.7 Your reply, the dock and Stop

**Reply cards.** Up to three, the user's own words always first and always the same size as the
others.

- A card: a tag ("Your words", "Suggested", "Softer", "Firmer", "Shorter", "Clearer", "Edited by
  you", "Suggestion"); the "how this may land" note beside the tag in plain words ("clear and
  calm", "may sound sharp"); the sentence in `communication`; Speak; Copy; More.
- In Wide and Medium the buttons are beside the sentence; in Compact and large text they are
  below it, Speak full width.
- Only the suggested card has a filled Speak and a 2.5 pt `primary` outline. With no suggestion,
  nothing is filled and the user's own words are still first.
- Speak is enabled the moment the card exists, before any note arrives (`18` section 7.2).
- Copy puts the exact text on the pasteboard, on this iPad only (`UIPasteboard.OptionsKey
  .localOnly` **[V]**). The icon becomes a check mark and the label "Copied" for as long as the
  card stays; VoiceOver hears "Copied". It never speaks and never sends.
- More is a system menu: Edit, Save as phrase, Show large, Share…. Edit turns the card itself
  into a text field with Save and Cancel; the tag becomes "Edited by you".
- "Different words" is a row of four chips beside the zone title: Softer, Firmer, Shorter,
  Clearer. A chip replaces the third card with that version. The user's own words stay first.

**The dock.** A glass capsule centred at the bottom, 88 high, buttons 72 high, in this fixed
order:

| Button | Does | Notes |
|---|---|---|
| Ready phrases | Opens the Ready phrases panel | Section 6.2.11 |
| Type | The button widens into a text field (M8), with "Suggest" and "Speak as typed" | "Speak as typed" is offered whenever there is text, with or without a model (fixes T4 of `19`) |
| Talk | Starts and ends the user's own turn. Tap to start, tap to end; or hold, by the user's setting | Filled when it is the next thing to do. Its name is "Talk", "Talk again", or "I am listening to you. Tap when done" |
| Stop | Stops the app's voice at once | Always there. Plain and dimmed when nothing is speaking; solid red while the app speaks |

- The dock never moves, in any state, and nothing covers it.
- In Compact: Type as an icon button of 60, Talk, Stop; Ready phrases is the first item under
  Type's field. In large text: Talk and Stop only, each as high as its text needs, and "More"
  for Type and Ready phrases.
- With the keyboard open the dock is the field, directly above the keyboard.

**Stop is in two places while the app speaks**: in the dock, and in the conversation bar in the
place of Pause. A window on iPadOS 26 can be dragged so that its bottom edge is off screen
(section 1, fact 3). The two are the same control with one identifier each (`output-stop`,
`talk-bar-stop`). Outside Talk, the speaking capsule of section 6.8 carries Stop.

#### 6.2.8 One turn

```text
idle --Talk--> capturing --Talk again or silence--> transcribing --> composing --> choosing
idle --Type--> typing --Suggest--> composing        typing --Speak as typed--> speaking
choosing --Speak--> speaking --end or Stop--> idle  (Quick: choosing --> countdown --> speaking)
```

| State | Zone 4 | Dock | Filled |
|---|---|---|---|
| `talk-turn-idle`, replies waiting | The cards | "Talk again" | Speak on the suggested card |
| `talk-turn-idle`, nothing waiting | "Tap Talk, or type" and the favourite phrases | "Talk" | Talk |
| `talk-capturing` | The words appear in the "Your words" card as they are recognised, if the recognizer streams | "I am listening to you. Tap when done", filled, with the level mark | Talk |
| `talk-transcribing` | "Your words" card with a progress line | Talk disabled; Cancel in the card | None |
| `talk-composing` | "Your words" is complete and speakable now; two placeholder cards and "Finding other ways to say it…"; Cancel | "Talk again" | None |
| `talk-choosing` | The cards | "Talk again" | Speak on the suggested card |
| `talk-typing` | Unchanged | The field, "Suggest", "Speak as typed" | Speak as typed |
| `talk-speaking` | The spoken card shows "Speaking" with the level mark in place of Speak | Stop solid | Stop |
| `talk-low-confidence` | "I am not sure I heard that right", the heard text, Try again, Change, Speak it | "Talk again" | None |
| `talk-not-sure` (Quick, Live) | "I did not speak. I may have added something", then the cards, own words first | "Talk again" | None |
| `talk-speech-failed` | "I could not speak that"; the words stay; Again, Show large, Copy | Stop plain | None |

Feedback timing follows `06` section 5: a pressed state at once; a progress line after 300 ms;
Cancel and words of status after 2 s.

#### 6.2.9 Modes

The mode button names the mode. It opens the Mode chooser, a panel that grows from the button
(M2). A panel, not a switch, so nobody turns on automatic speech with a stray tap.

| Row | One sentence | Second line |
|---|---|---|
| Choose | "I show replies. You pick one." | "I never speak without a tap." |
| Quick | "I speak the suggested reply after you talk." | The user's delay and "not sure" choice, in words |
| Live | "I listen all the time and speak when you stop." | "Needs a short set-up so I can tell your voice.", until that is done |

- A row is a radio row of at least 88. The first time Quick or Live is picked, the row opens in
  place to a plain explanation and "Turn on"; nothing changes until that tap (`17` 7.2, check 1).
- "Open Settings" at the bottom goes to Settings, Conversation.
- Quick and Live appear only in builds where their gates passed (`17` section 7.5).

**Quick** (`talk-countdown`). After the user's turn the suggested reply is shown larger, at the
top of zone 4, with a ring and a number counting down, "Speaking in 1 second", a badge "Says
what you said" once both checks passed, and Cancel, which is the filled button. The other cards
stay below. Any touch, key or switch press stops the countdown. While VoiceOver, Switch Control
or AssistiveTouch is running the countdown does not start: the card shows Speak, filled, and
"I am waiting for you" (`19` question 6). The tip slot is empty during a countdown.

**Live** (`talk-live`). The bar says "Live is on". Zone 4 is titled "Your voice" and shows one
card: "I heard you say" with the recognised words, then "Saying now" with the sentence large.
Under it, "Said before": the last sentences spoken without a tap, each with "That was wrong".
The dock's Talk is replaced by "Stop Live". Three "That was wrong" marks switch to Choose and
say so in a status banner (`17` section 7.4).

#### 6.2.10 Chat

Mockup: `talk-chat-landscape.html`. Opened from "Help with a message". No microphone.

- Zone 3 becomes "Message you received": the pasted text, and "Paste another". Before anything
  is pasted it is one card: "Copy a message in your chat app, then tap Paste", with the system
  Paste button.
- "What was asked" lists the questions in the message, numbered, in its own words.
- The band reads the message: Tone, Style, Waiting.
- Zone 4 is the same reply cards, with **Copy** first and filled on the suggested card, Speak
  second. The dock is the text field.
- A line above the dock: "Copied stays on this iPad. Open your chat app and paste. Nothing is
  sent by Vocalis."
- "Close chat" clears the message from memory. Only the user's reply is saved.
- States: `talk-chat-empty`, `talk-chat-message`, `talk-chat-composing`, `talk-chat-copied`.

#### 6.2.11 Ready phrases

A panel that grows upward from its dock button. Sentences that need no model: Slow down, Say it
another way, I need a moment, A boundary, I am leaving, That came out wrong, I need help (the
sets of `18` section 5.3). Each group is a row of tiles; a tile speaks at one tap, like a
phrase. More on a tile: Copy, Show large. The panel closes after speaking. It works in every
state, including no model.

#### 6.2.12 How much is shown

| Level | Shows | Set in |
|---|---|---|
| Simple | Bar, what was asked, what was said, Waiting, your reply, dock | First run; Settings, What I show you |
| Standard | Adds the readings and the tip | The same |
| Quiet screen | Bar reduced to the level mark and Pause; what was said; your reply; dock | The Quiet screen button in the bar; one tap on, one tap off |

Each reading and each kind of tip can also be turned off alone in Settings.

#### 6.2.13 States that are not the happy path

Mockup: `talk-states.html`. Each replaces only the zone it concerns. Typing, phrases, Ready
phrases, Urgent and Stop stay available in all of them. Each offers a next action (`06`
section 8).

| Identifier | When | Where | Says | Actions |
|---|---|---|---|---|
| `talk-permission-ask` | Start, and the microphone was never asked | Zone 3 | "To follow a conversation, I need the microphone." Sound stays here and is not kept; iPadOS asks next | Allow microphone (filled); Not now |
| `talk-permission-denied` | The microphone was refused or is restricted | Zone 3 | "The microphone is off for Vocalis." | Open iPad Settings; Type instead |
| `talk-no-model` | No model installed | Zone 4, under "Your words" | "Suggestions are not set up yet." What still works; size of the download | Add the AI model; Later |
| `talk-model-downloading` | Download running | Zone 4 | Percent, size, time left; "This is the only time it uses the internet" | Pause; Cancel |
| `talk-model-failed` | Download or check failed | Zone 4 | "The AI model did not arrive whole." | Try again; Later |
| `talk-offline-no-model` | No internet and no model | Zone 4 | "No internet right now." Everything else works offline | Try again |
| `talk-tier-d` | The iPad cannot run a model | Zone 4, once; then a line in Settings | "Suggestions do not run on this iPad." | What works here |
| `talk-model-loading` | Model warming up | Zone 4, as `talk-composing` | "Getting ready…" | Cancel |
| `talk-recognizer-missing` | No speech recognition for the language | Zone 3 and the Talk button's note | "I cannot hear words in this language on this iPad." | Type instead; Open Settings |
| `talk-voice-missing` | No voice for the language | Status banner | "Using another voice for now." | Voice settings |
| `talk-history-off` | History is off | A line under zone 4, once per conversation | "History is off. Nothing you say is kept." | Settings |
| `talk-thermal` | The iPad is hot | Status banner | "The iPad is warm. Suggestions may be slower." | - |
| `talk-storage-full` | A download cannot fit | In place of `talk-model-downloading` | What is needed and what is free | Open iPad Settings |

Offline with the model installed is not a state: nothing is shown, because nothing is wrong.

### 6.3 Urgent

Mockup: `urgent.html`. A stage that grows from the Urgent button (M12), over any place.

- A glass panel with a 2.5 pt red outline, the word "Urgent", one line ("One tap speaks it at
  once. These work with no AI model and no internet."), and Close.
- Up to six tiles, three by two in Wide and Medium, two by three in Compact, one column in
  large text. A tile is at least 138 high with the sentence in bold 27 and a speaker mark. One
  tap speaks, at the user's voice setting, interrupting anything the app was saying.
- While a tile speaks, it shows the level mark and the board shows Stop where Close was; Close
  moves beside it.
- "Change these phrases" goes to Phrases, group Urgent. The tiles come from
  `UrgentPhraseProvider`, so the board needs no model.
- Two taps from anywhere: Urgent, then a tile. Keyboard: Command-U, then 1 to 6.
- The board stays open after speaking, because a second sentence often follows.
- Empty (the user deleted all six): "No urgent phrases" and "Add urgent phrases".

### 6.4 Show large

Mockup: `show-large.html`. A stage. One sentence fills the canvas in `display`, on the flat
background, for the other person to read or for the user to read and say aloud (the "I will say
it" option of `18`).

- Opens from More on any sentence, and from the speaking capsule. The sentence grows from its
  card (M13).
- A dock with Copy, Speak (filled) and Stop. Close is top trailing.
- Text shrinks to fit only as far as `largeTitle`; longer text scrolls.
- The screen does not dim or lock while it is open.
- VoiceOver reads the sentence first. Zoom gesture not needed: this is the large view.

### 6.5 Phrases

Mockups: `phrases.html`, `phrases-edit.html`.

- **Title row:** "Phrases" in `largeTitle` on the canvas; then, in glass, the session capsule
  if a conversation runs, the search field, Add, Edit.
- **Groups:** chips that wrap onto more lines: Favourites, then the user's tags, then All. One
  is selected. No sideways scrolling.
- **Tiles:** the sentence in `communication` and a speaker mark. The whole tile is the button.
  At least 92 high. One tap speaks. The tile being spoken has the `primary` outline and the
  level mark. Columns as in section 5.
- **Speaking:** the speaking capsule appears at the bottom (section 6.8) with the sentence,
  "Show large" and Stop. No sheet opens. This replaces `PhraseSpeakCardView`.
- **Edit** is a visible mode. The Edit button becomes "Done" with a `primary` outline. Tiles
  stop speaking, and each shows Favourite, Change and Delete. A line at the bottom says so.
- **Add and Change** open the phrase editor as a panel beside the tiles (the grid goes from
  three columns to two; M15): Words, Group, Favourite, Language, "Hear it", Save (filled).
- **Delete** removes the tile at once and shows Undo (section 6.8). No dialog.
- More on a tile outside Edit (long press, or the tile's accessibility actions): Copy, Show
  large, Change.

| State | Shows |
|---|---|
| `phrases-loading` | Placeholder tiles after 300 ms |
| `phrases-empty` | "No phrases yet. Add a sentence you say often." Add (filled) |
| `phrases-no-results` | "No phrase matches ‘…’." Clear search; "Add ‘…’ as a phrase" |
| `phrases-error` | "I could not open your phrases." Try again |
| `phrases-form-error` | The reason under the field ("Write the words first") |
| `phrases-speak-fallback` | Speech failed: the capsule shows the text, Try again, Show large |
| `phrases-speak-voice-notice` | In the capsule: "Using another voice for now." |

### 6.6 History, a conversation, export

Mockups: `history.html`, `history-export.html`.

**The list.** Conversations under Today, Yesterday and dates. A row: an icon (conversation,
chat, or tiles for single phrases), the title, and "14:10 · 12 min · you said 6 things". Search
in the title row. "Select" turns rows into check rows with Delete; nothing else.

- Phrases spoken outside a conversation, and everything saved before conversations existed, are
  one row per day, "Single phrases" (`19` section 5). They are never guessed into conversations.
- Rows are at least 76 high. The selected row has the lens.

**A conversation.** In Wide and wide Medium it is beside the list. Elsewhere the row grows into
it (M16) and Back returns.

- Header: the title (editable through More), the time, who it was with, the mode. Export. More:
  Rename, Delete conversation.
- Summary, on `accentSoft`: "Summary · made by Vocalis on this iPad. It may be wrong." and
  "Change", which makes the text editable in place.
- "What you said · other people's words are not kept", then each sentence: the time, what was
  spoken in `caption`, "My words: …" under it when they differ, a badge "Spoken without a tap"
  for Quick and Live, and Speak again, Copy, More (Save as phrase, Show large, Delete).
- Delete a sentence or a conversation: it leaves at once, with Undo.
- Speaking uses the speaking capsule. Leaving the place does not stop it; Stop stays on screen.

**Export.** One tap on Export. The list column becomes the options and the conversation becomes
a preview of the file (M17). No sheet until the user shares.

| Option | Default |
|---|---|
| File type: PDF or Markdown | PDF |
| What was spoken | Always in; shown locked |
| My own words | On |
| Times | On |
| Summary | **Off each time**: it is about other people too |

- The preview is the real file: the PDF page as it will print, or the Markdown as text.
- File name: "Vocalis conversation 2026-12-23", without the title.
- "Share or save…" is the filled button. It opens the iPad share sheet. A line under it says
  nothing leaves until the user chooses.
- PDF: text drawn with `UIGraphicsPDFRenderer` **[V]** so it can be selected and searched; one
  heading per conversation. Whether that route can write accessibility tags is **[U]**
  (`CGPDFContextBeginTag` **[V]** exists; not tried). Markdown escapes the user's text.
- The temporary file is deleted when the share sheet closes, and leftovers at launch.
- Mood readings are not in the file: they are not kept.

| State | Shows |
|---|---|
| `history-loading` | Placeholder rows after 300 ms |
| `history-empty` | "Nothing here yet. What you say with Vocalis will appear here." |
| `history-disabled` | "History is off. Nothing you say is kept." "Turn on in Settings" goes to that switch |
| `history-no-results` | "Nothing matches ‘…’." Clear search |
| `history-error` | "I could not open your history." Try again |
| `history-detail-empty` | Wide, nothing selected: "Choose a conversation." |
| `history-summary-missing` | "No summary. The AI model was not available." |
| `history-speak-error` | In the capsule, as in Phrases |
| `export-building` | A progress line in the preview, after 300 ms |
| `export-failed` | "I could not make the file." Try again |

### 6.7 Settings, with Words and style

Mockup: `settings.html`. The same two columns as History: sections, then the open section.
Elsewhere, the list, then the section. Each row of the list shows the current values in a few
words, so most questions are answered without opening it.

| Section | Holds | States |
|---|---|---|
| Conversation | Mode; wait after talking (Quick, Standard, Patient, By hand); when I am not sure (three choices, per mode); delay before speaking; "Tell them I am listening" at Start | - |
| What I show you | Simple or Standard; a switch each for Tone, Style, Sound, Waiting, tips, "how it may land", background follows the tone; which kinds of tip | Sound absent until its gate passes |
| Words and style | Below | - |
| Voice | Voice, speed, pitch, "Hear it" (the existing `TTSSettingsSection`) | `settings-tts-loading`, `settings-tts-no-voice`, the Portuguese notice, preview error |
| History and privacy | Keep history (the existing `HistorySettingsSection`); how long summaries are kept; what is kept, in words; Clear all history; app lock; Delete all my data | The two bulk deletes use the system confirmation |
| AI on this iPad | Model name, size, "Ready, works offline"; Add, Pause, Remove; licences | Not installed; downloading; ready; failed; not supported on this iPad; "No download needed" |
| Accessibility | Tap or hold to talk; sounds; announce reading changes (off, at most every 30 s, every 60 s); a link to iPad Settings; "Run set-up again" | - |

**Words and style** (this was Personalize):

- **How I should sound:** chips for Casual, Formal, Warm, Short, Playful. "Your own words are
  never changed."
- **My words and names:** chips, each with a remove mark; "Add a word" opens a field in the
  card. Names here are spelled the user's way and are never added to a sentence.
- **My instructions:** a text area with a counter (500) and Reset. "They shape wording only.
  They never add facts." (`17` decision 20.)
- **Tips about my wording**, and **Learn from what I pick**, each a switch with one sentence.
  When learning is on, "What I learned" lists each item with a remove mark and "Forget all".

Rules for every section: at most seven rows; a switch has its name, one sentence and the words
On or Off beside it under Differentiate Without Colour; a change applies at once and can be
undone by the same control; nothing is behind a Save button. Search in the title row filters
rows across sections.

### 6.8 Shared pieces

| Piece | Behaviour |
|---|---|
| **Speaking capsule** (`output-card`) | Outside Talk, whenever the app speaks: a glass capsule at the bottom with the level mark, "Speaking", the sentence on one line, "Show large" and Stop (solid red). When the speech ends, Stop becomes "Again" and the capsule stays until the next action in that place; it does not leave on a timer. In Talk the dock and bar play this part. It is driven by the existing `OutputCardViewModel` |
| **Session capsule** (`session-capsule`) | Section 6.2.2 |
| **Status banner** | Unchanged: `StatusBannerHost` at the top, icon and words, Dismiss and Retry |
| **Undo** (`undo-bar`) | After a delete: a glass capsule above the dock, "Deleted. Undo". It stays until the next action in that place or until the user leaves the place. No timer |
| **Empty state** | An icon, a title, one sentence, at most one button. `ContentUnavailableView` **[V, iOS 17]** is not used, so that type and targets follow our tokens |
| **Loading** | Nothing for 300 ms; then placeholders in the shape of the content; after 2 s, words and Cancel |
| **Errors** | In the zone they concern, in words, with one next action. Never a dialog. Never only red |

Menus in the app, all system `Menu`s: More on a reply (Edit, Save as phrase, Show large,
Share…); More on a history sentence (Save as phrase, Show large, Delete); More on a
conversation (Rename, Delete conversation); language in the phrase editor; voice in Settings;
"More" in the dock at large text (Type, Ready phrases). Every menu item is also a VoiceOver
action on its row.

Sheets and dialogs that exist today and go away: `CandidateEditorSheet` (now in the card);
`PhraseFormView` as two sheets (now a panel); `PhraseSpeakCardView` as a sheet (now the
capsule); the delete dialogs in Phrases and History (now Undo); "Clear history" in the History
toolbar (now in Settings, with the system confirmation).

## 7. Motion

Mockup: `motion.html`. Motion says where something came from and where it went. It is never the
only sign of a change, and all of it can be turned off.

### 7.1 Tokens

`VocalisMotion`, in the design system. Feature code never writes a duration or a curve.

| Token | Animation | Used for |
|---|---|---|
| `quick` | `.easeOut(duration: 0.15)` | Press, selection tint, the copy check mark, focus ring |
| `standard` | `.smooth(duration: 0.30)` **[V]**, a spring with no bounce | Content appearing, a panel's content, a list changing |
| `morph` | `.spring(duration: 0.45, bounce: 0.12)` **[V]** | A control becoming a panel; the lens; a row becoming a detail |
| `stage` | `.spring(duration: 0.50, bounce: 0.10)` | A stage opening or closing |
| `calm` | `.easeInOut(duration: 0.6)` | A reading changing |
| `ambient` | `.easeInOut(duration: 2.0)` | The atmosphere changing tint |
| `reduced` | `.easeInOut(duration: 0.2)`, opacity only | What every token becomes under Reduce Motion |

Rules:

- Every animated change goes through `vocalisAnimation(_:value:)` or
  `withVocalisAnimation(_:_:)`, which read `accessibilityReduceMotion` **[V]** and
  `UIAccessibility.prefersCrossFadeTransitions` **[V]** and substitute `reduced`.
- Springs, so a second tap during an animation retargets it. Nothing must finish before the
  next tap is accepted. No user-started animation is longer than 0.5 s.
- No bounce above 0.12. No scale above 1.0. No rotation. No parallax.
- Only three things move without a tap: the level mark (driven by sound, at most 10 changes a
  second), the countdown ring, and the atmosphere. Nothing loops for attention.
- Text that the user may be reading (a reply, a line, a summary) is never animated while it is
  on screen. New text fades in; it does not slide under the eye.
- Matched pairs use `matchedGeometryEffect(id:in:properties:anchor:isSource:)` **[V, iOS 14]**
  on both systems. On iPadOS 26 glass shapes also carry `glassEffectID(_:in:)` **[V]** inside
  the same `GlassEffectContainer`, so the glass itself flows from one shape to the other;
  `GlassEffectTransition.matchedGeometry` and `.materialize` **[V]** are the two transitions used.
- The zoom navigation transition (`navigationTransition(.zoom(sourceID:in:))` **[V, iOS 18]**)
  is **not** used: it needs a `NavigationStack` or a sheet, and developers report the source
  view disappearing after an interrupted transition on iPadOS 26 **[R, Apple developer forums]**.

### 7.2 Every transition

"RM" is Reduce Motion. "RT" is Reduce Transparency. Where RT is not mentioned, the only change
is that glass is solid.

| ID | Change | What moves | Token | Under RM |
|---|---|---|---|---|
| M1 | Place to place | The lens slides to the new item (`place-lens`). Old content fades out in 0.12 s; new content fades in and rises 8 pt | `morph` for the lens, `standard` for content | Lens jumps; content cross-fades |
| M2 | Mode button to Mode chooser | The button's shape grows into the panel (`mode`); rows fade in after 0.1 s; canvas dims 10% | `morph` | Panel fades in at full size |
| M3 | A reading to its Why panel | The panel's height grows under the band and pushes zones 3 to 5 down, as one group (`geometryGroup()` **[V]**) | `standard` | Appears; content below jumps once |
| M4 | Tip in, tip out | Inside its reserved slot: fade, and 12 pt up on the way in | `standard` | Fade |
| M5 | Replies arrive | "Your words" is already there. Each other card replaces its placeholder with a fade, 40 ms apart | `standard` | All fade together |
| M6 | A reply into its editor | The card grows to fit the field; buttons become Save and Cancel | `standard` | Cross-fade |
| M7 | Copy | The copy symbol becomes a check mark (`contentTransition(.symbolEffect(.replace))` **[V, iOS 17]**); the label becomes "Copied" | `quick` | Swap, no effect |
| M8 | Type to the text field | The Type button widens into the field (`dock-type`); Ready phrases shrinks to its icon; Talk and Stop give way to Suggest and Speak as typed. The keyboard uses the system's own curve | `morph` | Cross-fade |
| M9 | Talk, capturing | Talk fills with `primary`; the level mark follows the sound | `quick` | Fill only; the mark is still |
| M10 | Speaking starts and ends | Stop becomes solid; the card's Speak becomes "Speaking" with the mark; outside Talk the capsule rises 16 pt and fades in | `quick`, `standard` | Fades |
| M11 | Quick countdown | The ring empties in real time; the number changes with `contentTransition(.numericText(countsDown:))` **[V, iOS 16]** | Linear, real time | The ring is replaced by a bar that steps twice a second; the number swaps |
| M12 | Urgent button to the board | The circle grows into the board (`urgent`); tiles fade in; canvas dims 22% | `stage` | Board fades in over 0.15 s |
| M13 | A sentence to Show large | The sentence scales and moves to the centre (`large-<id>`); everything else fades | `stage` | Cross-fade |
| M14 | A phrase tile speaks | Outline and level mark appear on the tile; M10 for the capsule | `quick` | The same, no fade |
| M15 | Phrase editor opens | The editor comes in from the trailing side while the grid reflows from three columns to two; in one column it opens below the tile | `standard` | Fade; the grid jumps |
| M16 | Conversation row to conversation | Side by side: the lens moves and the detail cross-fades. One column: the row grows into the conversation (`conversation-<id>`) and the list fades | `standard`; `morph` | Cross-fade |
| M17 | Export | The list slides out to the leading side as the options slide in; the conversation scales to the page preview | `standard` | Cross-fade |
| M18 | Delete with Undo | The item fades and the gap closes; the Undo capsule rises | `standard` | Fade; the gap closes at once |
| M19 | Status banner | As today: fade and move from the top, 0.2 s | existing | Appears |
| M20 | First-run step | Old step fades and moves 24 pt to the leading side; new one comes from the trailing side. Back is the reverse | `standard` | Cross-fade |
| M21 | Conversation starts, pauses, ends | The bar's words change with `Transition.blurReplace` **[V, iOS 17]**; zones fade in; on pause they dim to 60% | `standard` | Words swap |
| M22 | A reading changes | The word cross-fades; the shape is replaced | `calm` | Swap at the turn boundary |
| M23 | The atmosphere changes tint | The gradient's colours move | `ambient` | Changes at once, at the turn boundary. With RT it still shows; with Increase Contrast there is none |
| M24 | Band folds and unfolds; keyboard opens | The band's height changes to the strip | `standard` | Jump |
| M25 | Live is on | The level mark; nothing else. No pulsing dot | - | The mark is still |
| M26 | Window resize, rotation, text size | No animation of ours. Parts keep their identity, so nothing reloads | - | - |
| M27 | Focus ring | Appears on the focused control | `quick` | Appears |

Hover on a pointer: `hoverEffect(.highlight)` **[V]** on every button and tile. No custom
pointer shapes.

## 8. Gestures, and the visible way to do the same

No action needs a swipe, a long press, a drag or two fingers (`19` section 8). Gestures are
shortcuts only.

| Gesture | Where | Does | The visible way |
|---|---|---|---|
| Tap | Everything | - | - |
| Hold | Talk, only if the user chose "Hold to talk" | Captures while held | Default is tap to start, tap to end |
| Long press | A reply, a history sentence, a phrase tile | Opens the same menu as More | The More button; in Phrases, Edit |
| Swipe down | A floating panel, the Urgent board, Show large | Closes | Close; Escape |
| Swipe from the leading edge | A conversation or a Settings section in one column | Back | The Back button |
| Drag a sentence out | A reply card, a history sentence (after the core) | Drops the text in another app | Copy; Share… |
| Drag in | Chat (after the core) | Drops a message in | The Paste button |
| Two-finger double tap with VoiceOver (magic tap) | Anywhere | Stops the voice if it is speaking; otherwise starts or ends Talk | Stop; Talk |
| Two-finger scrub with VoiceOver | A panel or a stage | Closes it | Close |
| Scroll | Lists, the lines, long text | - | VoiceOver and Switch Control scroll actions; Page Up and Page Down |
| Pinch | Nowhere | - | - |
| Shake | Nowhere. Shake to undo is not used; Undo is a button | - | - |

Swipe actions on rows are not used. They hide Delete behind a gesture and need a precise drag.

## 9. Accessibility

Targets, contrast and type are in section 3. Order is in section 6.2.1. This section is what
each assistive technology gets.

### 9.1 VoiceOver

- **Headings** on every zone and card title (`accessibilityAddTraits(.isHeader)`), so the rotor
  moves by zone: Conversation, How it is going, What was asked, What was said, Your reply, Tip,
  Talk controls, Places. Today there are none (A1 of `19`).
- **One element per thing.** A reply card is one element: "Suggested, clear and calm. Friday
  does not work for me. I did say that before." Double tap speaks it. Its actions (Copy, Edit,
  Save as phrase, Show large, Share) are `accessibilityAction(named:_:)` **[V]**. The buttons
  inside stay reachable by touch exploration. The same pattern for a phrase tile, a history
  sentence and a conversation row.
- **The band** is one element (section 6.2.4). **The level mark** is part of the bar's label.
- **Announcements** (`AccessibilityNotification.Announcement` **[V, iOS 17]**), each once: "3
  replies ready"; "Copied"; "Saved"; "Deleted. Undo available"; "Paused"; "Listening"; and
  "Speaking in 1 second" replaced by "I am waiting for you" (section 6.2.9). Never: a reading
  changing, a tip arriving, a new line, unless the user turned that on, and then no more often
  than the limit they chose.
- **Focus.** Stays where it is when replies, tips or lines arrive. Moves to a panel's or
  stage's title when it opens, and back to the opener when it closes
  (`AccessibilityFocusState` **[V, iOS 15]**; `accessibilityDefaultFocus(_:_:)` **[V]** is iOS
  26 only and is used behind the availability check). A stage is modal; a panel is not.
- **Magic tap and escape** as in section 8.
- **Custom rotor** "Questions" over the open questions in what was said
  (`accessibilityRotor(_:entries:)` **[V]**), after the core.
- **Hints** say what happens, not how: "Speaks this sentence."
- **Risk, to test first on a device (UI7-1):** VoiceOver's own voice comes out of the speaker
  and into the microphone. It may be captioned as a person or read as "Louder". If so, capture
  is paused while VoiceOver speaks, or VoiceOver users are advised to use headphones.

### 9.2 Switch Control, AssistiveTouch and Dwell

- **Groups**, so a scan enters a zone in one step: the dock, each reply card, the tip, the band,
  what was asked, the bar, the place switcher. Built with
  `accessibilityElement(children: .contain)` **[V]**.
- **Order**: while the app speaks, Stop is first (`accessibilitySortPriority(_:)` **[V]**).
  Otherwise: the filled button's group first, then visual order. To confirm on a device, since
  the scan order cannot be seen from code (UI7-2).
- **No timed choice.** The Quick countdown does not start while
  `accessibilitySwitchControlEnabled` **[V]**, `accessibilityVoiceOverEnabled` **[V]** or
  `UIAccessibility.isAssistiveTouchRunning` **[V]** is true. Undo does not expire.
- **Hold** is never required. "Hold to talk" is off by default.
- **Menus** are scannable system menus; every menu item is also on the row as an action.

### 9.3 Keyboard

Full Keyboard Access reaches every control in reading order. The focus ring is 3 pt in
`focusRing`, 2 pt outside the control, on every focusable view (today only the token gallery
draws it: A3 of `19`). Shortcuts use `keyboardShortcut(_:modifiers:)` **[V]**, so they appear
when Command is held. The set is a proposal; conflicts with iPadOS 26 window shortcuts are **[U]**
(UI1-6).

| Keys | Does |
|---|---|
| Command-1 to Command-4 | Talk, Phrases, History, Settings |
| Command-U | Urgent. Then 1 to 6 speaks a tile |
| Command-L | Talk: start, and end, my turn |
| Command-Period | Stop the voice. Also cancels a countdown |
| Command-Return | Speak the suggested reply; in the text field, Speak as typed |
| Control-1 to Control-3 | Speak reply 1, 2 or 3 |
| Shift-Command-C | Copy the suggested reply |
| Command-K | Type: focus the text field |
| Command-P | Pause or resume listening |
| Command-F | Search, in Phrases, History and Settings |
| Escape | Section 4.6, event 10 |
| Return in the text field | Suggest. A setting makes it "Speak as typed" |

Any key stops a countdown. Arrow keys move inside a group (reply cards, tiles, chips).

### 9.4 Large text

- Every size up to the largest accessibility size is supported and tested in both orientations
  (today only portrait: A4 of `19`).
- At accessibility sizes: one column; the Grid switcher; buttons stack, each as wide as the
  card; the dock is Talk and Stop; the band is one reading at a time with a chevron for the
  rest; the bar is its words and Pause (`talk-large-text.html`).
- Rows of buttons use `ViewThatFits` **[V]** to go from a row to a column, never to shrink or
  cut text. Icons and plates scale with `@ScaledMetric` **[V]**.
- No name is ever cut, abbreviated or replaced by an icon because of size.
- Show large is the app's own largest view, for any sentence, at any text size.

### 9.5 Low vision, colour and motion settings

| Setting | The app |
|---|---|
| Increase Contrast (`colorSchemeContrast` **[V]**) | The IC values of every token; 2 pt outlines on every surface and button; no atmosphere; no shadows |
| Reduce Transparency (`accessibilityReduceTransparency` **[V]**) | Glass becomes `surface` with an outline; the dim behind a stage goes from 22% to 40%, since there is no blur to separate it |
| Differentiate Without Colour (`accessibilityDifferentiateWithoutColor` **[V]**) | Already met: every state has a word and a shape. Switches also show On or Off in words |
| Button Shapes (`accessibilityShowButtonShapes` **[V]**) | The three kinds of plain text button ("Hide", "Not now", "Later") get an outline |
| Bold Text | Section 3.3 |
| Reduce Motion | Section 7 |
| Dim Flashing Lights (`accessibilityDimFlashingLights` **[V, iOS 17]**) | Nothing flashes; the level mark is held still as well |
| Smart Invert | Photos and the export preview are marked `accessibilityIgnoresInvertColors` **[V]** |
| Dark appearance | All tokens; tested with every state |
| Zoom | Nothing blocks it. The dock and bar are not sticky inside scroll views, so a zoomed screen pans normally |

Greyscale: a screenshot test renders the band and the reply cards without colour and checks
that every pair of states still differs (UI2-3).

### 9.6 Thinking and attention

- One filled button; one tip; at most three replies; at most seven rows in a settings section.
- The same thing is always in the same place and has the same name in every state.
- Plain words, short sentences, no metaphors, no percentages, no jargon ("model" is the only
  technical word, always as "AI model").
- Nothing has to be remembered from one screen for another: the question stays pinned; the
  user's own words stay on their card; a draft is kept.
- Simple level and Quiet screen reduce what is shown without changing where things are.
- Nothing times out. Nothing closes by itself.
- Assistive Access (`accessibilityAssistiveAccessEnabled` **[V, iOS 18]**): out of scope for
  1.0; noted for the pilot.

### 9.7 Hearing

Everything the app says is on screen as text first. No information is given only by sound.
Sounds are optional (section 3.8).

### 9.8 Checks

`XCUIApplication.performAccessibilityAudit(for:_:)` **[V]** runs on every state in sections 6.1
to 6.7, in light and dark, at the default and the largest text size, in both orientations.
Device passes with VoiceOver, Switch Control and a keyboard are UI7-1 to UI7-3. A review with
users is U10 of `19` and H12.

## 10. SwiftUI architecture

### 10.1 Where code lives

| Target | Gains | Loses |
|---|---|---|
| `VocalisContracts` (A0) | `AppDestination` without `personalize`; `CanvasPanel`, `CanvasStage`, `CanvasState` and its reducer; conversations in history (`19` section 9) | - |
| `VocalisDesignSystem` | New colour roles, type tokens, radii, targets; `VocalisMotion`; `VocalisFeedback`; `vocalisSurface`; `VocalisGlassGroup`; `Atmosphere`; `VocalisButtonStyle`; identifier catalogues for the new families | - |
| `VocalisFeatures` | `Canvas/`, `Talk/`, `Urgent/`, `FirstRun/`, `Shared/`; reworked `Phrases/`, `History/`, `Settings/` | `Shell/ShellNavigationView`, `ShellBottomBar`, `Placeholders/`, `Communicate/CandidateEditorSheet`, `Phrases/PhraseSpeakCardView` |
| `Vocalis` app | `ContentView` builds `CanvasModel` and `VocalisCanvas` | `App/Shell/VocalisShellView`, `ShellStatusBar`; one shell is left (N9 of `19`) |

The feature target still imports no audio, model or UIKit-only presentation API. Two UIKit
touchpoints are wrapped in `Shared/SystemPresentations.swift`, the only file allowed to present:
the share sheet and the link to iPad Settings.

### 10.2 State

State lives in stores that outlive views. Views are thin and can be thrown away at any resize.

```swift
@MainActor @Observable
public final class CanvasModel: ShellViewModel {        // one per window
  public private(set) var state: CanvasState             // place, panel, stage (section 4.6)
  public let talk: TalkStore
  public let phrases: PhrasesStore                 // wraps today's PhrasesViewModel
  public let history: HistoryStore                 // wraps HistoryViewModel, adds conversations
  public let settings: SettingsStore               // wraps the two settings view models
  public let output: OutputCardViewModel           // who is speaking; the one Stop
  public let statusPresenter: any StatusPresenter

  public var selectedDestination: AppDestination   // = state.place, for the contract
  public func send(_ event: CanvasEvent)           // the only way state changes
}
```

- `CanvasState` and `CanvasEvent` are value types with a pure function
  `reduce(_ state: CanvasState, _ event: CanvasEvent) -> CanvasState`, so the table in section
  4.6 is a Linux test.
- `CanvasModel` keeps conforming to `ShellViewModel`, so the frozen contract, its tests and
  `ShellUITestSupport` keep working.
- The stores are created once in `ContentView` from `AppEnvironment`. This is the fix for N2
  and T3 of `19`: today each screen creates its view model in `@State`.

```swift
@MainActor @Observable
public final class TalkStore {
  // none, setup, listening, paused, ended, chat
  public private(set) var conversation: ConversationPhase
  // idle, capturing, transcribing, composing, choosing, countdown, lowConfidence, notSure
  public private(set) var turn: TurnPhase
  public private(set) var readings: [Reading]            // kind, state, confidence
  public private(set) var asked: [AskedItem]
  public private(set) var lines: [StreamLine]
  public private(set) var replies: [ReplyCardModel]      // own words first
  public private(set) var tip: TipModel?
  public private(set) var availability: TalkAvailability // microphone, model, recognizer, voice
  public var mode: ReplyMode                             // choose, quick, live
  public var detail: DetailLevel                         // simple, standard
  public var isQuiet: Bool
  public var draft: String

  // startSetup, start, pause, resume, clear, end, openChat, paste, talk, submit, speakAsTyped,
  // speak(id), copy(id), edit(id, text), reword(kind), cancel, tipAction, dismissTip,
  // markLine(id, who)
  public func send(_ intent: TalkIntent)
}
```

`TalkStore` first wraps today's `ExpansionViewModel` (typed text in, candidates out), so UI2
ships before any listening exists. The services of `18` section 6.3 plug in behind it later. A
scripted store (`VOCALIS_UITEST_TALK_SCRIPT`, beside the existing `VOCALIS_UITEST_EXPANSION_SCRIPT`)
drives UI tests and the debug demo of CA2-2.

### 10.3 Design-system interfaces

```swift
public enum SurfaceKind { case control, panel, card, soft, stage }

extension View {
  /// The only place that names glass or a material. Picks by OS and settings (section 3.1).
  public func vocalisSurface(_ kind: SurfaceKind, in shape: some InsettableShape = Capsule(),
                             interactive: Bool = false) -> some View
  /// matchedGeometryEffect on every OS, plus glassEffectID on iPadOS 26.
  public func vocalisMorph(_ id: some Hashable & Sendable, in namespace: Namespace.ID,
                           isSource: Bool = true) -> some View
  public func vocalisAnimation<V: Equatable>(_ token: VocalisMotion, value: V) -> some View
  public func vocalisFocusRing() -> some View
}
// GlassEffectContainer on iPadOS 26, a plain Group on 18.
public struct VocalisGlassGroup<Content: View>: View
// Tones: neutral, warm, cool, mixed, grey, off.
public struct Atmosphere: View { public init(tone: AtmosphereTone) }
public struct VocalisButtonStyle: ButtonStyle {
  public enum Kind { case filled, plain, outline, text, glass, stop }
  public enum Size { case small /* 44 */, regular /* 56 */, large /* 72 */ }
}
public enum VocalisMotion { case quick, standard, morph, stage, calm, ambient
  public func animation(reduceMotion: Bool) -> Animation }
// Haptic and sound, both optional.
@MainActor public struct VocalisFeedback { public func play(_ event: FeedbackEvent) }
```

The inside of `vocalisSurface`, as a sketch (not compiled):

```swift
if reduceTransparency || contrast == .increased {
  solid(shape)
} else if #available(iOS 26, *) {
  content.glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
} else {
  content.background(.regularMaterial, in: shape).overlay(edge(shape)).shadow(...)
}
```

### 10.4 Components

Each takes value-type models and closures, so it previews and tests with no service.

| Component | Interface | Notes |
|---|---|---|
| `VocalisCanvas` | `init(model: CanvasModel)` | Atmosphere, place content, switcher, Urgent, panel host, stage host, banner. Owns the namespaces |
| `PlaceSwitcher` | `init(items: [ShellNavigationItem], selection: AppDestination, style: SwitcherStyle, conversationRunning: Bool, onSelect:)` | `SwitcherStyle`: rail, capsule, grid. Reuses `ShellNavigationItem` |
| `UrgentButton`, `UrgentBoard` | `init(phrases: [UrgentPhrase], speaking: UrgentPhrase.ID?, onSpeak:, onStop:, onClose:, onEdit:)` | Model-free |
| `PanelHost` | `init(panel: CanvasPanel?, namespace:, content: (CanvasPanel) -> some View)` | Placement by panel kind and metrics; focus in and out; Escape |
| `StageHost` | The same for `CanvasStage` | Modal trait; dim |
| `CanvasMetrics` | `init(width:height:isCompactWidth:isAccessibilityText:)` | Pure. Gives `switcherStyle`, `talkLayout`, `phraseColumns`, `sideBySide`, `isShort` |
| `ConversationBar` | `init(status: BarStatus, mode: ReplyMode?, onPause:, onResume:, onStop:, onQuiet:, onMode:, onEnd:)` | Section 6.2.2 |
| `SessionCapsule` | `init(status: BarStatus, onPause:, onReturn:)` | On the other three places |
| `ReadingBand` | `init(readings: [Reading], folded: Binding<Bool>, onWhy: (ReadingKind) -> Void)` | One accessibility element |
| `ReadingGlyph` | `init(kind: ReadingKind, state: ReadingState)` | The drawn shapes; greyscale-safe |
| `AskedCard` | `init(items: [AskedItem])` | - |
| `ConversationStream` | `init(lines: [StreamLine], onLine: (StreamLine.ID) -> Void)` | Fades at the top; "Newest" |
| `TipSlot` | `init(tip: TipModel?, onAction:, onWhy:, onDismiss:)` | Reserved height when empty in Wide and Medium |
| `ReplyDeck` | `init(replies: [ReplyCardModel], primary: ReplyPrimary, layout: ReplyLayout, onIntent: (ReplyIntent) -> Void)` | `ReplyPrimary`: speak, copy |
| `ReplyCard` | `init(model: ReplyCardModel, primary:, layout:, onIntent:)` | Inline editor inside; one element with actions |
| `WordingChips` | `init(busy: RewordKind?, onPick: (RewordKind) -> Void)` | - |
| `CountdownCard`, `LiveCard` | `init(model:, onCancel:)`; `init(heard:, saying:, said:, onWrong:)` | `TimelineView` **[V]** for the ring |
| `TalkDock` | `init(state: DockState, draft: Binding<String>, onIntent: (DockIntent) -> Void)` | Morphs to the field |
| `ModeChooser`, `ReadyPhrases`, `StartCard`, `EndedCard`, `ChatMessageCard` | Models and closures | Panels and cards of section 6.2 |
| `TalkStateCard` | `init(kind: TalkStateKind, onAction: (TalkStateAction) -> Void)` | All of section 6.2.13 from one table of strings |
| `SpeakingCapsule` | `init(output: OutputCardViewModel, onShowLarge:)` | Section 6.8 |
| `ShowLarge` | `init(text:, isSpeaking:, onSpeak:, onCopy:, onStop:, onClose:)` | - |
| `PhraseTile`, `GroupChips`, `PhraseEditor` | From today's `PhraseRowView`, `PhraseFormView` | Edit mode is a parameter |
| `ConversationList`, `ConversationDetail`, `SentenceRow`, `ExportOptions`, `ExportPreview` | Models and closures | `ExportPreview` shows the bytes that will be shared |
| `SettingsList`, `SettingsSectionView`, `WordsAndStyle` | Wrap `TTSSettingsSection`, `HistorySettingsSection` | - |
| `FirstRunFlow` | `init(step:, state: FirstRunState, onIntent:)` | - |
| `UndoBar`, `EmptyState`, `Placeholder`, `ToggleRow`, `Chip` | Small shared views | - |

## 11. Implementation steps

Where: **Linux** (edit, static checks, the pure-Swift tests in Docker), **CI** (build and tests
on a simulator; nobody has seen this run from here), **Device** (an iPad and a person), **Human**.
Size: S under half a day, M one to two days, L three to five. Each step leaves the app working
and its tests green. Steps that carry a step of `19` or `18` say so.

### UI0: foundations. No visible redesign

| ID | What | Done when | Where | Deps | Size |
|---|---|---|---|---|---|
| UI0-1 | Stores outlive views: `CanvasModel` owns the view models that screens create in `@State` today. Carries U0-1 | UI test: type, open Phrases, return: text and replies are there; the same after a resize across size classes | CI | - | S |
| UI0-2 | One speech output and one Stop for the whole app (`OutputCardViewModel` in `CanvasModel`); the speaking capsule on every place. Carries U0-2 and T3 | UI test at default and largest text, both orientations: while speech runs, `output-stop` is hittable without scrolling on all four places | CI | UI0-1 | S |
| UI0-3 | "Speak as typed" whenever there is text. Carries U0-3 | UI test with no model: type, one tap, spoken, no error shown | CI | - | S |
| UI0-4 | Contract change: `AppDestination` without `personalize`; `CanvasState`, events and reducer; visible name "Talk" in en and pt-BR | Contract tests; reducer table of section 4.6 as tests; a stored `personalize` opens Settings | Linux, CI | A0 | S |
| UI0-5 | Tokens: colour roles and pairs, type, radii, targets; SF Symbol names checked | `ColorTokenTests` pass for every new pair in four appearances; the token gallery shows them; symbol names exist (build) | Linux, CI | - | S |
| UI0-6 | `vocalisSurface`, `VocalisGlassGroup`, `vocalisMorph`, with the fallbacks of section 3.1 | Hosted render of each kind in light, dark, IC, Reduce Transparency; the app builds for iPadOS 18 with every iOS 26 symbol behind `#available`; source check: no `glassEffect` or `Material` outside the design system | CI | UI0-5 | M |
| UI0-7 | `VocalisMotion`, `VocalisFeedback` | Unit test: with Reduce Motion every token maps to `reduced`; source check: no `withAnimation(` or `.animation(` with a literal curve in `VocalisFeatures` | Linux, CI | - | S |

### UI1: the canvas

| ID | What | Done when | Where | Deps | Size |
|---|---|---|---|---|---|
| UI1-1 | `CanvasMetrics`, pure | Table test for the eight sizes of section 5 at standard and accessibility text | Linux | UI0-4 | S |
| UI1-2 | `VocalisCanvas` and `PlaceSwitcher` in its three looks; remove `VocalisShellView` and `ShellNavigationView`. Carries U1 | Four `tab-*` elements at every size; each at least 76 high in the rail; names whole at the largest text; selected trait; audit clean on four places, both orientations; no `screen-*` of an inactive place in the tree | CI | UI0-1, UI0-6, UI1-1 | M |
| UI1-3 | `PanelHost` and `StageHost`: placement, focus in and out, Escape, modal trait for stages | Hosted tests with a dummy panel and stage at three sizes; focus returns to the opener; Escape order as section 4.6 | CI | UI1-2 | M |
| UI1-4 | The one-canvas rule as a check | Source audit fails on `.sheet(`, `.fullScreenCover(`, `.popover(`, `.alert(` in `VocalisFeatures` and the app, outside `SystemPresentations.swift` and an allowlist for the two bulk confirmations | Linux | UI1-3 | S |
| UI1-5 | Urgent: button, board, seed phrases installed. Carries N8 | UI test with no model and no network: Urgent, tile, spoken, in two taps, from each place and from first run; Stop on the board | CI | UI1-3 | M |
| UI1-6 | Keyboard: shortcuts of section 9.3, focus ring, arrow keys in groups | UI test with a hardware keyboard on the simulator for each shortcut; ring visible in a screenshot; conflicts with iPadOS 26 window keys noted | CI, Device | UI1-2 | M |
| UI1-7 | Migrate the shell tests (section 12.3) | E2E-00, E2E-01, the smoke tests and the hosted layout tests pass on the canvas with four places | CI | UI1-2 | M |

### UI2: Talk

| ID | What | Done when | Where | Deps | Size |
|---|---|---|---|---|---|
| UI2-1 | Talk layout with typed input and a scripted store: zones, idle, replies, dock, tip slot. Carries U2 and the layout of CA2-2 | Layout tests at the eight sizes; one filled button in every state (a debug counter, asserted in tests); reading order as section 6.2.1 | CI | UI1-2, UI0-3 | L |
| UI2-2 | Reply cards: Speak, Copy, More, inline editor, "Different words". Carries U3 and CA2-4 | Copied text equals the card's text exactly; the item is local-only; "Copied" shown and announced; nothing spoken; E2E-04b passes with no sheet | CI | UI2-1 | M |
| UI2-3 | Band, Why, Hide, strip; `ReadingGlyph` for every state; atmosphere | Greyscale screenshot: every pair of states of a reading differs; band is one accessibility element; no reading uses `statusError` | CI | UI2-1 | M |
| UI2-4 | Conversation bar and the conversation states with fakes: start card, pause, clear, end, summary card; session capsule. UI of CA3-1 and CA2-5 | The indicator is present in every state where the fake says analysis runs, on every place; leaving the app pauses; nothing restarts by itself | CI | UI2-1 | M |
| UI2-5 | Every state of section 6.2.13 from `TalkStateCard` | One UI test per identifier, driven by launch keys; each state has a next action; typing and Urgent work in each | CI | UI2-1 | M |
| UI2-6 | Chat. UI of CA2-3 | E2E-13: paste with the system button, see what was asked, reply, copy; no microphone request | CI | UI2-2 | M |
| UI2-7 | Mode chooser, Quick countdown, Live card, behind build flags. Carries U9 | Cancel and Stop hittable in every state; the countdown does not start with VoiceOver or Switch Control on; no Quick or Live row in a build without the flag | CI | UI2-1, R3 for real use | M |
| UI2-8 | Show large and Ready phrases | Opens from a reply, a sentence and the capsule; Close and Stop hittable at the largest text | CI | UI1-3, CA2-6 | S |

### UI3 to UI6: the other places and first run

| ID | What | Done when | Where | Deps | Size |
|---|---|---|---|---|---|
| UI3-1 | Phrases: tiles, groups, Edit mode, editor panel, Undo, capsule. Carries U4 | Speak in one tap; no delete control outside Edit; one column at the largest text; E2E-02 and E2E-03 pass with no sheet | CI | UI1-3, UI0-2 | M |
| UI4-1 | Conversations in the data, then the list and the conversation. Carries U5 and CA5-2 | Migration keeps every old entry under "Single phrases"; delete can be undone; side by side from 760 | CI | A0, UI1-3 | L |
| UI4-2 | Export: options, preview, PDF and Markdown, share. Carries U6 | Files match stored examples in en and pt-BR; `#`, `*`, emoji and line breaks survive; summary absent unless turned on; the preview equals the shared bytes; temporary file gone; no network | CI; Device for the share sheet | UI4-1 | M |
| UI5-1 | Settings: seven sections, the existing voice and history sections mounted, bulk deletes. Carries U0-4 and U7 | Every control that any text in the app names exists where the text says; no "Coming in a future version" anywhere | CI | UI1-2 | M |
| UI5-2 | Words and style | Style, words, instructions and learning persist; the instructions limit and Reset work | CI | UI5-1, V5 contracts | M |
| UI6-1 | First run, six steps | Each step alone in a UI test; relaunch resumes; refusal of the microphone leaves a working app; Urgent works on step 1 | CI | UI1-3, UI1-5 | M |

### UI7 and UI8: people, devices and iPadOS 26

| ID | What | Done when | Where | Deps | Size |
|---|---|---|---|---|---|
| UI7-1 | VoiceOver pass, and the microphone risk of section 9.1 | Start, reply, copy, stop, find and export a conversation with the screen off; a written answer on VoiceOver being captioned | Device | UI2 to UI4 | M |
| UI7-2 | Switch Control pass | The same tasks with one switch; scan order written down; Stop first while speaking | Device | UI2 to UI4 | M |
| UI7-3 | Keyboard-only pass | The same tasks with no touch | Device | UI1-6 | S |
| UI7-4 | Settings matrix: Reduce Motion, Reduce Transparency, Increase Contrast, Bold Text, largest text, dark; and pt-BR at every layout | Audit clean and screenshots reviewed for the Talk states, in every combination of two; no pt-BR string cut or overlapping, checked by the native reviewer (H3) | CI, Human | UI2 | M |
| UI7-5 | Review with users. This is U10 and H12, with these mockups first | Findings written; shapes and words of the readings confirmed or changed | Human | Mockups now; UI2 later | M |
| UI7-6 | Haptics and sounds on real accessories | Yes or no per accessory; the setting is hidden where nothing can play | Device | UI0-7 | S |
| UI8-1 | Glass polish on iPadOS 26: `glassEffectID` morphs, `ConcentricRectangle`, scroll edge effect under the dock | Side-by-side video of M2, M8, M12 on 26 and on 18; no frame drops on the owner's iPad | Device | UI2 | M |
| UI8-2 | iPadOS 18 route | The full UI test plan passes on an iPadOS 18 simulator runtime or device | CI or Device | UI2 to UI6 | M |
| UI8-3 | Windows on iPadOS 26 | Every size of section 5 by dragging a window; the bar clears the window controls; Stop reachable with the bottom edge off screen | Device | UI2 | S |

Order: UI0 first, in any order inside it. UI1-1 to UI1-4, then UI1-5 and UI1-7. UI2-1 is the
long pole; UI3-1, UI5-1 and UI6-1 can run beside it. UI4-1 before UI4-2. UI7-5 starts now, with
the mockups, before UI2-1 is built. UI8 last.

How these map to `19`: U0-1 to U0-3 are UI0-1 to UI0-3; U0-4 is UI5-1; U1 is UI1-2, UI1-5 and
UI1-7; U2 is UI2-1; U3 is UI2-2; U4 is UI3-1; U5 is UI4-1; U6 is UI4-2; U7 is UI5-1 and UI5-2;
U8 keeps its gates and lands in the UI2 layout; U9 is UI2-7; U10 is UI7-1 to UI7-5. Total size:
37 steps, 12 S, 23 M and 2 L, about 35 to 62 working days, not counting the wait for people and
devices.

## 12. Accessibility identifiers and tests

### 12.1 Rules

1. An identifier names a thing, not where it is. If the thing still exists, its identifier
   stays byte for byte, whatever container it moves to.
2. An element has one identifier. There are no aliases; a rename changes the pinned constant
   and its tests in the same commit.
3. Every state in section 6 has a container with its identifier, so a test can wait for the
   state and not for a piece of text.
4. Identifiers are constants in `VocalisDesignSystem/Accessibility/`, one file per family, with
   a test that they are unique (`IdentifierCatalogTests`). UI tests pin them by value, as today.
5. Inactive places are not in the view tree, so `screen-<place>` exists only for the place on
   screen. The existing "inactive screen is absent" assertion stays true.

### 12.2 Identifiers

Kept exactly:

| Identifiers | Now on |
|---|---|
| `tab-communicate`, `tab-phrases`, `tab-history`, `tab-settings` | The four items of `PlaceSwitcher`, in all three looks |
| `screen-communicate`, `screen-phrases`, `screen-history`, `screen-settings` | The root container of the place on screen |
| `status-banner`, `status-banner-message`, `-dismiss`, `-retry`; `shell-status-*` | Unchanged |
| `expansion-input`, `expansion-submit`, `expansion-cancel`, `expansion-retry`, `expansion-regenerate` | The dock's field; Suggest; Cancel while composing; Try again; More, "Other suggestions" |
| `expansion-fragment` | The text of the "Your words" card |
| `expansion-loading`, `expansion-error`, `expansion-partial`, `expansion-empty-result`, `expansion-single-candidate` | The same states inside zone 4 |
| `expansion-empty-prompt` | The "Tap Talk, or type" line |
| `expansion-candidates`, `expansion-candidate-<uuid>`, `-speak`, `-text`, `-authorship` | The reply deck and each card |
| `expansion-candidate-<uuid>-edit`, `-save` | Items of the card's More menu. A test opens the menu first |
| `expansion-editor`, `-text`, `-save`, `-cancel`, `-error` | The inline editor inside the card |
| `expansion-fallback-speak` | "Speak as typed" in the dock, always present with text |
| `expansion-save-feedback`, `-dismiss`, `expansion-save-error`, `expansion-history-error`, `-dismiss` | The same messages |
| `output-card`, `output-status`, `output-text`, `output-error`, `output-stop`, `output-replay` | The speaking capsule, and in Talk the dock's Stop and status |
| `phrases-search`, `-search-clear`, `phrases-add`, `phrases-list`, `phrases-empty`, `phrases-empty-add`, `phrases-no-results`, `phrases-loading`, `phrases-error` | Unchanged |
| `phrases-form`, `-text`, `-language`, `-tags`, `-favorite`, `-save`, `-cancel`, `phrases-form-error` | The phrase editor panel |
| `phrases-row-<uuid>`, `phrases-row-<uuid>-speak` | The tile, and the tile as a button |
| `phrases-row-<uuid>-favorite`, `-edit`, `-delete` | On the tile, in Edit mode only |
| `phrases-undo-bar`, `-action`, `-dismiss`; `phrases-speak-voice-notice`, `-fallback`, `-retry` | Undo; inside the speaking capsule |
| `history-search`, `-search-clear`, `history-list`, `history-loading`, `history-empty`, `history-no-results`, `history-disabled`, `history-disabled-banner`, `history-error`, `history-saved-feedback`, `history-feedback-dismiss`, `history-speak-error`, `-dismiss` | Unchanged |
| `history-row-<uuid>`, `-speak`, `-speaking` | A sentence in a conversation or in "Single phrases" |
| `history-row-<uuid>-save-phrase`, `-delete` | Items of the sentence's More menu |
| `settings-tts-*`, `settings-history-section`, `-toggle`, `-explanation`, `-delete`, `-delete-confirm` | Unchanged, now on a real Settings screen |

Retired, with what replaces them:

| Retired | Replaced by |
|---|---|
| `tab-personalize`, `screen-personalize`, `placeholder-*`, `placeholder-coming-soon` | Nothing: the place is gone and no place is a placeholder |
| `vocalis.placeholder.root`, `.title` | `canvas-root`, `screen-communicate-title` (V1-T10 already planned this) |
| `expansion-screen` | `screen-communicate` |
| `expansion-speaking-status`, `expansion-stop-speaking`, `expansion-replay-speaking` | `output-status`, `output-stop`, `output-replay` |
| `expansion-fallback` | `talk-no-model` |
| `phrases-speak-sheet`, `phrases-speak-done` | `output-card`; there is nothing to close |
| `phrases-delete-confirm`, `history-delete-confirm` | `undo-bar`, `undo-action` |
| `phrases-section-favorites`, `phrases-section-other` | `phrases-group-<tag>`; Favourites is a group |
| `history-clear`, `history-clear-confirm` | `settings-history-clear`, `settings-history-clear-confirm` |

New families:

| Family | Identifiers |
|---|---|
| Canvas | `canvas-root`, `place-switcher`, `screen-<place>-title`, `panel-<kind>`, `panel-close`, `stage-<kind>`, `stage-close`, `session-capsule`, `session-capsule-pause`, `undo-bar`, `undo-action` |
| Urgent | `urgent-open`, `urgent-board`, `urgent-phrase-<uuid>`, `urgent-stop`, `urgent-close`, `urgent-edit`, `urgent-empty` |
| Talk, bar | `talk-bar`, `talk-bar-status`, `talk-pause`, `talk-resume`, `talk-bar-stop`, `talk-quiet`, `talk-mode`, `talk-mode-option-<mode>`, `talk-mode-confirm`, `talk-end` |
| Talk, reading | `talk-band`, `talk-reading-<kind>`, `talk-band-why`, `talk-band-hide`, `talk-why`, `talk-why-not-helpful` |
| Talk, said | `talk-asked`, `talk-stream`, `talk-line-<id>`, `talk-line-<id>-me`, `-them`, `-mean`, `-copy`, `talk-stream-newest` |
| Talk, reply | `talk-reword-<kind>`, `expansion-candidate-<uuid>-copy`, `-more`, `-large`, `-share`, `-note` |
| Talk, tip | `talk-tip`, `talk-tip-action`, `talk-tip-why`, `talk-tip-dismiss` |
| Talk, dock | `talk-dock`, `talk-ready`, `talk-type`, `talk-talk`, `talk-dock-more`, `talk-ready-phrase-<id>` |
| Talk, states | `talk-idle`, `talk-start`, `talk-setup`, `talk-setup-start`, `talk-listening`, `talk-paused`, `talk-clear`, `talk-ended`, `talk-chat-open`, `talk-chat-empty`, `talk-chat-paste`, `talk-chat-message`, `talk-chat-close`, `talk-capturing`, `talk-transcribing`, `talk-composing`, `talk-choosing`, `talk-countdown`, `talk-countdown-cancel`, `talk-live`, `talk-live-stop`, `talk-wrong-<id>`, and every identifier of section 6.2.13 |
| Show large | `stage-showLarge`, `large-text`, `large-speak`, `large-copy` |
| Phrases | `phrases-edit-mode`, `phrases-group-<tag>` |
| History | `history-conversation-<uuid>`, `history-single-phrases-<day>`, `history-detail`, `history-detail-empty`, `history-title`, `history-summary`, `history-summary-edit`, `history-select`, `history-back` |
| Export | `history-export`, `export-format-pdf`, `export-format-markdown`, `export-include-own`, `-times`, `-summary`, `export-preview`, `export-share`, `export-back`, `export-building`, `export-failed` |
| Settings | `settings-section-<name>`, `settings-search`, `settings-style-<name>`, `settings-word-add`, `settings-word-<id>`, `settings-instructions`, `settings-instructions-reset`, `settings-history-clear`, `settings-delete-all`, `settings-model-*` |
| First run | `firstrun-step-<n>`, `firstrun-next`, `firstrun-back`, `firstrun-skip`, `firstrun-detail-simple`, `-standard`, `firstrun-readings`, `firstrun-mic-allow`, `firstrun-model-add` |

### 12.3 How each test file changes

| File | Change |
|---|---|
| `VocalisUITests/ShellUITestSupport.swift` | `ShellTestDestination` drops `personalize`; "Communicate" becomes "Talk"; `assertActiveScreen` finds `screen-<place>-title` instead of `app.navigationBars[title]`, since the canvas has no navigation bar; placeholder bodies go |
| `E2E00LaunchTests`, `E2E00TestModeLaunchTests` | Wait for `canvas-root` and `screen-communicate`. The test-mode marker stays as an element of the canvas |
| `E2E01NavigationTests` | Four places. New cases: state kept across places (UI0-1); a conversation's capsule on other places; Escape order |
| `AccessibilitySmokeTests` | Four places; History added in landscape; the largest text in both orientations; one audit per Talk state |
| `E2E02PhraseBankTests` | Favourite, change and delete after `phrases-edit-mode`; delete waits for `undo-bar`, not a dialog |
| `E2E02bHistoryTests` | Seeded flat entries appear under "Single phrases"; clear moves to Settings |
| `E2E03SpeakHistoryTests`, `E2E03bHistoryPhraseTests`, `E2E03cNoModelsSpeakTests` | `phrases-speak-sheet` becomes `output-card`; no Done; the capsule is asserted on screen, and `app.sheets.count == 0` |
| `E2E04TextExpansionTests`, `E2E04bEditCandidateTests`, `E2E04cCancelFallbackTests`, `E2E04dInputValidationTests` | Identifiers kept. Stop and replay use `output-*`. Edit and Save go through More. The fallback test asserts "Speak as typed" is present before any error |
| `V3UITestSupport`, `V4UITestSupport`, `LocalDataUITestSupport` | Pinned constants for the retired identifiers change; new pins for the new families |
| `VocalisTests/ShellLayoutTests` | Becomes `CanvasLayoutTests`: the metrics table, and hosted renders at the eight sizes. `ShellLayout` is deleted |
| `VocalisTests/ShellNavigationLayoutHostedTests` | Becomes `PlaceSwitcherHostedTests`: three looks, four items, selection kept across a resize |
| `VocalisTests/ShellModelTests`, `ShellTestSupportHostedTests` | Run against `CanvasModel` through `ShellViewModel`; four destinations |
| `VocalisTests/AccessibilityRuntimeHostedTests` | The canvas at the largest text, regular and compact |
| `VocalisContractsTests/AppDestinationTests`, `ShellViewModelContractTests` | Four cases; the mapping of a stored `personalize` |
| `VocalisDesignSystemTests/ShellAccessibilityIDTests`, `ShellStringsTests`, `ColorTokenTests`, `LayoutTokenTests`, `TouchTargetLayoutTests` | Four places; new strings; new pairs; new radii and targets |
| `VocalisFeaturesTests/ShellNavigationItemTests`, `ShellSelectionTests` | Kept: `PlaceSwitcher` uses both types |
| `VocalisFeaturesTests/Placeholder*Tests` | Deleted with the placeholders, in UI5-1 |
| `VocalisFeaturesTests/OutputCard*Tests` | Kept: the view model is the capsule's. The hosted layout test becomes the capsule's |
| `VocalisTestSupportTests/V4UITestPinsTests` | Updated with the pins |

New tests: `CanvasReducerTests`, `CanvasMetricsTests`, `MotionTokenTests`,
`IdentifierCatalogTests`, `OneCanvasSourceAuditTests` (UI1-4), `OneFilledButtonTests`,
`ReadingGlyphGreyscaleTests`, `StopReachableTests`, `TalkStateTests`, `ExportGoldenTests`,
`FirstRunTests`. The source audits reuse `SourceAudit` from `VocalisSecurityTests`.

## 13. Differences from other documents

Not edited by this commit. Each needs the change named, or a decision.

| Document | Difference |
|---|---|
| `19` section 3.1 | The rail is a floating glass capsule of 92 with 76 pt items, not a 112 pt column with 96 by 80 buttons. Compact and large-text behaviour are as `19` said |
| `19` section 4 | The readings are the band of section 6.2.4 with the words of `18`, not "Voices" and "Tone" in a card. The tip is in its slot above the dock. "What this is about" is not on screen in 1.0 (`18` lists Topic as Later); "What was asked" takes its place. The header and its buttons are the conversation bar |
| `19` section 4, bottom bar | Four buttons, with Ready phrases first. Stop is also in the bar while the app speaks |
| `19` sections 5 to 7 | As specified here; export options replace the list instead of opening a panel over the page |
| `19` section 7 and `17` section 13.6 | No vibration on iPad (section 3.7) |
| `19` section 9 | The `U` steps are carried by `UI` steps (section 11) |
| `18` section 4 | Four fixed zones become six, in the same order of importance. The side card and the edge row move as in section 6.2.1. "I will say it" is Show large |
| `18` section 4, detail levels | Kept. "Hide" on the band and Quiet screen are the one-tap controls |
| `06` sections 2 and 3 | Five destinations become four places on one canvas; Personalize is "Words and style" in Settings; onboarding is six steps without an accessibility step |
| `06` section 4, Motor | "Minimum 44, primary 56" gains 72 for Talk and Stop and 76 for places |
| `06` section 7 | "Native SwiftUI controls as foundation" holds for controls. Navigation containers (`NavigationSplitView`, `TabView`, sheets) are not used |
| `03`, `13` | `VocalisFeatures` structure of section 10.1; one shell |
| `07`, `11` | E2E-01 has four places; the new tests of section 12.3 |
| `tickets/V1-shell.md` | The shell is the canvas; V1-T10's move of E2E-00 is part of UI1-7 |
| Strings | `shell.tab.communicate` and `shell.screen.communicate.title` become "Talk" ("Falar" in pt-BR, to be confirmed by the native reviewer, H3); the `personalize` keys go; "Expand your text", "Nothing to expand yet" and "in the Phrases tab" go (T7 and T8 of `19`) |

Still open from `19` section 10 and unchanged by this document: the wording of the notice now
that a summary is kept (the bar says "No audio is kept. A short summary is saved." until H11
answers); the legal points for readings of other people's speech.

## 14. Questions for the owner

Each has a recommendation, and the mockups follow it.

1. **A floating, labelled place switcher of our own, or the system tab view?** Ours: names are
   never dropped, items are 76 pt, it keeps identifiers for tests, and it leaves the top for the
   conversation bar. The system `TabView` is the fallback if it must look exactly like other
   iPad apps.
2. **May the background colour follow the tone?** Yes, softly, as decoration that only repeats
   the word, with a switch to turn it off. Never red. Off under Increase Contrast.
3. **Stop in two places while the app speaks?** Yes: Apple warns that the bottom of a window can
   be off screen.
4. **The tip above the dock instead of a side card?** Yes: it is near the hands, it never moves
   the page, and the replies get the full height.
5. **Should Urgent work during first run and while the app lock is showing?** Yes to both. The
   urgent phrases are not private history, and a locked app must not stop someone asking for help.
6. **Delete with Undo and no dialog for single phrases, sentences and conversations?** Yes. The
   two bulk deletes keep the system dialog.
7. **Sounds: off by default, three short ones the user can turn on?** Yes. On by default only
   when VoiceOver is running.
8. **Is "Show large" the right name for the full-screen sentence?** Yes; `18` called the same
   thing "I will say it". One name for both uses.
9. **Should the mode button be hidden until Quick or Live has passed its gate?** Yes. A chooser
   with one choice is noise.
10. **Are the keyboard shortcuts of section 9.3 acceptable?** They are a first set; UI1-6 checks
    them against iPadOS.
11. **The words on the bar that another person reads.** "Listening. No audio is kept. A short
    summary is saved." until the lawyer answers (H11).
12. **Brazilian Portuguese.** The mockups are English only. Portuguese words are often longer;
    the layout rules allow for it, and a pass with the native reviewer is part of UI7-4.

Still open from `19` and assumed here as recommended there: the app asks about reading the
conversation at first start (step 4); the summary is off in an export each time; the countdown
waits while VoiceOver or Switch Control is on; copied text stays on this iPad.

## 15. Mockups

Self-contained HTML in `mockups/v2/`: no scripts, no network. `build.py` writes them from
`parts.py` and `screens.py`, and with `--render DIR` screenshots them with an installed Chrome.
They are high-fidelity for layout, hierarchy, wording and states. They are **not** how SwiftUI
renders: glass is imitated with a CSS blur, the icons are placeholders and not SF Symbols, the
font is Inter where the iPad uses SF Pro, and nothing moves. Text in them is invented. They were
looked at in Chromium at the size given and corrected until nothing overlapped or was cut off.

| File | Shows | Size |
|---|---|---|
| `talk-choose-landscape.html` | Talk, Choose, replies ready | 1210 x 834 |
| `talk-choose-landscape-dark.html` | The same, dark | 1210 x 834 |
| `talk-choose-landscape-contrast.html` | The same, Increase Contrast with Reduce Transparency | 1210 x 834 |
| `talk-speaking-landscape.html` | The app speaking; Stop at the bottom and at the top | 1210 x 834 |
| `talk-idle-landscape.html` | No conversation yet | 1210 x 834 |
| `talk-setup-landscape.html` | The start card, opened in place | 1210 x 834 |
| `talk-mode-panel.html` | The Mode chooser, grown from its button | 1210 x 834 |
| `talk-quick-landscape.html` | Quick: the countdown | 1210 x 834 |
| `talk-live-landscape.html` | Live: speaking now | 1210 x 834 |
| `talk-chat-landscape.html` | Chat: a pasted message | 1210 x 834 |
| `talk-portrait.html` | One column | 834 x 1210 |
| `talk-compact.html` | Compact width | 375 x 834 |
| `talk-large-text.html` | The largest text size | 834 x 1210 |
| `talk-states.html` | Twelve states that are not the happy path, at real size | 1210 x 1370 |
| `urgent.html` | The Urgent board | 1210 x 834 |
| `show-large.html` | Show large | 1210 x 834 |
| `phrases.html`, `phrases-edit.html` | Phrases speaking; Edit with the editor panel | 1210 x 834 |
| `history.html`, `history-export.html` | A conversation; export options and preview | 1210 x 834 |
| `settings.html` | Settings, Words and style | 1210 x 834 |
| `first-run.html`, `first-run-steps.html` | Step 4; all six steps | 1210 x 834; 1210 x 680 |
| `navigation.html` | The place switcher: rail, dark, solid, capsule, grid | 1210 x 740 |
| `reading-states.html` | Every reading state, and in greyscale | 1210 x 700 |
| `tokens.html` | Colour in four appearances with contrast, type, shape, layers | 1210 x 1290 |
| `motion.html` | Four transitions as frames, with the Reduce Motion variant | 1210 x 800 |

Each height excludes a 28 px label that says "MOCKUP". Not drawn: pt-BR; the Why panels; Ready
phrases; the Medium layout of Phrases, History and Settings; History and Settings in Compact;
dark and high-contrast versions of anything but Talk; iPadOS 18 material against iPadOS 26 glass
(they would look the same in a browser).

## 16. Apple APIs checked

Read on developer.apple.com on 2026-12-23: each symbol's own documentation page, for its exact
name and the iOS version it starts at. That is all that was checked. Behaviour was not. A few
symbols below are not used above; they were considered, and are listed so the next reader need
not look them up.

| Since | Symbols |
|---|---|
| iOS 26 | `glassEffect(_:in:)`, `Glass` (`.regular`, `.clear`, `.identity`, `interactive(_:)`, `tint(_:)`), `GlassEffectContainer`, `glassEffectID(_:in:)`, `glassEffectUnion(id:namespace:)`, `glassEffectTransition(_:)`, `GlassEffectTransition` (`.matchedGeometry`, `.materialize`, `.identity`), `PrimitiveButtonStyle.glass`, `.glassProminent`, `ConcentricRectangle`, `scrollEdgeEffectStyle(_:for:)`, `safeAreaBar(edge:alignment:spacing:content:)`, `accessibilityDefaultFocus(_:_:)`, `UIDesignRequiresCompatibility` |
| iOS 18 | `MeshGradient`, `matchedTransitionSource(id:in:)`, `navigationTransition(_:)`, `NavigationTransition.zoom(sourceID:in:)`, `presentationSizing(_:)`, `Tab`, `TabViewStyle.sidebarAdaptable`, `onScrollGeometryChange(for:of:action:)`, `accessibilityAssistiveAccessEnabled` |
| iOS 17 | `sensoryFeedback(_:trigger:)`, `SensoryFeedback`, `Animation.smooth`, `Animation.spring(duration:bounce:blendDuration:)`, `geometryGroup()`, `ContentTransition.symbolEffect(_:options:)`, `Transition.blurReplace`, `AccessibilityNotification.Announcement`, `accessibilityDimFlashingLights`, `ContentUnavailableView`, `AVAudioApplication.requestRecordPermission(completionHandler:)`, `onKeyPress(_:action:)` |
| iOS 16 | `ShareLink`, `PasteButton`, `ViewThatFits`, `AnyLayout`, `ContentTransition.numericText(countsDown:)`, `accessibilityAction(named:_:)`, `accessibilityRotor(_:entries:)`, `confirmationDialog(_:isPresented:titleVisibility:actions:message:)`, `onGeometryChange(for:of:action:)` (back-deployed), `Font.Design.rounded` through `fontDesign(_:)` (16.1) |
| iOS 15 and earlier | `Material`, `matchedGeometryEffect(id:in:properties:anchor:isSource:)`, `keyboardShortcut(_:modifiers:)`, `hoverEffect(_:)`, `AccessibilityFocusState`, `accessibilitySortPriority(_:)`, `accessibilityElement(children:)`, `accessibilityShowsLargeContentViewer()`, `accessibilityIgnoresInvertColors(_:)`, `AccessibilityTraits.isModal`, `TimelineView`, `Menu`, `ScaledMetric`, `SceneStorage`, `monospacedDigit()`, and the environment values `accessibilityReduceMotion`, `accessibilityReduceTransparency`, `colorSchemeContrast`, `accessibilityDifferentiateWithoutColor`, `accessibilityShowButtonShapes`, `accessibilityVoiceOverEnabled`, `accessibilitySwitchControlEnabled`, `legibilityWeight`, `dynamicTypeSize` |
| UIKit and others | `UIGraphicsPDFRenderer`, `CGPDFContextBeginTag(_:_:_:)`, `UIActivityViewController`, `UIPasteControl`, `UIPasteboard.OptionsKey.localOnly` and `.expirationDate`, `UIAccessibility.prefersCrossFadeTransitions`, `.isAssistiveTouchRunning`, `UIWindowScene.sizeRestrictions`, `UIApplication.openSettingsURLString`, `LAContext`, `SFSpeechRecognizer.requestAuthorization(_:)`, `XCUIApplication.performAccessibilityAudit(for:_:)`, `UIRequiresFullScreen` (deprecated from iPadOS 26, TN3192) |

Unverified, and where it is used:

| Item | Status |
|---|---|
| Whether a custom `glassEffect` adapts to Reduce Transparency and Increase Contrast by itself | **[U]**. Apple says to test custom elements. The design uses its own solid fallback |
| How legible text is on `Material.regular` over the atmosphere on iPadOS 18 | **[U]**; UI0-6 and UI8-2 |
| Whether `sensoryFeedback` reaches Apple Pencil Pro or a Magic Keyboard trackpad | **[U]**; UI7-6 |
| That no iPad has a haptic engine | **[R]**, Apple developer forum |
| Problems with the zoom transition on iPadOS 26 | **[R]**, Apple developer forum threads |
| Window controls taking the top leading corner on iPadOS 26 | **[R]**; UI8-3 |
| Whether `UIWindowScene.sizeRestrictions` is honoured for every window mode on iPadOS 26 | **[U]**; UI8-3 |
| SF Symbol names in section 3.6 | **[U]**; UI0-5 |
| `accessibilityShowButtonShapes` | The page lists it as iOS 14 "to 1000", which may mean it is marked for deprecation **[U]**; UI0-6 |
| Tagged PDF from `UIGraphicsPDFRenderer` | **[U]**; UI4-2 |
| Keyboard shortcut conflicts with iPadOS 26 | **[U]**; UI1-6 |
| Scan order of Switch Control from `accessibilitySortPriority` | **[U]**; UI7-2 |
