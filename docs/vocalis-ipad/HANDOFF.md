# Handoff: state at 2026-12-22

Goal: `v1.0.0-mvp` (V0 to V8) of the on-device iPad AAC app. Start with `README.md`,
`11-version-map.md`, `12-swarm-operating-protocol.md`, `13-repo-and-toolchain.md`,
`14-human-gates.md`. Ticket status: `tickets/state.json`.

## Branch

Work is on `main-3ms7dd`, ahead of `main` (`a5dbc1a`). The commits after `a5dbc1a` are
local and not pushed. Tags stop at `v0.3.0-speak`. **V4-T13 is In Progress; Lane B1 is
NOT MET.** The user approved working ahead of the open V4 gate: no ticket is marked Done
for that work.

## On the branch since `a5dbc1a`

- V4: narrower Dynamic Type audit exclusion (`expansion-submit` only), one screen title,
  fewer name-guardrail false positives, golden corpus at 100 en + 100 pt-BR.
- Web: `index.html` no longer uses or caches image API error responses.
- CI: `scripts/ci/linux-test.sh`; `verify.sh` and `.github/workflows/ios.yml` widened.
- V5: contracts and fakes (T01), style, urgent and Quick Wit expansion (T03), seed content
  not yet installed (T04, T08), fixtures and fakes half of T10.
- V6-T01 speech contracts (provisional). V7-T01 `ModelManager` contract and fake (not frozen).
- V8-T14 release doc drafts in `release/`.

## Verified and unverified

- Linux, `bash scripts/ci/linux-test.sh`: 583 tests, 12 issues (9 `factAdded`, 3
  `AtomicDataStore`). **The branch is red; expect `verify.sh L1` to fail.**
- **Never compiled or run since `a5dbc1a`:** app target, SwiftUI, SwiftData, XCUITest,
  hosted tests, `verify.sh` L3 to L5, E2E and golden-eval scripts, the CI workflow.
- `npm test` (from an agent report, sandbox without CDN access): 13 passed, 4 skipped,
  1 failed (console errors from blocked hosts). An earlier Mac run saw HTTP 401.

## Open defects and decisions

App and pipeline:
1. The app never uses the real expansion pipeline: `LiveComposition` wires
   `PlaceholderExpansionService`, and nothing constructs `LocalExpansionService`.
2. `DestinationRootView` builds `ExpansionView` without a language (English always).
3. No real model runtime, no `RealModel` suite; `scripts/models/fetch.sh` is a stub.
   A green L2 proves nothing (it skips). Ask the user before downloading weights.
4. No app code sets `styleProfile`, `isUrgent` or `isQuickWitEnabled`; V5 slots and the
   model manager are nil in `LiveComposition`.
5. History does not show the input fragment or model metadata.

Guardrails and ranking:
6. 9 `factAdded` test failures (paraphrases, see `evidence/V4-T13.md`) and 78
   false-positive hits on golden candidates. The fact check also misses additions (same
   file). Fix without letting adversarial cases through.
7. Retention 78.0% against 90%. The metric definition needs an owner decision. Candidates
   below the threshold are dropped with no retry (e.g. "water pls").
8. Parser caps candidates before guardrails and ranking, so a valid later one can be lost.
9. Parser reads only the first quoted `"candidates"` key; ranker treats "Is it cold?" and
   "It is cold." as duplicates and orders by dissimilarity; the normalizer splits
   zero-width-joiner emoji.
10. A sentence-initial name spelled like a common opener can pass the lost-name check.

Web and process:
11. A `pk_` pollinations.ai API key is hard-coded in `index.html` (meta tags, JSON-LD,
    script) in a public repo. Owner: confirm it is meant to be public, or revoke and
    replace it. It is not copied here.
12. `state.json` marks V4-T04 Done with R review pending; an agent review since returned
    APPROVE with follow-ups (8, 9).
13. Contract freeze (A0): overlapping model descriptor types, standalone
    `SpeechSessionState`, extra `ModelManager` operations, `LearnedPreferencesView` name.

## Next

1. On a Mac: `bash scripts/ci/verify.sh L0 L1 L3 L4 L5`, `scripts/e2e/run-v4-e2e.sh`,
   `scripts/e2e/run-v4-golden-eval.sh`; record exit codes in `evidence/V4-T13.md`. Check
   the navigation title at the largest text size.
2. Fix defects 1, 2 and 6; decide 7.
3. Lane B1: add MLX and a `RealModel` suite, implement `fetch.sh`, pass `verify.sh L2` and
   `scripts/e2e/device-gate-v4.sh`.
4. Only then close V4-T13 and tag.

Human gates H1 to H8 are pending: `evidence/human-queue.md`. Toolchain on the Mac: Xcode 27,
`export PATH="/opt/homebrew/bin:$PATH"`.
