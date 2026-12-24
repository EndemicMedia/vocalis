# 13 — Repo Layout, Toolchain, and Autonomous Test Strategy

Goal: an agent swarm can build and verify the app end to end with shell commands only. No human starts a simulator, opens Xcode, or clicks through screens.

## 1. Verified Environment (this Mac)

| Item | Value |
|---|---|
| macOS / arch | 27.3, arm64 (Apple Silicon) |
| Xcode | 27.3 (27C47); always the Xcode that matches the macOS major version |
| Swift | 6.4.4 (Xcode 27.3 toolchain) |
| Simulator runtimes | iOS 18.0 and 26.4.1 installed (26.5 runtime belongs to the old Xcode). CI uses iOS 26.4.1 on the 16GB iPad Pro 11-inch (M4) device type; `simctl create` makes devices. |
| iPad device types | iPad Pro 11-inch / 13-inch (M4, M5) |
| Tools present | `swift-format`, `brew`, `gh` (authenticated); `xcodegen` 2.49.1 and `xcbeautify` 3.2.1 installed and pinned (V0-T01) |
| Toolchain rule | Xcode must not be older than the macOS major version: Xcode 26.6 cannot start `DTServiceHub` on macOS 27.3 (AMFI entitlement version), which hangs every simulator test. |

## 2. Project Generation Decision

**Decision: XcodeGen for a thin app project, plus one local Swift package (`VocalisKit`) holding almost all code.** `.xcodeproj` is generated and gitignored.

### Options compared

| Option | Pros | Cons | Verdict |
|---|---|---|---|
| Hand-edited `.xcodeproj` | Nothing to install | `project.pbxproj` merge conflicts across parallel agents; the old plan forced every file add through A0 | Rejected |
| SwiftPM only, no app project | Apple's own tool; `swift build` and `swift test` run headless in seconds; no manifest edit when adding files | Cannot produce the iPad app bundle with Info.plist, entitlements, and the XCUITest target by itself | Use for all code, not for the app shell |
| Tuist | Swift manifests, dependency graph, module cache, selective testing | Its own sources say gains start at roughly 30 to 100+ modules and 20+ engineers; wants an owner for the tooling; weekly releases; cache and selective testing need its service for full value; heavier to learn | Rejected for MVP size |
| XcodeGen | Single YAML spec; MIT; no account or server; folder-based sources so agents add files without touching the project; deterministic regeneration; easy exit by committing the generated project | YAML has no loops; no cache; community maintained | **Chosen** |

Rationale: the swarm's main failure mode is concurrent edits to shared project config. XcodeGen removes that, and a local package puts most logic where `swift test` can run it on the Mac with no simulator at all. Revisit Tuist only if the package exceeds about 30 targets or CI exceeds 20 minutes.

Sources reviewed: Tuist's SPM and XcodeGen comparison pages, and 2026 write-ups on module and tool selection and headless `xcodebuild` on CI.

## 3. Repo Layout

The website stays at the repo root exactly as `AGENTS.md` describes. All iOS work lives under `ios/`.

```
vocalis/
├── index.html, translations.js, tests/      # existing static site (untouched)
├── docs/vocalis-ipad/                       # plan, tickets, evidence
├── scripts/swarm/                           # ticket tooling (tickets.py)
├── scripts/ci/                              # verify.sh, run-e2e.sh, sim-setup.sh, check-ownership.sh, ownership.json (A0)
├── scripts/e2e/                             # E2E and device gate scripts, report generators (A4)
├── scripts/models/                          # fetch.sh, manifest checksum tools
├── ios/
│   ├── project.yml                          # XcodeGen spec (A0 only)
│   ├── Brewfile                             # pinned tools
│   ├── Vocalis/                             # thin app target (App/, Resources/)
│   ├── VocalisUITests/                      # XCUITest E2E (A4)
│   ├── VocalisTests/                        # hosted unit tests (A4 + owners)
│   └── Packages/VocalisKit/
│       ├── Package.swift                    # A0 only
│       ├── Sources/
│       │   ├── VocalisContracts/            # protocols and value types (A0)
│       │   ├── VocalisDesignSystem/         # tokens, components (A1)
│       │   ├── VocalisFeatures/             # SwiftUI screens and view models (A1)
│       │   ├── VocalisPersistence/          # SwiftData, repositories, seed (A3)
│       │   ├── VocalisModelManager/         # catalog, download, verify (A3)
│       │   ├── VocalisSecurity/             # lock, protection, diagnostics (A3)
│       │   ├── VocalisExportImport/         # bundles (A3)
│       │   ├── VocalisAI/                   # LLM, prompts, guardrails (A2)
│       │   ├── VocalisSpeech/               # capture, VAD, STT router (A2)
│       │   ├── VocalisTTS/                  # TTS adapter (A2)
│       │   └── VocalisTestSupport/          # fakes, fixtures loaders (A4)
│       └── Tests/<TargetName>Tests/         # per-target unit tests
└── TestFixtures/                            # audio, golden sets, model fixtures (A4)
```

