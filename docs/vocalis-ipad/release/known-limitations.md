# Known limitations and transparency (V8-T14, draft)

Describes the code at `a5dbc1a` (2026-12-22), a pre-MVP build, except where noted. Since
then (version 0.9.0): Release builds offer only Choose, no Quick or Live (D32); test support
is left out of Release; speech input and conversation delete-all exist. Product owner
review is still required.

## Positioning

Vocalis is a communication aid. It does not diagnose, treat or replace clinical
care.

## Limitations of the current build

- AI suggestions do not work in the live app: no local model is wired, so it
  reports the model as unavailable. Suggestions work only with test fakes. The V4
  gate is open (`../HANDOFF.md`).
- No speech input. Text is typed.
- No voice cloning (also out of scope for the MVP).
- No model download or management, export/import, delete-all or app lock.
- No urgent-phrase path yet (NFR-055). The starter bank has 24 phrases
  (12 English, 12 Brazilian Portuguese), including a request for help.
- Interface languages are English and Brazilian Portuguese. Spanish, German and
  Italian are planned after the MVP.
- iPad only, iPadOS 18 or later.
- Available voices depend on the voices installed on the iPad.
- The Face to face view (the far half of the screen turned towards the other
  person) is untested on a device: legibility at arm's length, glare and
  VoiceOver on the turned half are checked only after ticket V-10.
- Physical-device and manual VoiceOver and Switch Control checks are pending
  (see `../evidence/human-queue.md`).

Device gating for the Whisper fallback is not described: neither the model nor
the gating exists yet.

## AI-generated and authored text (NFR-054)

Suggestion cards label each candidate by authorship, with an icon and text (for
model output, "Suggested by AI"), so the distinction does not rely on color.
AI output is a suggestion: it can be wrong or change the intended meaning, so
read it before speaking or saving it.

This statement covers the suggestion cards only. Labeling of saved phrases and
history entries has not been reviewed.

## Release engineering note

Run `scripts/ci/release-audit.sh` before a release build.
