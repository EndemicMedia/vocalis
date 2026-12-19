# V5 — Personalization, Styles, Urgent Mode, Brazilian Portuguese Text MVP Tickets

Goal: deliver daily-use text communication with personalization — style presets and editor, context presets, custom vocabulary with pronunciation hints, an LLM-independent urgent mode, basic Quick Wit/expressive controls with transparent local feedback, and Brazilian Portuguese as a first-class locale (onboarding, UI strings, seeded phrase bank, TTS voice check, pt-BR prompt variants and evaluation). Style changes apply at next generation without restart; personalization can be reset independently of history; nothing is learned or transmitted without explicit, visible, editable local consent.

Parallel execution: A0 freezes the V5 contracts (`ProfileRepository`, `StyleProfile`, `UrgentPhraseProvider`, onboarding/preferences contracts) in `Vocalis/Core/Contracts/` before dependent work starts. After the freeze, A1 (UI + Accessibility), A2 (AI Runtime), and A3 (Data/ModelManager/Privacy) work in parallel in groups G5A/G5B/G5C, with A4 (QA + E2E) building fixtures, fakes, and the E2E-05 suite in G5D. Maximum 4 code-writing agents concurrently (A0 + A1 + A2 + A3) plus A4 QA; A4 writes no production code. A0 owns the Xcode project, CI, integration order, and the final gate.

## V5-T01 — Freeze V5 contracts and integrate project wiring

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V4-T13
- **Requirements:** NFR-043, NFR-044
- **Parallel group:** G5A
- **Deliverables:** Frozen contracts in `Vocalis/Core/Contracts/`: `ProfileRepository`, `StyleProfile` (tone, length, formality, emoji preference, custom instructions), `UrgentPhraseProvider`, `ContextPresetRepository`, `VocabularyRepository`, `PersonalizationFeedbackStore`, `OnboardingStateStore`, `LearnedPreferencesView` model; environment composition updates in `Vocalis/App/**`; CI updates for new targets/fixtures; localization scaffolding (en + pt-BR `Localizable.strings` structure, es/de/it deferred to P1).
- **Acceptance:** Contracts compile and are reviewable by A1/A2/A3/A4; UI-facing types contain no MLX/CoreML/AVAudio/SwiftData concrete types; merge order documented (contracts → A3 persistence → A2 prompt behavior → A1 UI → A4 tests).
- **Tests:** Contract compile check; unit test that fake implementations satisfy each protocol; CI dry run.

## V5-T02 — Profile, style, context, vocabulary, and feedback persistence

- **Owner:** A3
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V5-T01
- **Requirements:** FR-006, FR-040, FR-046, FR-049, FR-050, FR-051, FR-053, FR-054, NFR-014, NFR-046
- **Parallel group:** G5B
- **Deliverables:** In `Vocalis/Persistence/**`: SwiftData schemas and migrations for style presets (built-ins casual, formal, warm, concise, witty + custom slots with tone/length/formality/emoji/custom-instructions fields), context presets (home, school, work, clinic, restaurant), custom vocabulary entries (word/name + pronunciation hint), explicit feedback records (good/bad/edit/accepted) stored only locally, learned-preferences items, and onboarding/profile/settings state. Repositories implementing the frozen contracts; atomic writes; reset-personalization operation that removes profile/style/context/vocabulary/feedback/learned data while preserving history and phrase bank; per-class reset confirmation semantics.
- **Acceptance:** All V5 repositories persist and reload correctly; style change is visible to the next generation read path without restart; explicit feedback persists locally and is readable by the learned-preferences UI; personalization reset leaves history intact and clears feedback/learned preferences; schema versioned with tested migration; force-quit mid-write causes no corruption.
- **Tests:** Unit tests for CRUD, migration, atomicity, local-only feedback persistence, reset independence (personalization reset does not delete history; history delete does not delete personalization); integration tests via fake repositories; A4 adds persistence regression tests in `VocalisTests/**`.

## V5-T03 — Style-aware and urgent-mode prompt behavior

