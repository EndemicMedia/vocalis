# V2 — Local Data, Phrase Bank, History Foundation Tickets

Goal: persistent local data works fully offline with no AI. V2 delivers a versioned SwiftData/SQLite schema for the phrase bank, history, settings, and profile basics; protocol-backed repositories with atomic writes and tested migrations; a seeded phrase bank with English and Brazilian Portuguese starter phrases; the phrases UI (list, search, add, edit, favorite, delete, undo); a minimal history UI with a history-disable mode that persists no utterance text; and an app data protection baseline with zero network calls.

Parallel execution: A0 + A1 + A3 are the three code-writing agents for V2 (no A2 production work), with A4 QA running in parallel — max 3 concurrent code writers plus QA, within the global cap of 4 code writers + A4. A0 first freezes the `PhraseRepository`, `HistoryRepository`, and `SettingsRepository` contracts in `Vocalis/Core/Contracts/`; after the freeze, A3 implements persistence (group G2B), A1 builds the phrases and history UI against protocols only (group G2C), and A4 builds deterministic in-memory fakes, fixtures, unit/integration tests, and E2E-02/E2E-02b against the same contracts (group G2D). A0 owns project wiring, merges, CI, and the version gate (group G2A).

## V2-T01 — Freeze V2 repository contracts

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V1-T12
- **Requirements:** NFR-043, NFR-044
- **Parallel group:** G2A
- **Deliverables:** Frozen protocols in `Vocalis/Core/Contracts/`: `PhraseRepository` (list, search, add, edit, favorite/unfavorite, delete, undoable delete), `HistoryRepository` (append, list, delete, clear, disabled-mode behavior), `SettingsRepository` (history-enabled flag, profile basics read/write); value types `PhraseItem`, `HistoryEntry`, `AppSettings`, `ProfileBasics` with no SwiftData/SQLite exposure; schema version metadata type `DataSchemaVersion`; contract review note and agent notification.
- **Acceptance:** UI and tests can compile against protocols only; no concrete persistence, MLX, CoreML, or AVAudio types leak into contracts; A1/A3/A4 notified of freeze; protocol changes thereafter require A0 review.
- **Tests:** A4 contract conformance checklist; compile check that a pure-protocol fake satisfies all three repositories.

## V2-T02 — Project wiring, merge order, and CI updates for V2

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V2-T01
- **Requirements:** NFR-044
- **Parallel group:** G2A
- **Deliverables:** Xcode project updates for new A3-owned groups (`Vocalis/Persistence/**`, `Vocalis/Resources/SeedData/**`) and A1 feature groups; environment injection of repositories into `AppEnvironment`; merge order plan (contracts → A3 persistence → A1 UI → A4 tests); CI job runs full unit + UI suites on iPad simulator; branch/worktree assignments per agent.
- **Acceptance:** All agents can build their branches against frozen contracts; CI green after each merge; no agent edits `project.pbxproj` directly.
- **Tests:** CI full-suite run on simulator; merge-order dry run on a throwaway branch.

## V2-T03 — SwiftData/SQLite schema with versioned migrations

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V2-T01
- **Requirements:** NFR-046, NFR-014
- **Parallel group:** G2B
- **Deliverables:** `Vocalis/Persistence/` schema for phrase bank, history entries, settings, and profile basics; `DataSchemaVersion` metadata stored in the store; forward-only migration pipeline with per-step migration handlers; migration failure path that refuses silent data loss and surfaces a recoverable error; store configuration compatible with test-mode in-memory stores.
- **Acceptance:** Fresh install creates schema at current version; simulated older-version stores migrate deterministically; force-quit during migration leaves store consistent (atomic cutover); no unversioned writes.
- **Tests:** Unit tests: v1→current migration, fresh-install version stamp, corrupt-store rejection, migration idempotency; integration test: force-quit simulation mid-migration (A4 fixtures).

