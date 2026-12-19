# V1 — App Shell and Navigation Tickets

Goal: stable UI shell with top-level navigation (Communicate, Phrases, History, Personalize placeholder, Settings), design tokens, accessibility identifiers, environment injection seam, and E2E-00/E2E-01 passing in CI, tagged `v0.1.0-shell`.

Parallel execution: A0 freezes shell contracts and environment seam first (G1A). After contracts freeze, A1 builds the design system, navigation, and placeholder screens (G1B) while A4 builds test fixtures and E2E tests (G1C) in parallel. Max 2 code writers (A0, A1) + A4 QA. No A2/A3 production work in V1.

## V1-T01 — Freeze V1 shell contracts and navigation destinations

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V0-T04
- **Requirements:** NFR-043, NFR-044
- **Parallel group:** G1A
- **Deliverables:** Frozen contracts in `Vocalis/Core/Contracts/`: `AppDestination` enum (communicate, phrases, history, personalize, settings), `ShellViewModel` protocol, `StatusPresenter` protocol for shell status/error display; documented contract freeze note to A1/A4.
- **Acceptance:** Contracts compile, reviewed, and announced frozen; A1 and A4 can start parallel work against them without further A0 changes; no UI dependency on concrete service types.
- **Tests:** Unit tests for `AppDestination` cases and `ShellViewModel` default behavior using fakes.

## V1-T02 — App environment injection seam and test-mode composition

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V1-T01
- **Requirements:** NFR-043, NFR-044
- **Parallel group:** G1A
- **Deliverables:** `AppEnvironment` struct injected at app entry via SwiftUI environment; default production environment with placeholder services; test environment selected via launch argument (`--vocalis-test-mode`); no force unwraps in entry path; environment values readable by shell views only through protocols.
- **Acceptance:** App launches with default environment; UI tests can inject test doubles via launch arguments; no real model/network/persistence dependencies required at launch.
- **Tests:** Unit test environment creation (default and test mode); UI launch with test flag (A4 verifies in E2E-00).

## V1-T03 — Adaptive iPad shell root and navigation container

- **Owner:** A0
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V1-T01
- **Requirements:** NFR-040, NFR-041
- **Parallel group:** G1A
- **Deliverables:** Root `VocalisShellView` in `Vocalis/App/` hosting navigation container; supports portrait/landscape and Stage Manager window resize where supported; selection state driven by `AppDestination`; tab/sidebar layout adapts to size class without code paths in A1-owned files.
- **Acceptance:** Shell renders in portrait, landscape, and resized Stage Manager windows without layout breakage; destination switching is state-driven and testable; A1 destination views plug in without editing A0 files.
- **Tests:** A4 orientation/resize smoke (E2E-01 extension); unit test destination selection state.

## V1-T04 — Design tokens: typography, spacing, semantic colors

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V1-T01
- **Requirements:** NFR-030, NFR-033, NFR-036
- **Parallel group:** G1B
- **Deliverables:** `Vocalis/DesignSystem/` tokens: type scale (Dynamic Type compatible via relative styles), spacing scale, corner radii, semantic color palette (primary, secondary, status/success/warning/error, surface, background) defined with light/dark and high-contrast variants; token documentation note for future agents.
- **Acceptance:** All shell UI uses tokens only (no hardcoded values); colors carry text/icon accompaniment in usage (never color alone); tokens compile and are previewable.
- **Tests:** A4 contrast audit of token pairs; preview verification at Dynamic Type accessibility sizes.

## V1-T05 — Localized strings scaffolding for shell UI

- **Owner:** A1
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V1-T01
- **Requirements:** NFR-042
- **Parallel group:** G1B
- **Deliverables:** `Localizable.strings` (en base) with keys for tab titles, screen titles, placeholder texts, status/error strings plus pt-BR MVP translations; string catalog or strings file wired into shell views; no hardcoded user-facing strings in A1 shell code; locale-ready key structure for es/de/it (post-MVP P1, not stubbed in MVP).
- **Acceptance:** All V1 shell strings resolve from resources in en and pt-BR; missing-translation does not crash; adding a locale requires no code change.
- **Tests:** Unit test that all shell string keys resolve in en and pt-BR; A4 spot check for hardcoded strings.

## V1-T06 — Top-level navigation UI with accessibility identifiers

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V1-T01, V1-T04, V1-T05
- **Requirements:** FR-091, FR-092, NFR-030, NFR-033
- **Parallel group:** G1B
- **Deliverables:** Tab/sidebar navigation for Communicate, Phrases, History, Personalize (placeholder for V5), Settings in `Vocalis/Features/`; stable accessibility identifiers for each tab and root screen (e.g., `tab-communicate`, `screen-communicate`); accessible labels/roles/hints on all navigation controls; touch targets >= 44 pt.
- **Acceptance:** Every destination reachable via navigation; identifiers stable and documented for A4; VoiceOver can read and activate all tabs; no truncation at large Dynamic Type sizes.
- **Tests:** A4 navigation E2E (E2E-01) and accessibility smoke use these identifiers.