### Path mapping from ticket text

Tickets and `10-agent-execution-plan.md` use short paths. Read them as follows:

| Ticket path | Real path under `ios/` |
|---|---|
| `Vocalis/App/**` | `Vocalis/App/**` |
| `Vocalis/Core/Contracts/**` | `Packages/VocalisKit/Sources/VocalisContracts/**` |
| `Vocalis/DesignSystem/**`, `Vocalis/Accessibility/**` | `Packages/VocalisKit/Sources/VocalisDesignSystem/**` (accessibility helpers under `VocalisDesignSystem/Accessibility/`; A1) |
| `Vocalis/Features/**` | `Packages/VocalisKit/Sources/VocalisFeatures/**` |
| `Vocalis/Persistence/**`, `Resources/SeedData/**` | `.../VocalisPersistence/**` |
| `Vocalis/Services/AI/**`, `Vocalis/Prompts/**` | `.../VocalisAI/**` (prompts under `VocalisAI/Prompts/`) |
| `Vocalis/Services/Speech/**` | `.../VocalisSpeech/**` |
| `Vocalis/Services/TTS/**` | `.../VocalisTTS/**` |
| `Vocalis/Services/ModelManager/**`, `Vocalis/Resources/ModelManifests/**` | `.../VocalisModelManager/**` (manifests under `VocalisModelManager/Resources/ModelManifests/`) |
| `Vocalis/Services/Security/**` | `.../VocalisSecurity/**` |
| `Vocalis/Services/ExportImport/**` | `.../VocalisExportImport/**` |
| `VocalisTestSupport/**` | `.../VocalisTestSupport/**` |
| `VocalisTests/**`, `VocalisUITests/**` | `ios/VocalisTests/**`, `ios/VocalisUITests/**` |
| `TestFixtures/**`, `scripts/e2e/**` | unchanged; A4 owns both (`scripts/e2e/` holds device and E2E scripts and report generators) |
| `scripts/ci/**`, `scripts/swarm/**`, `scripts/models/**` | A0 owns verification, simulator, ownership and ticket tooling; A3 may edit `scripts/models/` for the model catalog |
| `Package.swift`, `project.yml`, `.github/workflows/**` | A0 only |

Ownership stays per package target, so two agents never edit the same directory. Adding a source file needs no project change: XcodeGen and SwiftPM both pick up folders. Only A0 edits `Package.swift` and `project.yml`; target or dependency additions go through a one-line request in the handoff.

### Package dependency rules (enforced by L0 `scripts/ci/check-deps.sh`)

- `VocalisContracts` depends on nothing but the Swift standard library and Foundation.
- Every other target depends on `VocalisContracts`; `VocalisFeatures` additionally depends on `VocalisDesignSystem` and on `VocalisConversation`, the pure session logic, which imports no platform framework.
- `VocalisFeatures` imports no concrete service target (AI, Speech, TTS, Persistence, ModelManager, Security, ExportImport) and no MLX, CoreML or AVFAudio symbol. It sees only protocols.
- Service targets never import `VocalisFeatures`.
- `VocalisTestSupport` depends on `VocalisContracts` only.
- The `Vocalis` app target is the single composition root that wires concrete services into `AppEnvironment`; in `UITEST_MODE=1` it wires fakes from `VocalisTestSupport`.
- Ownership of each path pattern is listed in `scripts/ci/ownership.json` (A0 creates it in V0-T03); `check-ownership.sh` fails a branch that edits another agent's paths. Every agent may add its own `docs/vocalis-ipad/evidence/<ticket>.md`.

## 4. Autonomous Test Pyramid

All levels are shell commands. The dispatcher and agents run `scripts/ci/verify.sh <level>`.

