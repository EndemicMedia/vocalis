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

The placeholder screen shows the `Vocalis` title with accessibility
identifiers `vocalis.placeholder.root` and `vocalis.placeholder.title`.

## Project layout

```
ios/
  Brewfile            pinned Homebrew tools
  project.yml         XcodeGen spec (A0-owned)
  scripts/            toolchain checks
  Vocalis/
    App/              thin SwiftUI app entry (VocalisApp, ContentView, VocalisView)
    Resources/        Info.plist, asset catalog (placeholder app icon, colors)
```

Sources are folder-based: add Swift files under `ios/Vocalis/` and regenerate
the project. `ios/Vocalis.xcodeproj` and `ios/build/` are gitignored.

## Placeholders and signing

- Bundle identifier: `com.vocalis.app` (placeholder; final ID is human gate H7).
- Device family: iPad only (`TARGETED_DEVICE_FAMILY = 2`).
- Deployment target: iPadOS 18.0, Swift 6 language mode with strict
  concurrency complete.
- App icon and launch screen are placeholders.
- Device signing is not configured in the repository (no team ID). Physical
  iPad builds and provisioning are human gate H1; automated verification uses
  `CODE_SIGNING_ALLOWED=NO`.
- The app target makes no network calls and includes no analytics.
