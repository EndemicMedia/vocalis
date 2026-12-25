# Known limitations and transparency (V8-T14, draft)

Describes commit `92c90cf` (2026-12-25), version 0.9.0, a pre-release build that no physical iPad has
run. Work not yet committed is not covered. Product owner review is still required.

## Positioning

Vocalis is a communication aid. It does not diagnose, treat or replace clinical care, and it does not
contact emergency services.

## Limitations of this build

- Release builds offer only Choose: you pick what is spoken. Quick and Live are not offered.
- Suggestions, tone and style readings and the summary of what others said need Apple's on-device
  model: iPadOS 26 or later with Apple Intelligence. On iPadOS 18, or without it, there is no AI;
  typing, phrases, history, captions and speech output remain.
- Whether the model handles Brazilian Portuguese or tense content well has not been measured. Tone
  and style readings can be wrong.
- Speech input uses Apple's on-device recognition. Accuracy, including for atypical speech, has not
  been measured.
- Dictation into the Message screen is not built. There is no voice cloning.
- No app lock, no profile export or import, no model download. Conversations can be exported as PDF
  or Markdown.
- Deleted summary text may stay in unused pages of the store file until it is overwritten
  (not tested).
- Interface strings exist in English, Brazilian Portuguese, German, Spanish, French and Italian.
  None has had a native-speaker review yet.
- The safety word lists, ready phrases and tips have not had a safety or speech-language review (H10).
- iPad only, iPadOS 18 or later. Available voices depend on those installed on the iPad.
- The Face to face view (the far half of the screen turned towards the other person) is untested on a
  device: legibility at arm's length, glare and VoiceOver on the turned half are checked only after
  ticket V-10.
- Physical-device and manual VoiceOver and Switch Control checks are pending
  (see `../evidence/human-queue.md`).

## Runtimes tested (P2-13)

Simulator only. `scripts/ci/sim-setup.sh` uses the iOS 26.4 runtime by default. An iOS 18.0 runtime
is installed on the owner's Mac, but no run on it is recorded: treat iPadOS 18 as untested. No run
log for `92c90cf` is kept in `build/`, and GitHub CI has not passed on it.

## AI-generated and authored text (NFR-054)

Suggestions are labelled by authorship with text, not color alone, and your own words stay first.
AI output can be wrong or change the meaning: read it before speaking. Labeling of saved phrases and
history entries has not been reviewed.

## Release engineering note

Run `scripts/ci/release-audit.sh` before a release build.