- **Owner:** A2
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V5-T01
- **Requirements:** FR-036, FR-037, FR-038, FR-043, FR-044, FR-049, FR-050, FR-054, FR-061, FR-099, NFR-051, NFR-054, NFR-055
- **Parallel group:** G5C
- **Deliverables:** In `Vocalis/Prompts/**` and `Vocalis/Services/AI/**`: prompt builder extensions that inject `StyleProfile` fields (tone, length, formality, emoji/no-emoji, custom instructions) and bounded context from context presets; custom vocabulary (names + pronunciation hints) surfaced to prompt and TTS hint path; urgent-mode prompt variant producing short, direct output with decorative phrasing suppressed and a hard safety rule that the LLM never produces diagnosis or emergency instructions; Quick Wit toggle adding one playful candidate without overriding core intent; tone/mood hint metadata attached to candidates (text + icon, not color-only); meaning-preservation guardrail checks extended to style variants; urgent TTS path shortened (concise utterance, immediate playback). Style is read at generation time so changes apply at next generation without restart.
- **Acceptance:** Each preset alters output consistently on the eval set; urgent output is measurably shorter and skips decoration; Quick Wit candidate preserves intent per guardrail eval; no unsupported additions on style/urgent eval fragments; user-authored edits are never silently regenerated.
- **Tests:** Unit tests for prompt construction per preset/context/vocabulary combination; guardrail violation tests; integration tests with fake LLM asserting style-dependent outputs; A4 eval harness runs (see V5-T09).

## V5-T04 — Urgent phrase sheet provider (LLM-independent)

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V5-T01
- **Requirements:** FR-037, FR-098, FR-061, NFR-055
- **Parallel group:** G5B
- **Deliverables:** `UrgentPhraseProvider` implementation backed by curated urgent phrase seed data in `Vocalis/Resources/SeedData/**` (en + pt-BR), loadable with zero model inference; phrases playable via TTS immediately in one action; curated content reviewed to contain no diagnosis/emergency-instruction generation (static, human-curated text only); short direct LLM expansion offered only as optional secondary action when an LLM is loaded.
- **Acceptance:** Urgent sheet opens and speaks with no LLM loaded (airplane mode, no model installed); curated phrases are independent of any generative path; urgent TTS utterance is shortened and plays reliably.
- **Tests:** Unit tests for provider with no model present; integration test: TTS speak event recorded by fake TTS with LLM adapter absent; E2E-05b covers the UI path.

## V5-T05 — Personalize hub: style editor, context, vocabulary, learned preferences UI

- **Owner:** A1
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V5-T01, V5-T02
- **Requirements:** FR-040, FR-046, FR-049, FR-050, FR-051, FR-053, FR-054, FR-091, FR-093, FR-096, NFR-033
- **Parallel group:** G5A
- **Deliverables:** In `Vocalis/Features/**`: Personalize screen with style preset picker (casual, formal, warm, concise, witty, custom) and editor fields (tone, length, formality, emoji allowed/no-emoji, custom instructions); context preset selector (home, school, work, clinic, restaurant); custom vocabulary editor including names and pronunciation hints; explicit feedback controls (good/bad/edit/accepted) routed from candidate views into the local feedback store; learned-preferences screen showing explicit feedback as visible, editable, deletable items with a clear "nothing is learned or sent without your action" statement; reset-personalization flow with confirmation, independent of history deletion; empty states for no custom styles/vocabulary/feedback; accessibility identifiers for E2E; Dynamic Type and contrast compliance; all strings externalized.
- **Acceptance:** User can create/edit/select style and context presets and vocabulary entirely through UI; changes take effect at next generation without restart; feedback captured from candidates appears in learned preferences and persists locally; learned preferences are fully visible and editable; reset removes personalization including feedback/learned preferences but not history; VoiceOver can complete all Personalize flows.
- **Tests:** UI unit tests for view models; accessibility audit of new screens; E2E-05 and E2E-05d exercise the flows including feedback/learned-preferences persistence and reset.

