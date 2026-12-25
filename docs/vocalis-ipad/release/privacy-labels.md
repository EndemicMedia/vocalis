# App Store privacy inputs (V8-T14, draft)

Describes commit `92c90cf` (2026-12-25), version 0.9.0. Not approved, not submitted. Re-check at each
milestone tag.

## Proposed nutrition-label answers

| Question | Answer | Basis |
|---|---|---|
| Data collected by the developer | None (Data Not Collected) | No networking code, no third-party packages, no analytics or crash SDK |
| Tracking | No | Same; `PrivacyInfo.xcprivacy` declares no tracking and nothing collected |
| Required-reason APIs | UserDefaults, CA92.1 | `ios/Vocalis/Resources/PrivacyInfo.xcprivacy` |
| Non-exempt encryption | See `ITSAppUsesNonExemptEncryption` in `Info.plist` | |

Evidence: the source and network audit tests in `VocalisSecurityTests` and `VocalisAITests`. No
network capture of a live session has been done (plan P4-2).

## Microphone and speech

Usage strings are declared in six languages. The microphone is on only during a conversation or an
answer the user starts. Recognition is required to run on the device. No audio is kept.

## What the app stores on the device

| Data | Where | User control |
|---|---|---|
| Phrase bank | SwiftData store in Application Support | Add, edit, delete |
| History of the user's own utterances and conversations | Same store | Turn off, delete an entry or a conversation, clear all |
| Summaries of what others said (only while history is on) | `Summaries.json`, excluded from backup | Delete the summary or the conversation; "Clear what was said" |
| Conversation and first-run choices | `Preferences.json` | Settings |
| Seed installation state | `SeedState.json` | None |
| Voice, rate and pitch | `UserDefaults` | Speech settings |

Other people's words are not stored except as that summary. Files use the
`completeUntilFirstUserAuthentication` protection class; there is no app-layer encryption. Everything
except `Summaries.json` follows the device's normal backup (OQ-010). Conversation export (PDF or
Markdown) happens only when the user shares it; the summary is off by default.

## Before submission

- No privacy policy URL or published policy text yet (H7).
- Legal review of recording consent, tone readings and summaries (H11).
