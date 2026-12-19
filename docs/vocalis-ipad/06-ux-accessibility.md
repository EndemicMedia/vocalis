# 06 — UX and Accessibility Architecture

## 1. Experience Principles

1. **Talk fast** — reduce taps between intent and spoken output.
2. **Dignity first** — adult voice, not childlike or apologetic.
3. **Show, don't hide** — original fragment, candidates, model state, and limits are visible.
4. **One clear next action** — especially during onboarding, errors, and model setup.
5. **Accessible by default** — VoiceOver, Switch Control, full keyboard access, large text, high contrast, and reduced motion are core; dedicated eye-gaze accessory integration is post-MVP P2.
6. **Forgiving** — cancellation, undo, offline fallback, and manual text always available.
7. **Calm under pressure** — urgent mode is immediate and minimally decorative.

## 2. Information Architecture

Top-level destinations:

1. **Communicate** — main input, listening, candidates, speak output.
2. **Phrases** — favorites, phrase bank, categories.
3. **History** — recent utterances, search, delete, save as phrase.
4. **Personalize** — styles, vocabulary, context presets.
5. **Settings** — models/offline readiness, privacy, accessibility, language, app lock, export/import/about.

On iPad, use adaptive layout: sidebar or tab-based navigation; main communication surface always reachable. Landscape and portrait both supported.

## 3. Screen Specifications

### 3.1 First-run Onboarding

Screens/steps:
1. Welcome and purpose in plain language.
2. Local-only/privacy explanation.
3. Language choice.
4. Model setup: recommended model, size, download progress, storage check, offline-ready result.
5. Microphone permission explanation (request on first speech use or onboarding with skip).
6. Accessibility setup: text size, contrast, motion, VoiceOver hint.
7. Ready screen -> Communicate.

Requirements:
- Skip model download allowed? No for AI, but manual text/phrase-bank path still accessible; show setup state.
- Show approximate download size and time; allow cancel/resume.
- Explain model download is only network use.

### 3.2 Communicate Screen

Layout:
- Large input area / microphone primary action.
- Mode chips: Text, Speak, Phrases (pictogram/symbol mode is post-MVP P2).
- Style selector summary.
- Current state banner: idle/listening/transcribing/thinking/ready/speaking/error.
- Candidate cards with original fragment visible.
- Select -> speak/edit/save.
- Urgent mode always reachable with large control.

Interaction:
- Tap mic for push-to-talk (MVP); live mode P1.
- Text submit via keyboard action.
- Tap candidate to speak; edit icon to edit first; save icon to phrase bank.
- Swipe between candidates optional; buttons always present as accessible alternative.
- Long-press or menu for retry/regenerate.

### 3.3 Listening / Transcribing State

- Clear visual + haptic/audio cue for recording.
- Stop/cancel always reachable with large target.
- Timer/level indicator not sole status.
- After stop: progress state with cancel.
- Low confidence transcript shown with edit/retry/fallback action.

### 3.4 Candidate View

Each candidate card shows:
- Candidate text
- Tone label/icon (not color only)
- Primary action: Speak
- Secondary: Edit, Save, Copy (optional)
- Original fragment accessible via persistent header or disclosure

Rules:
- Never auto-speak first candidate by default unless user enabled auto-speak.
- If only one valid candidate, show clearly.
- If degenerate/unsafe output rejected, show safe message and retry path.

### 3.5 Output / Speaking State

- Large readable text card for face-to-face.
- Stop/replay controls.
- Auto-rotate large-text mode supported.
- Playback failure shows text and retry; never blank.

### 3.6 Phrases

- Favorites at top.
- Search and category filter.
- Add/edit/delete phrase.
- Tap to speak.
- Edit target large; delete has undo or confirmation.
- Works when models unavailable.

### 3.7 History

- List recent utterances with input, output, timestamp, model used if relevant.
- Search local.
- Delete entry; clear all in settings.
- Save utterance as phrase.
- If history disabled, show explanation and no stored list.

### 3.8 Personalize

- Style presets: casual, formal, warm, concise, witty, custom.
- Edit fields: tone, length, formality, emoji, custom instruction.
- Custom vocabulary list.
- Context presets list.
- Learned preferences view (explicit feedback items visible/editable/deletable with reset; automatic ranking beyond explicit feedback is P2).
- Every change reversible/resettable.

### 3.9 Settings