## V2-T04 — Repository implementations with atomic writes

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V2-T03
- **Requirements:** FR-047, FR-048, FR-064, FR-065, FR-069, NFR-014, NFR-044
- **Parallel group:** G2B
- **Deliverables:** `PhraseRepository`, `HistoryRepository`, `SettingsRepository` concrete implementations over the schema; atomic write semantics for all mutations; text search over phrases and history; favorite toggling; single-entry history delete and clear; undo support for phrase deletion (session-scoped undo via repository capability); save-utterance-as-phrase capability exposed for later wiring; error types for validation (empty text rejected).
- **Acceptance:** All contract operations behave per frozen protocols; no partial writes on failure; search returns local matches quickly; empty/invalid input rejected with typed errors.
- **Tests:** Unit tests per repository (CRUD, search, favorites, undo, validation, atomicity); integration test with force-quit between write and commit (A4).

## V2-T05 — Seed phrase bank with English and pt-BR starter phrases

- **Owner:** A3
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V2-T03
- **Requirements:** FR-047, FR-048
- **Parallel group:** G2B
- **Deliverables:** `Vocalis/Resources/SeedData/` seed bundle with curated English starter phrases and Brazilian Portuguese (pt-BR) starter phrases seeded as first-class content (not an afterthought); seed runner that populates on first launch only, is idempotent, and never overwrites user edits; language tags on seeded phrases; a few seeded favorites.
- **Acceptance:** Fresh install shows both English and pt-BR starter phrases; re-launch does not duplicate seeds; user-modified/deleted seed phrases stay modified/deleted.
- **Tests:** Unit tests: seed idempotency, language tag correctness, no seed overwrite of user data; A4 fixture listing expected seed counts per language.

## V2-T06 — History persistence foundation and history-disable mode

- **Owner:** A3
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V2-T04
- **Requirements:** FR-063, FR-064, FR-065, FR-066, FR-067, NFR-014
- **Parallel group:** G2B
- **Deliverables:** History entry write/read/delete paths via `HistoryRepository`; history-enabled setting persisted through `SettingsRepository`; disabled mode persists no utterance text anywhere (entries either not written or stored content-free per contract); save-as-phrase repository capability ready for later UI wiring; retention of last N entries per contract.
- **Acceptance:** Entries persist across relaunch; individual delete works; disabled mode leaves no utterance text in store or logs; re-enabling history starts clean with no phantom entries.
- **Tests:** Unit tests: write/read/delete, disabled-mode no-text guarantee (store inspection), setting persistence across relaunch; integration test: toggle disable with existing entries (A4).

## V2-T07 — App data protection baseline and no-network guardrails

- **Owner:** A3
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V2-T03
- **Requirements:** NFR-021, NFR-023, NFR-025, NFR-030
- **Parallel group:** G2B
- **Deliverables:** File protection class set on the store and all app-written files; documented Keychain/Secure Enclave limitations note; logging rules enforced so no phrase text, history text, or profile data appears in system logs; deletion completeness groundwork (delete history/phrase data removes database rows and derived files); static no-network verification checklist (no URLSession usage, no outbound entitlements needed for V2).
- **Acceptance:** Store files carry the chosen protection class; log audit shows zero content; delete operations leave no orphaned rows/files; app runs fully with network unavailable.
- **Tests:** Unit tests: file protection attributes, deletion completeness; A4 network audit (airplane-mode run + log capture) in V2-T11.

## V2-T08 — Phrases UI: list, search, add, edit, favorite, delete, undo

- **Owner:** A1
- **Priority:** P0
- **Size:** L
- **Status:** Todo
- **Depends on:** V2-T01
- **Requirements:** FR-047, FR-048, FR-068, FR-069, FR-091, FR-092, FR-099, NFR-030, NFR-036, NFR-054
- **Parallel group:** G2C
- **Deliverables:** `Vocalis/Features/` phrases screen: list with favorites section, text search, add, edit, favorite/unfavorite, delete with confirmation, and undo (session-scoped) via snackbar/announcement; empty state and no-search-results state; view models depending only on `PhraseRepository` protocol; accessibility identifiers for E2E; VoiceOver labels/hints/roles and logical focus order; touch targets >= 44x44 pt with primary actions >= 56 pt; user-authored text never silently altered (edits shown as authored); externalized strings (en + pt-BR).
- **Acceptance:** All CRUD flows operable with VoiceOver and keyboard/Switch focus; empty and no-results states render; undo restores a deleted phrase; no concrete persistence types referenced in `Features/`.
- **Tests:** A4 UI/E2E coverage in V2-T11; A1 accessibility audit checklist; unit tests on view models with fake repository (A4 fakes).