| Level | Command core | Runs where | Time | Covers |
|---|---|---|---|---|
| L0 static | `swift format lint --strict`, `swift build`, `tickets.py validate` | Mac host | <1 min | Style, compile, plan integrity |
| L1 package unit | `xcrun swift test --package-path ios/Packages/VocalisKit --skip RealModel` | Mac host, no simulator | seconds to minutes | View models, repositories, prompt builder, parser, guardrails, router, state machines, fakes |
| L2 host real-model (Lane B1) | `xcodebuild test -scheme VocalisKit-Package -destination 'platform=macOS' -only-testing:<RealModel suites>` with models from `scripts/models/fetch.sh` | Mac host (Apple Silicon, Metal and Core ML) | minutes | Real LLM and STT correctness, pt-BR quality, guardrails, memory ceilings on a Mac |
| L3 app build and hosted unit | `xcodegen generate`, `xcodebuild build-for-testing`, `test-without-building -only-testing:VocalisTests` | iPad simulator, headless | minutes | Linking, SwiftData on iOS, resources, entitlements |
| L4 E2E | `scripts/ci/run-e2e.sh` runs XCUITest E2E-00 to E2E-08 with fakes via launch arguments | iPad simulator, headless | minutes | All user flows |
| L5 accessibility and visual | XCUITest `performAccessibilityAudit()`, Dynamic Type and orientation passes, `simctl io screenshot` captured by A4, reviewed by R | iPad simulator, headless | minutes | Labels, contrast, target sizes, clipping, visual regression review |
| Lane B2 / C (human) | see `14-human-gates.md` | Physical iPad | manual | Thermal, battery, real iPad latency, VoiceOver and Switch Control by hand |

> L2 must use `xcodebuild`, not `swift test`: SwiftPM on the command line cannot build MLX's Metal shaders (`default.metallib`), and MLX Swift documents `xcodebuild test -destination 'platform=macOS'` as the supported path. Every other level can use `swift test`. Always call Swift through `xcrun` so the Xcode toolchain is used, not a standalone toolchain from `~/.swiftly`.

### Headless simulator recipe (`scripts/ci/sim-setup.sh`, `run-e2e.sh`)

```
NAME="Vocalis CI iPad"
UDID=$(xcrun simctl list devices available -j | python3 -c \
  'import json,sys;n=sys.argv[1];d=[x["udid"] for r in json.load(sys.stdin)["devices"].values() for x in r if x["name"]==n];print(d[0] if d else "")' "$NAME")
[ -n "$UDID" ] || UDID=$(xcrun simctl create "$NAME" \
  "com.apple.CoreSimulator.SimDeviceType.iPad-Pro-11-inch-M4-16GB" \
  com.apple.CoreSimulator.SimRuntime.iOS-26-4)
xcrun simctl bootstatus "$UDID" -b          # boots with no Simulator.app window
xcrun simctl erase "$UDID"
xcodegen generate --spec ios/project.yml
xcodebuild build-for-testing -project ios/Vocalis.xcodeproj -scheme Vocalis \
  -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath build/dd | xcbeautify
xcodebuild test-without-building -project ios/Vocalis.xcodeproj -scheme Vocalis \
  -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath build/dd \
  -only-testing:VocalisUITests -resultBundlePath build/e2e.xcresult \
  -retry-tests-on-failure -test-iterations 2
xcrun xcresulttool get test-results summary --path build/e2e.xcresult
```

Rules that keep it autonomous and stable:
- Pin destination by UDID of a dedicated CI device; never "latest iPad".
- Create the CI device with the full device type identifier `com.apple.CoreSimulator.SimDeviceType.iPad-Pro-11-inch-M4-16GB`. The short name `iPad Pro 11-inch (M4)` resolves to the 8 GB type (`iPad-Pro-11-inch-M4-8GB`). The lookup above matches by name only, so delete and recreate a `Vocalis CI iPad` that was created with the short name.
- Tests set test mode through the launch argument `--vocalis-test-mode` (canonical; `UITEST_MODE=1` as argument or environment is also accepted by `LaunchOptions`). The app composes fake LLM, STT, TTS and model manager. No real models, no network, no microphone.
- Disable animations in test mode; use accessibility identifiers, never sleeps.
- UI tests need a logged-in macOS user session. Your Mac already has one, so the swarm needs nothing else. Simulator.app does not have to be open.
- `-retry-tests-on-failure` is allowed once, and a test that passes only on retry is logged as flaky and must be fixed before the version gate.
- Permissions are set from the shell: `xcrun simctl privacy "$UDID" grant microphone com.vocalis.app` before E2E-06 and `revoke` before E2E-06b. Microphone input itself is faked (`AudioCaptureService` fixture replay), so no real audio is needed.
- Real-device-only APIs (microphone capture, thermal state, real ANE speed) are behind protocols. Simulator tests use fakes; real behavior is verified in Lane B1 on the Mac or Lane B2 on an iPad.

