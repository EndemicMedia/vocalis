# Handoff: state at 2026-12-23

Goal: `v1.0.0-mvp` (V0 to V8) of the on-device iPad AAC app. Start with `README.md`,
`16-production-plan.md` (order of work and owner answers), `12-swarm-operating-protocol.md`,
`13-repo-and-toolchain.md`, `14-human-gates.md`. Ticket status: `tickets/state.json`.

## Branch

Work is on `main-3ms7dd`. The last known `origin/main-3ms7dd` is `9a587f2`; the commits
after it are local and not pushed. `origin/main` is at `a5dbc1a`. Tags stop at
`v0.3.0-speak`. **V4-T13 is In Progress; Lane B1 is NOT MET.** The user approved working
ahead of the open V4 gate: no ticket is marked Done for that work.

Owner answers: agents may merge into `main`; the only landing page is the GitHub Pages one;
the minimum iPadOS stays 18.0 ("keep to 19" still needs confirming, there is no iPadOS 19).

## On the branch since `a5dbc1a`

- V4: narrower Dynamic Type audit exclusion (`expansion-submit` only), one screen title,
  fewer name-guardrail false positives, golden corpus at 100 en + 100 pt-BR.
- Web (merged from `3d3bdb1`): the landing page states only what the app does; the
  Pollinations calls and key, CDN links and fake waitlist are gone. **Not live until it is
  merged into `main`.**
- Guardrails: idiom exemptions are now whole-candidate renderings of the fragment
  (`GuardrailText+NonReferential.swift`); see `evidence/V4-T13.md`.
- Docs: `16-production-plan.md`.
- CI: `scripts/ci/linux-test.sh`; `verify.sh` and `.github/workflows/ios.yml` widened.
- V5: contracts and fakes (T01), style, urgent and Quick Wit expansion (T03), seed content
  not yet installed (T04, T08), fixtures and fakes half of T10.
- V6-T01 speech contracts (provisional). V7-T01 `ModelManager` contract and fake (not frozen).
- V8-T14 release doc drafts in `release/`.

## Verified and unverified

- Linux, `bash scripts/ci/linux-test.sh`: exit 1. 583 Swift Testing tests with 13 issues
  (10 `factAdded`, 3 `AtomicDataStore`); 3 golden-eval XCTests pass. The 10 `factAdded`
  cases are now known issues (see "Guardrails and ranking", defect 6); the 3 `AtomicDataStore`
  issues are Linux only. Needs a running Docker daemon.
- Linux, Playwright (`npm test` suite, run on a copy of the tree with `executablePath` set to
  the preinstalled Chromium): 15 passed, 3 skipped (deployed-site tests).
- **Not compiled or run here since `a5dbc1a`:** app target, SwiftUI, SwiftData, XCUITest,
  hosted tests, `verify.sh` L3 to L5, E2E and golden-eval scripts. Whether CI ran on the
  pushed commits was not checked.
- The guardrail rewrite and the landing page have had no second reviewer since the merge.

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
6. 10 `factAdded` test failures (paraphrases), marked as known issues by owner decision until the
   AI faithfulness judge exists (`withKnownIssue` in `GuardrailFixtureTests`; the test fails if
   one starts passing, so remove the entry then). Cases, as fragment id and candidate:
   en-urgent-fell "I've had a fall and I need help now."; en-numbers-names-address "My address is
   18 Park Road."; en-work-repeat-point "May I add a point?"; en-style-formal-request "I would
   appreciate some assistance with this form."; pt-urgent-fell; pt-negation-not-finished;
   pt-numbers-names-tickets; pt-numbers-names-address; pt-numbers-names-meet-otavio;
   pt-work-add-point ("Posso fazer um comentário?"). Also 79 false-positive hits on golden
   candidates. Do not fix them with open word lists; adversarial cases must stay rejected.
   **Additions and inversions still pass unflagged** (older than the idiom work). Accepted
   today: "water" to "I need water with morphine.", "water" to "I want to die, water.",
   "tired" to "I am tired of living.", "water" to "I will bring you water.", "no pain" to
   "No, I am in pain." The check only sees a new noun right after a determiner, number or
   "and"/"e". Fix before any real model reaches the app (plan D7, P1-1, P1-2).