## V5-T06 — Urgent mode and Quick Wit UI

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V5-T01, V5-T04
- **Requirements:** FR-037, FR-040, FR-043, FR-044, FR-058, FR-061, FR-091, FR-096, FR-098, NFR-055
- **Parallel group:** G5A
- **Deliverables:** Urgent mode entry reachable in one action from the communication screen; curated urgent phrase sheet with large targets, immediate speak on selection, speaking state with cancel control; optional short direct expansion action shown only when LLM is available; safety copy stating urgent phrases are curated and the LLM never provides diagnosis or emergency instructions; Quick Wit toggle on the candidate view adding expressive alternative(s); tone/mood labels with icons (never color-only); explicit local feedback controls (good/bad/edit/accepted) on candidates; failure state when TTS unavailable with clear guidance.
- **Acceptance:** Urgent sheet opens and speaks in one action with no LLM; Quick Wit adds a playful candidate without replacing core candidates; feedback taps store locally and appear in learned preferences; all mood/status cues are icon+text.
- **Tests:** UI unit tests for urgent view model (no-LLM path) and feedback capture to learned preferences; accessibility smoke on urgent/Quick Wit controls; E2E-05b and E2E-05d feedback path.

## V5-T07 — pt-BR onboarding and first-run flow

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V5-T01, V5-T02
- **Requirements:** FR-001, FR-002, FR-006, FR-007, FR-023A, NFR-026, NFR-033, NFR-042
- **Parallel group:** G5A
- **Deliverables:** First-run onboarding flow in `Vocalis/Features/**`: local-only privacy explanation in plain language, language choice (pt-BR first-class, en), accessibility setup options (large targets, high contrast, reduced motion, VoiceOver guidance), storage/model-setup explanation noting that full model download UI arrives in a later version (V5 device testing uses a preloaded/development-installed model artifact); display name and communication preferences step; onboarding completion state persisted so it does not replay; full pt-BR strings for all P0 flows (onboarding, communicate, phrase bank, history, settings, Personalize, urgent).
- **Acceptance:** User can complete onboarding entirely in pt-BR; choices persist across relaunch; airplane-mode first launch after onboarding reaches the communication screen; no network calls during onboarding.
- **Tests:** UI tests for onboarding step order and persistence; locale-switch unit tests; E2E-05c runs the full pt-BR flow.

## V5-T08 — pt-BR phrase bank seed, TTS voice check, and history search/tag basics

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V5-T01, V5-T02
- **Requirements:** FR-011, FR-023A, FR-047, FR-069, NFR-042
- **Parallel group:** G5B
- **Deliverables:** pt-BR seeded phrase bank in `Vocalis/Resources/SeedData/**` (curated everyday + urgent phrases); locale-aware seed loading so pt-BR users get Portuguese phrases on first run; pt-BR TTS voice availability check (system voice enumeration for pt-BR, user-visible status and fallback guidance when no pt-BR voice is installed); history search by text and basic tags with local indexed query; tag assignment support in history repository.
- **Acceptance:** pt-BR first run shows Portuguese phrase bank; missing pt-BR TTS voice produces clear guidance, not silence; history search returns local matches quickly; tags persist.
- **Tests:** Unit tests for locale-aware seeding, voice availability check (fake TTS), and search/tag queries; integration test with seeded store; E2E-05c and E2E-05d cover UI paths.

## V5-T09 — pt-BR LLM prompt variants and evaluation

- **Owner:** A2
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V5-T01, V5-T03
- **Requirements:** FR-023A, FR-036, FR-038, NFR-051
- **Parallel group:** G5C
- **Deliverables:** pt-BR prompt variants in `Vocalis/Prompts/**` (style presets, urgent, Quick Wit rendered in Portuguese); pt-BR evaluation fragment set and scoring harness in A2-owned fixtures; documented eval results per style preset on pt-BR fragments including meaning-preservation (unsupported-addition) rate; language routing so pt-BR-selected users get Portuguese prompts and candidates.
- **Acceptance:** pt-BR eval shows each preset alters output consistently with low unsupported-addition rate; results recorded and shared with A0 for the gate; no English leakage into pt-BR candidates on eval set.
- **Tests:** Eval harness runs in CI with fake LLM (deterministic) and on device with real model (Lane B, V5-T12); unit tests for prompt language selection.

## V5-T10 — QA fixtures, fakes, and E2E-05 suite

