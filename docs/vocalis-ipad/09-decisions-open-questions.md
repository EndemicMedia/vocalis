# 09 — Decisions and Open Questions

## 1. Architecture Decision Records

### ADR-001: Native iPad app, not web/PWA

**Status:** Accepted  
**Decision:** Build native SwiftUI iPad app.  
**Context:** Web/PWA on iPad suffers browser tab memory limits and weaker access to local models, Neural Engine, and accessibility integration.  
**Consequences:** iOS/iPadOS-specific code; App Store distribution; best local performance and accessibility.

### ADR-002: No backend server

**Status:** Accepted  
**Decision:** No application backend, accounts, cloud inference, or default telemetry.  
**Context:** Privacy, offline reliability, simplicity, and user trust are core product values.  
**Consequences:** Model distribution and user-initiated export are the only network paths. Updates/deployment depend on app releases. No server-side analytics or sync.

### ADR-003: Local LLM runtime abstraction; prototype MLX Swift, production candidate CoreML-LLM

**Status:** Accepted; production choice pending benchmark  
**Decision:** Hide runtime behind `LLMService`. Prototype with MLX Swift. Evaluate CoreML-LLM/Core ML for release based on thermal, battery, latency, and model availability.  
**Consequences:** Need adapter and model-specific prompt/stop-token testing. Avoid UI coupling to runtime.

### ADR-004: Tiered local STT stack, language-specific primary

**Status:** Accepted  
**Decision:** Primary STT for `pt-BR` = dedicated pt-BR fine-tuned Parakeet CoreML (e.g. `neoemu/parakeet-tdt-0.6b-v3-ptBR-coreml`) or approved equivalent. Primary STT for other European languages covered by the router (en/es/de/it; es/de/it UI localization post-MVP P1) = Parakeet TDT 0.6B v3 CoreML. English-only fast option = Fluid Speech Mini CoreML. Accuracy fallback = Whisper Large v3 Turbo CoreML. Tiny fallback = Moonshine Streaming Tiny CoreML. Future global = Qwen3-ASR CoreML.  
**Context:** No single model meets all language, accuracy, memory, streaming, and atypical speech needs. NVIDIA notes Parakeet v3 training uses European Portuguese while many benchmarks use Brazilian Portuguese; dedicated pt-BR fine-tune avoids variant mismatch and language drift.  
**Consequences:** Router, fallback policy, model-specific storage and evaluation needed. pt-BR artifact reports no punctuation/capitalization; post-processing and target-device validation required. Licenses and memory gating must be verified per model.

### ADR-005: Dysarthric fine-tuning required for AAC differentiation

**Status:** Accepted in principle; model/checkpoint pending pilot  
**Decision:** Treat generic ASR as baseline only. Evaluate and ship an atypical-speech fine-tune after measured improvement and license review.  
**Consequences:** Requires clinical/pilot data, conversion pipeline, per-condition evaluation, and careful marketing/claims.

### ADR-006: No voice cloning in MVP

**Status:** Accepted  
**Decision:** Use system TTS; defer personalized voice synthesis.  
**Context:** Privacy, consent, storage, and abuse risks outweigh MVP benefit.  
**Consequences:** User's identity carried through wording/style first. Voice personalization is a separate future workstream.

### ADR-007: Local data protection and explicit export/import

**Status:** Accepted  
**Decision:** Store data locally with file protection/Keychain-backed keys; share only via user-initiated local export/import.  
**Consequences:** No sync; user manages exported files; import must validate schema and size.

### ADR-008: Model manager downloads and verifies models

**Status:** Accepted pending final distribution mechanism  
**Decision:** Models installed locally via ModelManager with checksum/version/license metadata; app can also support a bundled tiny fallback if review allows.  
**Consequences:** Need download UI, storage checks, resume, quarantine, rollback, App Store review alignment.

### ADR-009: Local-only diagnostics, no content logging

**Status:** Accepted  
**Decision:** Local ring buffer for timings/errors; no raw audio/transcript/profile logging; no remote telemetry by default.  
**Consequences:** Support relies on user-initiated diagnostics export and pilot sessions.

### ADR-010: MVP localization is English + pt-BR; pt-BR is first-class

**Status:** Accepted  
**Decision:** Ship MVP localized for `en` and `pt-BR`, with pt-BR first-class across onboarding, STT routing (dedicated pt-BR fine-tuned Parakeet CoreML), phrase bank, prompts/eval, and TTS voice availability. `es/de/it` UI localization is post-MVP P1; the base Parakeet router still covers those European languages.  
**Context:** The V8 MVP boundary requires depth in pt-BR and English rather than shallow coverage of five locales.  
**Consequences:** Starting language choices in MVP onboarding are en + pt-BR; adding es/de/it later requires string catalogs only (no hardcoded UI).

