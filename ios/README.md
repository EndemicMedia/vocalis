# Vocalis iPad App

Native SwiftUI iPad app for Vocalis. The Xcode project is generated from
`ios/project.yml` by [XcodeGen](https://github.com/yonaskolb/XcodeGen); the
generated `ios/Vocalis.xcodeproj` is gitignored and must not be committed.

## Toolchain

Versions are pinned in `ios/Brewfile` and checked by
`ios/scripts/check-toolchain.sh`.

- macOS with Xcode 27.3 and the iOS 27.3 SDK (deployment target: iPadOS 18.0); simulator runtime iOS 26.4
- `xcodegen` 2.49.1
- `xcbeautify` 3.2.1

Install or verify the tools:

```sh
brew bundle --file ios/Brewfile
brew pin xcodegen xcbeautify
ios/scripts/check-toolchain.sh
```

Homebrew Bundle has no version constraints for formulae, so `brew pin` plus
`check-toolchain.sh` enforce the versions recorded in the Brewfile.

## Generate and build

Run from the repository root.

```sh
# Generate ios/Vocalis.xcodeproj from ios/project.yml
xcodegen generate --spec ios/project.yml

# Build for a generic iPad simulator (no signing required)
xcodebuild build \
  -project ios/Vocalis.xcodeproj \
  -scheme Vocalis \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath ios/build/dd \
  | xcbeautify

# Build for a generic iPadOS device (unsigned; signing is human gate H1)
xcodebuild build \
  -project ios/Vocalis.xcodeproj \
  -scheme Vocalis \
  -destination 'generic/platform=iOS' \
  -derivedDataPath ios/build/dd-device \
  CODE_SIGNING_ALLOWED=NO \
  | xcbeautify
```

Before a release build, `bash scripts/ci/release-audit.sh` builds Release for the
simulator and checks that no test support shipped and that the privacy manifest did.

## Run on an iPad simulator

The simulator does not need Simulator.app open. Create a dedicated device once
and boot it headless:

```sh
UDID=$(xcrun simctl create "Vocalis CI iPad" \
  "com.apple.CoreSimulator.SimDeviceType.iPad-Pro-11-inch-M4-16GB" \
  com.apple.CoreSimulator.SimRuntime.iOS-26-4)
xcrun simctl bootstatus "$UDID" -b
xcrun simctl install "$UDID" \
  ios/build/dd/Build/Products/Debug-iphonesimulator/Vocalis.app
xcrun simctl launch "$UDID" com.vocalis.app
```

Pin the full simulator device type identifier: the short name
`iPad Pro 11-inch (M4)` resolves to the 8 GB model, not the 16 GB model.

The shell shows five destinations with identifiers `tab-<destination>` and
`screen-<destination>`. The temporary V0 markers `vocalis.placeholder.root`,
`vocalis.placeholder.title` and `vocalis.placeholder.testMode` remain until
E2E-00 moves to the shell identifiers.

## Project layout

```
ios/
  Brewfile            pinned Homebrew tools
  project.yml         XcodeGen spec (A0-owned)
  scripts/            toolchain checks
  Vocalis/
    App/              thin SwiftUI app entry (VocalisApp, ContentView, Logging)
    App/Shell/        A0 shell container (VocalisShellView, models, identifiers)
    Resources/        Info.plist, asset catalog (placeholder app icon, colors)
  VocalisTests/       hosted unit tests
  VocalisUITests/     XCUITest E2E and accessibility suites
  TestPlans/          shared test plan
  Packages/VocalisKit/
                      local Swift package with all feature code
```

Sources are folder-based: add Swift files under `ios/Vocalis/` and regenerate
the project. `ios/Vocalis.xcodeproj` and `ios/build/` are gitignored, as are
SwiftPM `.build/`, `xcuserdata/`, `*.xcresult` bundles and model weights or
caches (`*.safetensors`, `*.gguf`, `*.mlmodel`, `*.mlmodelc`, `*.mlpackage`,
`vocalis-models/`). Only small test fixtures under `TestFixtures/` may be model
files.

## Placeholders and signing

- Bundle identifier: `com.vocalis.app` (placeholder; final ID is human gate H7).
- Device family: iPad only (`TARGETED_DEVICE_FAMILY = 2`).
- Deployment target: iPadOS 18.0, Swift 6 language mode with strict
  concurrency complete.
- App icon and launch screen are placeholders.
- Device signing is not configured in the repository (no team ID). Physical
  iPad builds and provisioning are human gate H1; automated verification uses
  `CODE_SIGNING_ALLOWED=NO`.
- The app target makes no network calls and includes no analytics (see
  [Privacy defaults](#privacy-defaults)).

## Privacy defaults

Design note for NFR-020, NFR-023 and NFR-027. The full threat model and
outbound allowlist are in `docs/vocalis-ipad/05-data-privacy-security.md`.

### Network

- The app makes no network calls. App code does not use `URLSession`,
  `Network.framework`, sockets or WebKit, and launch makes no requests.
- The app target has no `.entitlements` file and no capabilities (no push,
  iCloud, associated domains or background modes). iOS needs no entitlement
  for outbound connections, so this boundary is enforced by code review and
  checks, not by the sandbox.
- App Transport Security stays at its default (HTTPS only). `Info.plist` has
  no `NSAppTransportSecurity`, `NSLocalNetworkUsageDescription`,
  `NSBonjourServices` or `NSUserTrackingUsageDescription` key.
- The only planned exception is model download (V7, `VocalisModelManager`).
  It runs only on user request, over HTTPS, to catalog `sourceURL`s on an
  allowlist, with checksum and metadata validation (NFR-024). It downloads
  model artifacts only and never uploads user content.
- Any new endpoint, entitlement, capability or ATS key is an A0 change to
  `project.yml` or `Info.plist`. It must be reviewed against this note and
  `05-data-privacy-security.md`.
- Build and test tooling (Homebrew, SwiftPM resolution,
  `scripts/models/fetch.sh`) may use the network. The app and its tests may
  not.

### Analytics and dependencies

- No analytics, tracking, advertising or crash-reporting SDK (NFR-027), and
  no IDFA or App Tracking Transparency use.
- The app target has no third-party dependencies. Future dependencies are
  limited to MLX Swift and what V4/V6 tickets require, and only A0 adds them.

### Logging

- Log through `Log` in `ios/Vocalis/App/Logging.swift`, which wraps
  `os.Logger` with one subsystem (the bundle identifier) and fixed categories.
- Never log user content: audio, transcripts, typed fragments, candidates,
  phrases, history, profile data, vocabulary, context presets or user-chosen
  file names. This holds even with `privacy: .private`.
- Log content-free facts only: event names, states, durations, counts, error
  codes, model IDs and versions. Mark a value `privacy: .public` only when it
  is one of these. Log an error code, never an `Error` or its description.
- No `print`, `debugPrint`, `dump` or `NSLog` in app code.
- Stream app logs from a simulator:

  ```sh
  xcrun simctl spawn booted log stream --level debug \
    --predicate 'subsystem == "com.vocalis.app"'
  ```