### Why L1 and L2 carry most of the load
SwiftUI, SwiftData, Core ML and MLX all build for macOS. Keeping code in `VocalisKit` with macOS 15 and iOS 18 as platforms means most tests run on the Mac host in seconds and real models can be exercised without any iPad or simulator. Platform-specific code uses `#if canImport(UIKit)` and stays in thin adapters.

## 5. Autonomous Quality Oracles

The swarm needs pass/fail rules it can run itself.

| Area | Oracle | Threshold |
|---|---|---|
| Audio fixtures | Generated on the Mac with `say` (voices `Samantha` for en, `Luciana` for pt-BR) then `afconvert` to 16 kHz mono WAV. Committed under `TestFixtures/audio/` with a generation script | Reproducible, no license issue |
| STT smoke (Lane B1) | WER on the synthetic fixtures | en <= 10%, pt-BR <= 15%. This proves wiring and language routing, not real-world accuracy |
| Expansion format | Structured output parses | >= 99% of golden set; malformed output always rejected |
| Meaning preservation | Rule checks on the golden set: no new numbers or proper nouns absent from input, no medical-claim regexes, content-word retention | 0 violations on the adversarial set; retention >= 90% |
| Language | `NLLanguageRecognizer` on pt-BR outputs | >= 98% Portuguese |
| Latency (Mac host) | Time to first valid candidate with the real LLM | Recorded as a baseline. Hard iPad budgets (NFR-001/002/003) are checked in Lane B2 |
| Privacy | Static scan for analytics SDKs; `rg` for log calls with content; network proxy test with `URLProtocol` stub asserting zero requests in core flows | 0 findings |
| Accessibility | `performAccessibilityAudit()` plus target-size assertions in every E2E flow | 0 issues |
| Visual review | A4 captures a screenshot per screen at default and largest Dynamic Type; R reads them for clipping or overlap | Findings filed as defects |

Golden sets (fragments and expected properties) are authored by A4 into `TestFixtures/golden/` using the phrase categories in `07-testing-validation.md`, with pt-BR and English each at least 100 items before V4 closes.

## 6. Model Artifacts for Autonomous Work

- `scripts/models/fetch.sh` downloads pinned model revisions into `~/Library/Caches/vocalis-models/` (outside the repo, gitignored) and writes SHA-256 values into the model manifest. Agents compute checksums themselves; never invent them.
- Default choices that unblock the swarm (final approval is human gate H2): LLM `mlx-community/Qwen3-1.7B-4bit` class model (small, permissive license to be verified at fetch time); STT `neoemu/parakeet-tdt-0.6b-v3-ptBR-coreml` for pt-BR and `FluidInference/parakeet-tdt-0.6b-v3-coreml` for others; Fluid Speech Mini and Moonshine as listed in `04-on-device-ai.md`.
- If a default fails its license or quality check, the agent files an ADR change and swaps behind the existing protocol. It does not stop the swarm.

## 7. Swift and Repo Conventions

- Swift 6 language mode, strict concurrency complete. No `@unchecked Sendable` without a comment explaining why.
- Two-space indentation (matches `AGENTS.md`), formatted by `swift format` with a committed `.swift-format` config. `verify.sh L0` enforces it.
- No force unwraps in production code (`!`), no `print` of user content, no third-party analytics, minimal third-party dependencies (MLX Swift, and only what V4/V6 tickets require).
- Every public type in `VocalisContracts` has doc comments and a fake in `VocalisTestSupport`.
- Accessibility identifiers are constants in `VocalisDesignSystem` and shared with UI tests.
- The app code makes no network calls except model download (V7). Build and test tooling (`fetch.sh`, package resolution, Homebrew) may use the network; the app and its tests may not.
- Website rules in `AGENTS.md` still apply to the website files; the website's `npm test` must still pass on any commit that touches the repo root.

## 8. CI

- Source of truth: `scripts/ci/verify.sh` run locally by agents on this Mac.
- Mirror: `.github/workflows/ios.yml` (A0, V0-T03) on a GitHub-hosted macOS runner runs L0, L1, L3, L4 and uploads the `.xcresult`. Hosted runners may lag the local Xcode and runtime versions, so the workflow pins its own Xcode and iPad runtime and is informational until it passes once.
- A failure on the mirror that does not reproduce locally is treated as a toolchain defect, not a ticket failure.
- The website workflow keeps running `npm test`.