- **Owner:** A4
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V5-T01
- **Requirements:** FR-040, NFR-044, NFR-047
- **Parallel group:** G5D
- **Deliverables:** In `VocalisTestSupport/**`, `TestFixtures/**`, `VocalisUITests/**`, `scripts/e2e/**`: fake profile/style/context/vocabulary/feedback repositories; fake urgent phrase provider; pt-BR and en localized fixtures; E2E-05 (change style → next expansion reflects style via fake LLM assertion; style persists after relaunch); E2E-05b (urgent mode opens curated phrases and speaks without LLM — fake LLM absent/unloaded); E2E-05c (pt-BR locale: onboarding → communicate → phrase → TTS flow in Portuguese); E2E-05d (context/vocabulary/feedback persistence; learned preferences visible/editable; reset personalization clears feedback/learned preferences and leaves history intact); accessibility smoke for Personalize/urgent/onboarding screens; network-audit check that no feedback or personalization data is transmitted; log audit that no phrase/transcript/profile content appears in logs.
- **Acceptance:** All four E2E tests pass deterministically in CI on simulator; skipped or disabled E2E tests do not count as passing; failure reports include test ID and logs.
- **Tests:** E2E-05, E2E-05b, E2E-05c, E2E-05d; accessibility smoke; network and log audits; unit/integration test coverage review for V5-T02 through V5-T09.

## V5-T11 — Localization scaffolding and pt-BR string review

- **Owner:** A1
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V5-T01, V5-T07
- **Requirements:** FR-023A, NFR-042, NFR-033
- **Parallel group:** G5A
- **Deliverables:** Complete externalized string catalog for en + pt-BR covering all V5 screens; string review pass for plain-language and cognitive-accessibility wording; scaffolding (catalog structure, pseudo-localization check) ready for es/de/it in a later P1 version; no hardcoded user-facing strings in A1-owned screens.
- **Acceptance:** Switching locale to pt-BR localizes all P0 flows; no missing-key placeholders in P0 screens; pseudo-localization check passes without truncation of critical content at large Dynamic Type sizes.
- **Tests:** Unit test for string catalog completeness; E2E-05c locale assertions; layout test at accessibility sizes in both locales.

## V5-T12 — Lane B real-model pt-BR device smoke

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V5-T03, V5-T04, V5-T08, V5-T09, V5-T10
- **Requirements:** FR-023A, FR-036, FR-037, NFR-010, NFR-051, NFR-055
- **Parallel group:** G5D
- **Deliverables:** Device test script in `scripts/e2e/**` for physical iPad M1/M2: pt-BR text expansion with a preinstalled/development-installed local LLM artifact (no network; full download UI arrives in V7); style preset and urgent-mode expansion checks with the real model; real pt-BR TTS voice check (system pt-BR voice speaks curated and expanded text); offline (airplane mode) run of the pt-BR text flow; gate report with latency and eval observations for A0.
- **Acceptance:** pt-BR text flow passes on device with the real local LLM and real pt-BR TTS voice, no network; urgent curated phrases speak without the LLM; report delivered to A0 before the gate. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Device smoke script pass; airplane-mode run; E2E-05c manual device pass evidence; no-network capture during the run.

## V5-T13 — V5 gate: integration, full regression, and tag

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V5-T01, V5-T02, V5-T03, V5-T04, V5-T05, V5-T06, V5-T07, V5-T08, V5-T09, V5-T10, V5-T11, V5-T12
- **Requirements:** FR-040, NFR-010, NFR-020, NFR-023, NFR-042, NFR-044, NFR-047
- **Parallel group:** G5A
- **Deliverables:** Final merge of all V5 branches in dependency order; full CI run; gate checklist; tag `v0.5.0-personalized`.
- **Acceptance:** All V0–V5 E2E tests pass continuously in CI (skipped/disabled tests do not count as passing); Lane B1 pt-BR real-model text flow passes on the Mac host (V5-T12 report) and the iPad run is recorded as human gate H4; MVP text-only communication usable end-to-end (type/paste → style-aware expansion → select/edit → TTS → history) in en and pt-BR; urgent mode works with no LLM; explicit feedback stored locally and learned preferences visible/editable/resettable without affecting history; no open P0 defects; no regressions in V0–V4 suites; network audit shows no content transmission (including feedback); log audit shows no audio/transcript/profile content in logs; tag created.
- **Tests:** Full V0–V5 E2E suite in CI; E2E-05, E2E-05b, E2E-05c, E2E-05d (including feedback/learned preferences) green; device gate report attached; accessibility smoke green; tag `v0.5.0-personalized` created only after all checks pass.