### ADR-011: V8 is the MVP release candidate; pilot and dysarthric decision are post-V8 public-launch gates

**Status:** Accepted  
**Decision:** V8 ends with tag `v1.0.0-mvp` when all V0–V8 E2E, Lane B real-model gates, and Lane C manual accessibility/security audit pass. AAC user/SLP pilot validation and the dysarthric checkpoint decision remain public-launch gates after V8.  
**Consequences:** V8 tickets do not include pilot recruitment or fine-tune productionization; `07-testing-validation.md` separates the V8 MVP gate from the post-V8 public launch gate.

### ADR-012: XcodeGen thin app project plus local SwiftPM package; headless simulator testing

**Status:** Accepted  
**Decision:** Generate the iOS project with XcodeGen from `ios/project.yml` (gitignored `.xcodeproj`), keep nearly all code in the local `VocalisKit` Swift package, and verify with shell-only levels L0 to L5 on a headless iPad simulator and the Mac host (`13-repo-and-toolchain.md`). Tuist and hand-edited projects rejected.  
**Consequences:** Agents add files without touching project config; most tests run via `swift test` in seconds; no human starts a simulator.

### ADR-013: Autonomous swarm with explicit human gates

**Status:** Accepted  
**Decision:** The swarm runs under `12-swarm-operating-protocol.md`. Items needing accounts, physical devices, native review or license approval are `Done-Pending-Human` and do not block downstream tickets; all must close before `v1.0.0-mvp` (`14-human-gates.md`).

### ADR-014: Minimum supported iPadOS version is 18.0

**Status:** Accepted (V0-T01, confirms OQ-001)  
**Decision:** Minimum deployment target is iPadOS 18.0 (`IPHONEOS_DEPLOYMENT_TARGET = 18.0`, iPad-only device family) rather than 26.0.  
**Context:** The V0 ticket requires confirming OQ-001 and fixes the target at iPadOS 18+. The V0-T01 project built for generic iPad simulator and generic iPadOS device with `MinimumOSVersion = 18.0` against the iOS 26.5 SDK, and launched to the placeholder screen on both iOS 18.0 and iOS 26.5 simulator runtimes.  
**Consequences:** The app supports iPadOS 18.0 and newer; code using APIs introduced after 18.0 needs availability checks. Simulator runtimes 18.0, 26.4 and 26.5 are installed on the build Mac; the iOS 18.0 runtime is available to verify the minimum.


### ADR-015: V0 verification scope for L2 and L5

**Status:** Accepted  
**Decision:** In V0, L2 skips when no `RealModel` tests exist, and L5 runs the accessibility audit only. RealModel suite selection is deferred to V4/V6; Dynamic Type, orientation and screenshot checks are deferred to V8.  
**Consequences:** V0-T03 L5 is not a full L5; it proves the accessibility audit path only.


### ADR-016: V1 integration shell and identifier carry-over

**Status:** Accepted  
**Decision:** The app keeps the A0-owned `VocalisShellView` container (it passed the XCUITest accessibility audit) and mounts A1's `DestinationRootView` and `StatusBannerHost` inside it. The V0 placeholder markers (`vocalis.placeholder.*`) stay in the destination accessory until V2-T02 moves E2E-00 to the shell identifiers. `ShellNavigationView`/`ShellBottomBar` remain the feature-side implementation, exercised by package and hosted tests, and will replace the A0 container in V2. The interim `ShellStatusBar` and the `shell-status-*` identifiers remain only for their existing tests until the same V2 cleanup.  
**Consequences:** One navigation container ships in V1; two identifier sets coexist temporarily; V2-T02 removes the interim code and migrates E2E-00.

## 2. Open Questions

