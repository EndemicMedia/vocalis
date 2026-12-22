# Personalization fixtures (V5-T10, A4)

Synthetic en and pt-BR data for the V5 personalization flows. Swift source:
`ios/Packages/VocalisKit/Sources/VocalisTestSupport/PersonalizationFixtures.swift`.
`PersonalizationFixturesTests` decodes `personalization-fixtures.json` and fails
when either side drifts. No real user data (NFR-023).

- `PersonalizationFixtures.makeServices(for:)` seeds fresh V5 fakes.
- `FakeStyleEchoExpansionService` shows the applied style in its candidate
  (E2E-05) and records calls or simulates an absent model (E2E-05b).
- Urgent phrases come from `FakeUrgentPhraseProvider`.

The E2E-05 UI tests, app launch wiring and audits are not part of these files.