## V1-T07 — Placeholder screens for all destinations

- **Owner:** A1
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V1-T06
- **Requirements:** NFR-033, NFR-041
- **Parallel group:** G1B
- **Deliverables:** Placeholder views for Communicate, Phrases, History, Personalize, Settings in `Vocalis/Features/<Feature>/`; each shows localized title and "coming in a future version" body text; consistent layout using design tokens; adaptive to orientation and window resize.
- **Acceptance:** Each destination renders a distinct, localized, accessible placeholder; no blank screens; layout valid in portrait/landscape/Stage Manager.
- **Tests:** A4 E2E-01 verifies each screen appears and returns; placeholder content check.

## V1-T08 — Basic error/status component

- **Owner:** A1
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V1-T04, V1-T05
- **Requirements:** FR-091, FR-096, NFR-033, NFR-034, NFR-036
- **Parallel group:** G1B
- **Deliverables:** `StatusBanner` component in `Vocalis/DesignSystem/` with states: info, success, warning, error; each state uses icon + text (never color alone); respects Reduce Motion (no essential animation); accessible label and role; dismiss/retry action support; wired to `StatusPresenter` contract for shell-level display.
- **Acceptance:** Component renders all four states with correct semantics; VoiceOver announces state changes; Reduce Motion removes non-essential animation; usable from shell without concrete service dependencies.
- **Tests:** Unit tests for state mapping and dismiss/retry callbacks; A4 accessibility smoke includes a status banner check.

## V1-T09 — Test fixtures, fakes, and test support for shell

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V1-T01, V1-T02
- **Requirements:** NFR-044
- **Parallel group:** G1C
- **Deliverables:** In `VocalisTestSupport/` and `TestFixtures/`: fake `ShellViewModel`, fake `StatusPresenter`, launch-argument helpers for test mode, accessibility identifier constants shared with UI tests; no production code changes.
- **Acceptance:** Fakes conform to frozen contracts; UI tests launch app in test mode deterministically; fixtures documented for V2+ reuse.
- **Tests:** Unit tests confirm fakes satisfy contract behaviors used by shell.

## V1-T10 — E2E-00 launch and E2E-01 navigation tests

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V1-T03, V1-T06, V1-T07, V1-T09
- **Requirements:** NFR-007, NFR-044, NFR-047
- **Parallel group:** G1C
- **Deliverables:** XCUITest flows in `VocalisUITests/`: E2E-00 (cold launch to shell within NFR-007 budget on simulator), E2E-01 (navigate to every top-level screen and return to Communicate); landscape/portrait smoke (rotate mid-flow, verify layout and navigation still function); scripts in `scripts/e2e/` to run the suite.
- **Acceptance:** E2E-00 and E2E-01 pass on iPad simulator; orientation smoke passes; no skipped or disabled E2E tests count toward the gate; failures reported with test IDs and logs.
- **Tests:** E2E-00, E2E-01, orientation smoke; CI run of full UI test plan.

## V1-T11 — Accessibility smoke tests and CI integration for V1

- **Owner:** A4
- **Priority:** P0
- **Size:** M
- **Status:** Todo
- **Depends on:** V1-T06, V1-T08, V1-T10
- **Requirements:** FR-091, FR-092, FR-093, FR-094, FR-095, NFR-030, NFR-047
- **Parallel group:** G1C
- **Deliverables:** XCUITest accessibility smoke: VoiceOver-label presence on tabs and root screens, Dynamic Type largest-size layout check on shell, focus traversal of navigation, Reduce Motion launch check; CI workflow update (with A0 review) to run unit + UI + accessibility suites on iPad simulator per V1; test report artifacts.
- **Acceptance:** Accessibility smoke passes in CI; failures block the V1 gate; skipped tests do not count as passing; CI artifacts include readable logs.
- **Tests:** Accessibility smoke suite; CI dry run on feature branch.

## V1-T12 — V1 gate: verification, regression check, and tag `v0.1.0-shell`

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V0-T06, V1-T01, V1-T02, V1-T03, V1-T04, V1-T05, V1-T06, V1-T07, V1-T08, V1-T09, V1-T10, V1-T11
- **Requirements:** NFR-040, NFR-041, NFR-044, NFR-047
- **Parallel group:** G1A
- **Deliverables:** Final merge of A1 and A4 branches in dependency order; full CI run; verification that V0 tag `v0.0.0-empty` exists; UI-thread warning check (zero main-thread hangs/warnings in test logs); tag `v0.1.0-shell`; gate report linking E2E-00/E2E-01 evidence.
- **Acceptance:** All V0–V1 E2E pass on iPad simulator CI with no skipped/disabled tests; no UI-thread warnings; no regressions in V0 tests; tag `v0.1.0-shell` created on green CI.
- **Tests:** Full CI suite (unit + UI + accessibility); E2E-00 and E2E-01 green; orientation smoke green.
