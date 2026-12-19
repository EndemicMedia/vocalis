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
- **Deliverables:** Xcode project/app target; SwiftUI app entry; bundle ID placeholder; iPad-only device family; deployment target iPadOS 18+ (confirm OQ-001); placeholder launch screen; app icon placeholder.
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
- **Deliverables:** XCTest unit target; XCUITest target; shared scheme/test plan; test support folder.
- **Acceptance:** Empty test targets run; one placeholder unit test and one launch UI test pass.
- **Tests:** `xcodebuild test` on simulator.

## V0-T03 — Add CI build and smoke workflow

- **Owner:** A0
- **Priority:** P0
- **Size:** S
- **Status:** Todo
- **Depends on:** V0-T02
- **Requirements:** NFR-044
- **Parallel group:** G0
- **Deliverables:** CI workflow: checkout, select Xcode, build, run unit tests, run UI smoke on iPad simulator; artifact test logs.
- **Acceptance:** CI passes on clean branch; failure produces readable logs.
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
- **Deliverables:** `.gitignore`; no analytics SDK; no outbound network entitlement beyond future model download design note; base logging rules; README for app build.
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
- **Deliverables:** Signed development build on physical iPad M1/M2; E2E-00 pass evidence; tag `v0.0.0-empty`.
- **Acceptance:** App launches on physical iPad; CI green; tag created.
- **Tests:** E2E-00; manual device launch checklist.
