# TTS test fixtures (V3-T10, A4)

Deterministic fixtures for V3 TTS flows. Swift mirror:
`ios/Packages/VocalisKit/Sources/VocalisTestSupport/TTSFixtures.swift`.
`tts-fixtures.json` in this folder mirrors the Swift values (voices, voice
sets, utterances, rate/pitch and availability expectations);
`VocalisTestSupportTests` fails if the two drift apart.

Test text and voice identifiers are synthetic test values, never real user
data.

## Contents

- `voices`: English (`Samantha Premium`, `Samantha Enhanced`, `Samantha`) and
  pt-BR (`Luciana Premium`, `Luciana`) test voices with deterministic quality
  ordering.
- `voiceSets`:
  - `all`: both languages installed.
  - `englishOnly`: pt-BR missing; resolving pt-BR yields
    `.unavailable(language: fallback:)` with the best English voice.
  - `portugueseOnly`: English missing; symmetric fallback to pt-BR.
  - `empty`: no installed voices; fallback is `nil`.
- `utterances`: en and pt-BR default utterances plus rate/pitch variants
  (`slowRate` 0.25, `fastRate` 0.75, `lowPitch` 0.75, `highPitch` 1.5).
- `availability`: expected `VoiceAvailability` for each catalog/language pair.

Phrase and history seed data for TTS flows reuse the V2 fixtures:
`LocalDataFixtures.starterPhrases` / `seedPhraseSpecs` and
`LocalDataSeedFixtures.historyDrafts` / `historyEntries`; phrase-bank speaks
record `TTSFixtures.phraseSpeakHistoryDrafts` with deterministic `spokenAt`
values.

## Fake TTS usage

`FakeTTSService` conforms to the frozen `TTSService` protocol and touches no
synthesizer, audio session, microphone, speaker or network.

- Default: `FakeTTSService()` succeeds immediately with `speechDuration ==
  .zero` and records `speak`/`stop`/`replay` in `events`, state transitions in
  `stateHistory`.
- Success with latency: `setSpeechDuration(_:)` for all unscripted calls, or
  queue `FakeTTSResponse.delayed(_:)` for one call.
- Failure injection: `enqueueSpeakFailure(_:)` / `enqueueReplayFailure(_:)`
  queue one-shot `TTSError` values FIFO; full scripts use
  `enqueueSpeakResponse(_:)` / `enqueueReplayResponse(_:)` with
  `.success`, `.delayed(_:)` or `.failure(_:)`.
- Cancellation injection: a delayed/scripted long playback suspends until
  `stop()`, a newer `speak(_:)`/`replay()`, or task cancellation; superseded
  or cancelled calls return normally and never change newer state.
- Voice catalog: `TTSFixtures.makeAllVoicesCatalog()`,
  `makeMissingPortugueseCatalog()`, `makeMissingEnglishCatalog()`,
  `makeEmptyCatalog()`, each backed by `FakeTTSVoiceCatalog`.

## CI launch-argument test mode (no real audio)

UI tests launch the app with the canonical argument `--vocalis-test-mode`
(aliases: argument `UITEST_MODE=1`, environment `UITEST_MODE=1`, pinned in
`LaunchOptions` / `ShellTestLaunch`). Test mode selects `AppRunMode/test`,
where `AppEnvironment` allows only services whose `origin == .fake`; CI tests
never open an audio session or require a speaker, microphone, or installed
system voice.

The app composition root (`TestComposition`, A0-owned) is the single place
that wires fakes. V3-T13 wires `FakeTTSService` and `FakeTTSVoiceCatalog` into
test mode alongside the V2 repository fakes; package and hosted unit tests
construct the same fakes directly. Real `AVSpeechSynthesizer` behavior and
pt-BR device voice availability remain covered by A2 unit tests and physical
iPad gates (H4), never by CI device audio.
