# App Store privacy inputs (V8-T14, draft)

Describes the code at `a5dbc1a` (2026-12-22). Not approved, not submitted.
Re-check before release: model download (V7), speech input (V6) and
export/import (V8) are not built yet and can change these answers.

## Proposed nutrition-label answers

| Question | Answer | Basis |
|---|---|---|
| Data collected by the developer | None (Data Not Collected) | No networking code, no third-party packages, no analytics or crash SDK |
| Tracking | No | Same |

Evidence so far: the `NoNetworkAuditTests`, `LogAuditTests` and `SourceAuditTests`
suites passed (`../evidence/V4-T13.md`). The V8-T14 cross-check against the
E2E-08g network capture has not been done: E2E-08g does not exist yet.

## What the app stores on the device

| Data | Where | User control today |
|---|---|---|
| Phrase bank, including saved suggestions | SwiftData store in Application Support | Add, edit, delete |
| History of utterances (on by default, limit 1,000 entries) | Same store | Turn off, delete an entry, clear all |
| Profile basics and settings | Same store | History switch |
| Seed installation state | `SeedState.json` next to the store | None |
| Voice, rate and pitch preferences | `UserDefaults` | Speech settings |

Store files use the `completeUntilFirstUserAuthentication` data-protection class.
There is no app-layer encryption and no backup exclusion, so this data follows the
device's normal iCloud or computer backup (decision open: OQ-009).

## Permissions

`Info.plist` declares no usage descriptions. The app does not request the
microphone, speech recognition, Personal Voice or local network access.

## Before submission

- No privacy manifest (`PrivacyInfo.xcprivacy`) exists. The app uses
  `UserDefaults`, a required-reason API, so one is needed. Review the other
  required-reason categories at the same time.
- No in-app privacy summary exists yet (FR-086, NFR-026).
- No privacy policy text for the app was found in `docs/vocalis-ipad/` or `ios/`.
