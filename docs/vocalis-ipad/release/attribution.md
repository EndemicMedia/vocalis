# Model and license attribution (V8-T14, draft)

Describes the code at `a5dbc1a` (2026-12-22).

## Shipped today

- Model artifacts: none. No LLM, speech-to-text or VAD weights are bundled or
  downloaded, and there are no model manifests.
- Third-party code in the app: none. `VocalisKit` has no external package
  dependencies; the app uses Apple system frameworks.
- Voices: Apple system text-to-speech voices, provided by the operating system
  and not distributed with the app.

## Not yet attributable

The models named in `../04-on-device-ai.md` and `../13-repo-and-toolchain.md`
(section 6) are planned choices, not shipped artifacts. They are not listed here:
their exact artifacts, revisions and redistribution terms have not been verified
(human gate H2). Add each one only once its manifest exists, with the license
text and revision the manifest records.

The V8-T14 acceptance (attribution matches every shipped manifest) is therefore
not met.