- Models:
  - Role (STT/LLM/TTS/VAD), installed version, size, status
  - Download/update/delete
  - Fallback model settings
  - Offline readiness summary
- Language.
- Accessibility.
- Privacy: local-only explanation, history toggle, delete data, export/import.
- App lock.
- Diagnostics export.
- Licenses/attributions.

### 3.10 Error and Empty States

| State | Message/behavior |
|---|---|
| No models installed | Explain setup needed; offer download; allow phrase bank/text read-only if useful |
| Download failed | Retry/resume; show reason category; keep last good model |
| Model corrupt | Quarantine + re-download; fallback if available |
| Mic denied | Guide to Settings; text input available |
| STT low confidence | “Not sure I heard that correctly” + edit/retry/fallback |
| LLM timeout | Retry with shorter context; phrase bank option |
| TTS failed | Show text prominently + retry |
| Thermal warning | Suggest lighter mode; switch automatically if policy active |
| Storage full | Show usage + cleanup actions; block affected download only |
| Offline but model ready | Normal operation; no error |
| Offline and model missing | Explain download requires connection; manual path available |

## 4. Accessibility Requirements and Patterns

### Vision
- VoiceOver labels, traits, values, hints on every interactive element.
- Logical focus order; modal focus handling; announcements for state changes (e.g., candidates ready).
- Dynamic Type including accessibility sizes; no clipping of primary controls/text.
- High contrast support; verify contrast AA.
- Avoid images of text; use semantic SwiftUI text.
- Large-text presentation mode.

### Motor
- Minimum 44x44 pt; primary actions >= 56 pt.
- Switch Control and full keyboard access for all P0 flows.
- No precision gestures required; alternatives for swipe.
- Hold vs toggle push-to-talk option for users who cannot hold.
- Generous spacing; no accidental destructive actions.

### Cognitive
- Consistent layout and labels.
- Plain language, short instructions.
- Limit choices on primary screen; progressive disclosure.
- Clear mode/status indication.
- Undo/confirmation for destructive actions.
- No time-limited selection except explicit urgent/recording state with cancel.

### Hearing
- All spoken output also shown as text.
- Visual cue for listening/speaking/error; optional haptics.
- TTS volume/voice controls accessible.

### Color and Motion
- Color never sole indicator; pair with icon/text.
- Respect Reduce Motion; no essential animation.
- Flashing avoided.

### Accessibility Testing
- VoiceOver full P0 flows on device.
- Switch Control and keyboard-only P0 flows.
- Dynamic Type max size layout check.
- Contrast checker + manual review.
- Reduced motion behavior.
- Pilot testing with AAC users and assistive tech users.

## 5. Latency and Feedback Patterns

- Immediate acknowledgement on submit (pressed/submitted state).
- If >300 ms, show progress indicator; if >2 s, show cancel + status text.
- Do not block UI; allow cancel any time.
- Streaming candidates optional; MVP can show skeleton then candidates.
- Speak action gives immediate audio/visual response.
- Cache system TTS voice check; if voice missing, explain and use default.

## 6. Copy and Tone Guidelines

- Use direct, respectful language.
- Avoid “disabled person” as identity label unless user chooses; prefer “person with a speech disability” or “AAC user” in product copy.
- Avoid overpromising “always understands” or medical claims.
- Explain AI uncertainty honestly: suggestions can be edited; original fragment always accessible.
- Urgent mode copy is short and literal.
- Privacy copy explicit: “Your speech and text stay on this iPad.”

## 7. Design System Baseline

- Native SwiftUI controls as foundation.
- Minimum text sizes and scalable typography.
- Semantic color tokens with light/dark and high contrast.
- Large touch target tokens.
- Status components: banner, progress, inline error, undo toast (announce to VoiceOver).
- Focus ring and keyboard navigation support.
- Localized string keys from day one.

## 8. UX Acceptance Checklist

- [ ] All P0 flows complete with VoiceOver on.
- [ ] All P0 flows complete with Switch Control/keyboard.
- [ ] Largest Dynamic Type does not block primary actions.
- [ ] Offline state clearly communicated and core flows work.
- [ ] Original fragment visible with candidates.
- [ ] Candidate can be edited before speaking.
- [ ] Urgent mode reachable in one action and does not require LLM.
- [ ] Phrase bank available when models missing.
- [ ] Error states always offer next action.
- [ ] Destructive actions confirm or allow undo.
- [ ] No content in logs or default diagnostics.