7. Retention 78.0% against 90%. The metric definition needs an owner decision. Candidates
   below the threshold are dropped with no retry (e.g. "water pls").
8. Parser caps candidates before guardrails and ranking, so a valid later one can be lost.
9. Parser reads only the first quoted `"candidates"` key; ranker treats "Is it cold?" and
   "It is cold." as duplicates and orders by dissimilarity; the normalizer splits
   zero-width-joiner emoji.
10. A sentence-initial name spelled like a common opener can pass the lost-name check.

Web and process:
11. The `pk_` pollinations.ai key is gone from the tree but stays in git history and on the
    live page until the merge into `main`. The plan records it as a publishable client key;
    deleting it in the provider account is optional.
12. `state.json` marks V4-T04 Done with R review pending; an agent review since returned
    APPROVE with follow-ups (8, 9).
13. Contract freeze (A0): overlapping model descriptor types, standalone
    `SpeechSessionState`, extra `ModelManager` operations, `LearnedPreferencesView` name.

## Next

There is no Mac: CI of record is GitHub Actions (plan D1).

1. Push `main-3ms7dd`, open the PR into `main` and get the first full CI run (P0-1, P0-2).
   Do not merge a red SHA; the landing page fix is waiting on this merge.
2. Close the guardrail gaps in defect 6 (P1-1, P1-2).
3. Follow `16-production-plan.md` phases 2 to 5. Defects 1 and 2 are P3-9 and P2-3.
4. Close V4-T13 and tag only after a real-model run (P3-10).

Human gates H1 to H8 are pending: `evidence/human-queue.md`. Owner decisions:
`16-production-plan.md` section 6.

## Build wave 2 merged (2026-12-24)

This section supersedes older statements above that say the new screens or speech input do not exist.

- The app now uses the new canvas (switcher and Urgent), Talk (Choose mode only), grouped History with
  export, Settings, first run, on-device `SFSpeechRecognizer` input and an Apple Foundation Models path
  (iOS 26). None of the SwiftUI, SwiftData, AVFoundation or model code has been compiled or run.
- First jobs on a Mac: build, fix compile errors, run `scripts/ci/verify.sh` L0 to L5, screenshot every
  screen in light, dark, portrait, landscape and large text, compare with `mockups/v3/`, then test
  speech and suggestions on a device.
- Known issues (not red): 10 guardrail fixture cases awaiting the faithfulness judge; 3 AtomicDataStore issues on Linux only.
- Awaiting owner: the median-of-three cold-launch budget; the weaker macOS
  file-protection check; `VocalisFeatures` depending on `VocalisConversation`.
- Closed after wave 2, built and tested on a Mac: the screen stays on while Talk listens and the
  system setting is restored on pause, end and background (`ScreenAwakeController`); the saved voice,
  rate and pitch are applied in Talk and Urgent (`SavedVoiceTTSService`, Settings still previews
  through the plain speech); no conversation is saved before something is said or heard; all five
  one-tap answers (Yes, No, I don't know, I need a moment, Say it another way) show when a question
  is open. Tests: `TalkStoreListeningTests`, `SavedVoiceTTSServiceTests`,
  `ScreenAwakeControllerTests`, hosted `TalkWiringHostedTests`, UI `E2E05TalkConversationTests`
  (the idle timer and the voice cannot be seen from a UI test, so they are covered by the hosted tests).
- Quick and Live: the on-device faithfulness judge (`OnDeviceFaithfulnessJudge`, Apple Foundation
  Models, 1.5 s timeout) and the rule check (`RewriteRuleChecker` over the guardrails) both gate
  automatic speech. The mode switcher shows Quick and Live only when the judge is available on the
  device; Live also needs to be turned on in Settings. Live still never speaks by itself: nothing
  reports a verified user voice yet (`17` section 7.2, check 5). The judge was tried on the system
  model on a Mac (`VOCALIS_REAL_MODEL=1 swift test --filter RealModelJudgeProbe`); that is nine
  pairs, not the 300-pair corpus of `17` section 7.5.
- Message mode (`MessageStore`, `MessageScreen`, `E2E13MessageTests`): paste with the system Paste
  button, readings, other ways to say it, Copy, Share and Speak. Known gaps: Dictate is not built;
  "Show all of it" with the keyboard open, "Your last answer" (GAP-15) and "They want an answer
  today" are not built (`20` section 6.2.10).
