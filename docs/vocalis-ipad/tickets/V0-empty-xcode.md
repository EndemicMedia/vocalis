# V0 — Empty Xcode App Tickets

Goal: buildable native iPad app skeleton with test targets and CI. A0 only; no parallel feature agents.

## V0-T01 — Create SwiftUI iPad app target

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** —
- **Requirements:** NFR-040, NFR-041
- **Parallel group:** G0
- **Deliverables:** `ios/Brewfile` pinning `xcodegen` and `xcbeautify` and tool install; `ios/project.yml` (XcodeGen, folder-based sources) generating a gitignored `ios/Vocalis.xcodeproj`; SwiftUI app entry; bundle ID placeholder; iPad-only device family; deployment target iPadOS 18+ (confirm OQ-001); placeholder launch screen; app icon placeholder.
- **Acceptance:** Builds for simulator and generic iPadOS device; launches to placeholder `Vocalis` view.
- **Tests:** Build command; E2E-00 launch smoke.

## V0-T02 — Add unit and UI test targets

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V0-T01
- **Requirements:** NFR-044
- **Parallel group:** G0
- **Deliverables:** `ios/Packages/VocalisKit/Package.swift` with all target stubs from `13-repo-and-toolchain.md` (platforms iOS 18 and macOS 15, Swift 6 mode) and per-target test targets; hosted XCTest unit target `VocalisTests` and XCUITest target `VocalisUITests` in `project.yml`; shared scheme/test plan; `.swift-format` config.
- **Acceptance:** `swift test` passes on the Mac host with no simulator; empty test targets run; one placeholder unit test and one launch UI test pass headless.
- **Tests:** `xcodebuild test` on simulator.

## V0-T03 — Add CI build and smoke workflow

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V0-T02
- **Requirements:** NFR-044
- **Parallel group:** G0
- **Deliverables:** `scripts/ci/verify.sh` (levels L0 to L5 from `13-repo-and-toolchain.md`), `scripts/ci/sim-setup.sh` (creates and boots a dedicated headless iPad simulator by UDID), `scripts/ci/run-e2e.sh` (build-for-testing, test-without-building, `.xcresult` summary), `scripts/ci/check-ownership.sh`, `scripts/models/fetch.sh` skeleton; `.github/workflows/ios.yml` mirroring L0, L1, L3, L4 with `.xcresult` artifact upload; `scripts/swarm/tickets.py validate` wired into L0.
- **Acceptance:** `verify.sh L0 L1 L3 L4` passes locally on a clean checkout with no manual simulator step; mirror workflow passes or is recorded as informational; failure produces readable logs.
- **Tests:** CI dry run; intentional failing test check in branch.

## V0-T04 — Add app entry and environment stub

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V0-T01
- **Requirements:** NFR-043, NFR-044
- **Parallel group:** G0
- **Deliverables:** `AppEnvironment` injection seam; placeholder service protocols folder; launch arguments for test mode.
- **Acceptance:** UI can receive test environment without real models/network; no force unwraps in entry path.
- **Tests:** Unit test environment creation; UI launch with test flag.

## V0-T05 — Add project hygiene and offline-safe defaults

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V0-T01
- **Requirements:** NFR-020, NFR-023
- **Parallel group:** G0
- **Deliverables:** `.gitignore` entries for `ios/*.xcodeproj`, `build/`, and model caches; no analytics SDK; no outbound network entitlement beyond future model download design note; base logging rules; README for app build.
- **Acceptance:** Fresh clone builds; no third-party tracking dependency; no network call at launch.
- **Tests:** Dependency review; network launch check.

## V0-T06 — Device build smoke and V0 gate

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V0-T01, V0-T02, V0-T03, V0-T04, V0-T05
- **Requirements:** NFR-040
- **Parallel group:** G0
- **Deliverables:** Automated gate evidence (L0 to L4, E2E-00 on headless iPad simulator) under `docs/vocalis-ipad/evidence/V0-T06.md`; tag `v0.0.0-empty` when automated gates pass; signed development build on physical iPad M1/M2 recorded as human gate H1 (`14-human-gates.md`) and left `Done-Pending-Human`.
- **Acceptance:** E2E-00 passes headless; verify levels green; tag created; device launch recorded as pending human item H1. Device-lane items (Lane B2, Lane C) are human gates (`../14-human-gates.md`): record them in the human queue and set `Done-Pending-Human`; all automated levels, including Lane B1, must pass.
- **Tests:** E2E-00; manual device launch checklist.