| ID | Question | Options | Owner | Needed by |
|---|---|---|---|---|
| OQ-001 | Minimum supported iPadOS version? **Resolved: iPadOS 18.0 minimum (ADR-014).** | iOS 18+ vs 26+ | iOS lead | Phase 0 |
| OQ-002 | Minimum device/RAM target for primary models? | M1 8 GB baseline vs newer-only | Product + iOS | Phase 0 |
| OQ-003 | Exact LLM runtime and default model? | MLX Swift + Qwen/Gemma/Llama vs CoreML-LLM | ML + iOS | Phase 0 |
| OQ-004 | Exact STT artifact for pt-BR and other languages? | pt-BR fine-tuned Parakeet CoreML + base Parakeet for other European + Fluid English option | Product + ML | Phase 0 |
| OQ-019 | Approve pt-BR fine-tuned Parakeet artifact and post-processor? | `neoemu/parakeet-tdt-0.6b-v3-ptBR-coreml` or approved conversion; add punctuation/capitalization restoration if needed | ML + Legal | Phase 0 |
| OQ-005 | Is Whisper Turbo fallback allowed on 8 GB iPads? | Yes with gating vs no | ML + iOS | Phase 4 (V6) |
| OQ-006 | Which dysarthric checkpoint to pursue? | Parakeet SAP fine-tune vs Whisper SAP vs FastConformer | ML + Clinical | Phase 7 (post-V8 pilot) |
| OQ-007 | Distribution: on-demand download only or bundled tiny model? | Download only for V7 MVP vs bundle tiny fallback later (FR-075 P1) | Product + iOS | Phase 5 (V7) |
| OQ-008 | Commercial licenses for chosen LLM/STT models and conversions? | Verify each model card/weights/derivative | Legal/Product | Phase 0 |
| OQ-009 | App-layer encryption scope and backup exclusion? | OS data protection vs app-level encrypted DB | Security + iOS | Phase 0 / Phase 6 |
| OQ-010 | Is iCloud backup of user data allowed? | Exclude all vs opt-in | Privacy + Product | Phase 6 (V8) |
| OQ-011 | How should caregiver/SLP sharing work after MVP? | Deferred post-MVP P2; MVP supports only user-initiated local export/import, no care-team workflow | Product + Clinical | Post-V8 |
| OQ-012 | Exact latency gates per model/device? | Fixed thresholds vs measured baseline gates | Product + ML | Phase 0 |
| OQ-013 | Is Apple System TTS acceptable for all supported languages? | System voices vs additional local TTS | Product + iOS | Phase 1 (V3) |
| OQ-014 | Beyond explicit feedback and simple editable preference weights, is on-device adaptive ranking/training needed? | Simple explicit weights vs on-device training | ML + Privacy | Phase 7 (post-V8) |
| OQ-015 | Should app support dedicated external switch/eye-gaze accessories beyond OS accessibility APIs? | OS-level Switch Control/keyboard in MVP vs later accessory integrations (P2) | Accessibility | Post-V8 |
| OQ-016 | Clinical validation scope and claims? | Internal usability vs formal study | Clinical + Legal | Phase 7 (post-V8 pilot) |
| OQ-017 | Model update strategy and rollback guarantees? | Manual only in MVP vs optional update check | Product + iOS | Phase 5 (V7) |
| OQ-018 | How to handle user corrections without hidden behavior change? | Explicit phrase/vocab/feedback updates vs ranking only | Product + Privacy | Phase 3 (V5) |
| OQ-020 | Apple Foundation Models as the only model path for 1.0 (plan D31)? | Yes (recommended) vs also MLX and a model manager | Owner | Before more assistant work |
| OQ-021 | Who reviews safety, legal and user questions (H10 to H12, O12)? | Name people | Owner | Before any outside tester |
| OQ-022 | Does 1.0 wait for Quick and Live (O15)? | Ship 1.0 without (recommended) vs wait | Owner | 1.0 gate |
| OQ-023 | Quick delay default? | 3 s as coded (recommended) vs 1 s as in `17` 7.4 | Owner | Quick release |
| OQ-024 | Repository licence? | Choose one | Owner | First TestFlight build |
| OQ-025 | Place name: "Talk"/"Conversa" or "Conversation"/"Conversa"? | See `21` question 2 | Owner | H3 review |
| OQ-026 | Backup of summaries (O9)? | Excluded until H11 (current) vs included | Owner + Legal | H11 |
| OQ-027 | What if the model misses the quality thresholds (D13, CA4-2, CA6-1)? | More "Unclear" (recommended) vs lower bar | Owner | P3-11 |
| OQ-028 | Talk view questions 22 to 26 of `20` | Names, partner captions, Urgent on the far half, dark Focus, view control | Owner | V-10 |

## 3. Decision Process

- Each open question gets a short written decision with context, options, choice, consequences.
- Model/runtime decisions require measured evidence from physical target iPads.
- License decisions require legal/owner sign-off before model inclusion.
- Clinical claims require clinical/legal review before marketing or pilot expansion.

## 4. Traceability

- Product scope: `01-product-definition.md`
- Requirements: `02-requirements.md`
- Architecture: `03-system-architecture.md`
- AI/model detail: `04-on-device-ai.md`
- Privacy/security: `05-data-privacy-security.md`
- UX/accessibility: `06-ux-accessibility.md`
- Validation: `07-testing-validation.md`
- Roadmap: `08-implementation-roadmap.md`
- Version map: `11-version-map.md`
- Tickets: `tickets/README.md`
