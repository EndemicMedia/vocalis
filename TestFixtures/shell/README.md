# Shell test fixtures (V1-T09, A4)

Deterministic fixtures for the V1 shell. Swift mirror:
`ios/Packages/VocalisKit/Sources/VocalisTestSupport/ShellFixtures.swift`
(plus `ShellAccessibilityIdentifiers.swift` and `ShellTestLaunch.swift`).
`shell-fixtures.json` in this folder mirrors the Swift values;
`VocalisTestSupportTests` fails if the two drift apart.

## Contents

- `launch`: test-mode flags. Canonical: `--vocalis-test-mode`.
  Aliases: argument `UITEST_MODE=1`, environment `UITEST_MODE=1`.
  Anything else is live mode (frozen in `LaunchOptions`, V1-T02).
- `accessibilityIdentifiers`: `tab-<destination>` and `screen-<destination>`
  per `AppDestination` raw value (V1-T01 convention, used by V1-T03/V1-T06),
  status banner IDs, and the V0 placeholder IDs current UI tests query.
- `statusMessages`: one deterministic `StatusMessage` per `StatusSeverity`
  plus the unavailable message. IDs are fixed (`5348454C-...0001`..`0005`);
  `messageKey` values are V1-T05 localization keys, never user content.

## Reuse rules for V2+

- Never add user content, transcripts, or real phrases here. Fixtures carry
  localization keys and fixed IDs only (NFR-023).
- Add a fixture in Swift first, mirror it in JSON, and let the drift test
  prove they match. Do not hand-edit one side only.
- A new destination or severity is a contract change (A0). When one lands,
  extend the JSON lists and the Swift fixtures in the same ticket.
- UI tests (`VocalisUITests`) link no package product, so they keep string
  literals. The package tests pin those literals; rename an identifier in
  production only by updating the literals, these fixtures, and the pins
  together.
