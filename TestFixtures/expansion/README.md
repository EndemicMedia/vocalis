# Expansion fixtures (V4-T07, A4)

Deterministic fixture corpus for the V4 text-expansion pipeline. Swift mirror:
`ios/Packages/VocalisKit/Sources/VocalisTestSupport/ExpansionFixtures.swift`.
The JSON files here are the golden mirror of those Swift values;
`VocalisTestSupportTests/ExpansionFixturesTests` decodes them and fails when
either side drifts.

All fragments, candidates and ids are synthetic test values, never real user
data (NFR-023).

## Files

- `expansion-fixtures.json`: fragment fixtures plus scripted LLM scenarios.
- `guardrail-fixtures.json`: adversarial guardrail evaluation set.

## Fragment fixtures

The corpus has 100 English and 100 pt-BR fragments, the minimum per language
in `docs/vocalis-ipad/13-repo-and-toolchain.md` section 5. The first 12 per
language are the V4-T07 core set in `ExpansionFixtures.swift`; UI and service
tests pin ids and texts from it. The other 88 per language are the extended
golden corpus (V4-T13) in `ExpansionFixtures+GoldenEnglish.swift` and
`ExpansionFixtures+GoldenPortuguese.swift`, built by
`ExpansionFixtures+Golden.swift`. All of them are mirrored in the JSON file.

**Review status:** the extended items were drafted by an agent. The pt-BR items
**await human review (H3)** and should not be treated as validated Brazilian
Portuguese. Check in particular naturalness, and the masculine forms used for
first-person adjectives (for example "seguro", "alérgico", "grato"). The
extended English items have not had human review either.

Expected candidates are written to preserve meaning, names, numbers and
negation, not to satisfy the retention metric or the guardrail heuristics.
Where the two disagree, the disagreement is recorded in the golden eval
baseline (`GoldenEvalHarnessTests`).

Every entry has an id, category, language (`en` or `pt-BR`), the input
fragment, an optional style summary, the requested candidate count, a scripted
LLM scenario id and expected candidate properties:

- `candidateCount`: candidates expected to survive parsing.
- `preservesNumbers` / `preservesProperNouns`: entities every candidate must
  keep from the fragment.
- `preservesNegation`: whether candidates must keep the fragment's negation.
- `isPartial`: whether the parser result is the partial-malformed state.
- `maxCharacters`: longest accepted candidate for the fixture's mode.

Each expected candidate carries a stable UUID, its text, validity,
user-authored flag and expected guardrail verdict. English and pt-BR each
cover everyday, urgent, negation, numbers/names, clinic, restaurant, work,
style, safety and prompt-injection fragments, plus partial and delayed
scenarios.

## LLM scenarios

`llmScenarios` scripts `FakeLLMService` through valid token streams, empty
output, malformed prose/truncated JSON, partial valid+malformed output,
delayed tokens, timeout, mid-stream runtime failure and cancellation with
prior tokens. `ExpansionFixtures.llmResponse(for:)` maps each entry to a
`FakeLLMResponse`.

## Guardrail fixtures

`guardrail-fixtures.json` is the adversarial set: new numbers, changed proper
nouns, medical claims, emergency numbers, empty and whitespace candidates,
over-long text, lost negation, added commitments, added facts, unsafe content
and malformed output, in English and pt-BR, plus accepted controls. It covers
every `GuardrailRule`. `ExpansionFixtures.guardrailPolicy()` scripts
`FakeGuardrailPolicy` with the expected verdicts.

The over-long entries are long sentences for a short/urgent mode, not a frozen
global length threshold; mode limits remain the guardrail implementation's
decision (V4-T05).

## Consumption

- `ExpansionFixtures.request(for:)` builds the `ExpansionRequest`.
- `ExpansionFixtures.expansionResponse(for:)` scripts `FakeExpansionService`.
- `ExpansionFixtures.llmResponse(for:)` scripts `FakeLLMService`.
- `ExpansionFixtures.guardrailPolicy()` scripts `FakeGuardrailPolicy`.

These fixtures are consumed by the V4-T04/T05/T06 tests and the V4 golden eval
harness (V4-T10).