## V2-T09 — Minimal history UI and history-disable setting

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V2-T01
- **Requirements:** FR-063, FR-064, FR-065, FR-066, FR-091, FR-092, NFR-030, NFR-036
- **Parallel group:** G2C
- **Deliverables:** Minimal history screen: time-ordered recent utterances, local text search, single-entry delete with confirmation, empty state, and disabled-mode state explaining that no text is stored; settings toggle for history storage with plain-language explanation; view models over `HistoryRepository`/`SettingsRepository` protocols; accessibility identifiers, labels, and large targets; externalized strings (en + pt-BR).
- **Acceptance:** History reads/deletes work against any contract-conforming repository; disabled mode shows the no-storage state and persists across relaunch; VoiceOver can navigate, search, and delete entries.
- **Tests:** A4 E2E-02b coverage in V2-T11; A1 accessibility checklist; view-model unit tests with fakes (A4).

## V2-T10 — Deterministic fakes, fixtures, and repository/migration test suites

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V2-T01
- **Requirements:** NFR-044, NFR-046, NFR-014
- **Parallel group:** G2D
- **Deliverables:** `VocalisTestSupport/` in-memory deterministic `PhraseRepository`, `HistoryRepository`, `SettingsRepository` fakes (scriptable delays, error injection); `TestFixtures/` seed phrase lists (en + pt-BR), old-schema store fixtures for migration tests, force-quit simulation helper; unit/integration test suites covering repository CRUD, search, favorites, undo, validation, atomic writes, migrations, seed idempotency, and disabled-history no-text guarantee.
- **Acceptance:** Fakes conform exactly to frozen contracts; all suites run deterministically in CI on simulator; no flaky timing dependencies.
- **Tests:** Full unit/integration suites in CI; skipped or disabled tests do not count as passing and are reported as failures in the gate.

## V2-T11 — E2E-02, E2E-02b, and offline/no-network verification

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V2-T08, V2-T09, V2-T10
- **Requirements:** FR-047, FR-048, FR-064, FR-065, FR-066, FR-068, FR-069, NFR-023, NFR-030
- **Parallel group:** G2D
- **Deliverables:** `VocalisUITests/` E2E-02: add/edit/favorite/delete a phrase, verify undo, verify data survives app relaunch; E2E-02b: history store/read/delete plus history-off mode showing no persisted text; offline check script: full E2E run with network disabled (airplane-mode simulator/device) proving no network is required; log capture audit asserting no phrase/history content in logs; accessibility smoke assertions (labels, target sizes) embedded in E2E flows.
- **Acceptance:** E2E-02 and E2E-02b pass on the headless iPad simulator; offline run passes identically (physical-iPad repeat is human gate H4); log audit clean; no skipped/disabled E2E tests counted as passing.
- **Tests:** E2E-02, E2E-02b, offline/no-network run, log-content audit, accessibility assertions; all V0–V1 E2E still green.

## V2-T12 — V2 integration, device gate, and `v0.2.0-data` tag

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V2-T01, V2-T02, V2-T03, V2-T04, V2-T05, V2-T06, V2-T07, V2-T08, V2-T09, V2-T10, V2-T11
- **Requirements:** NFR-014, NFR-021, NFR-023, NFR-025, NFR-044, NFR-046
- **Parallel group:** G2A
- **Deliverables:** Final merge of all V2 branches in dependency order; full CI run; signed development build on physical iPad M1/M2 running E2E-02/E2E-02b and the offline check (Lane B/C device gate for this version); gate report: all V0–V2 E2E passing continuously in CI, zero open P0 defects, no regressions versus V0–V1 suites, log audit clean (no content in logs), no network calls; tag `v0.2.0-data`.
- **Acceptance:** CI green across all V0–V2 unit, integration, and E2E suites with no skipped/disabled tests counted as passing; physical-iPad gate evidence recorded; tag created only after gate passes. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** Full V0–V2 suite in CI; E2E-02, E2E-02b on physical iPad; offline/no-network verification; log-content audit; manual device checklist.
