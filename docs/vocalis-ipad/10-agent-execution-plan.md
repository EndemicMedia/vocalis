# 10 — Multi-Agent Execution Plan

## 1. Operating Model

See also `12-swarm-operating-protocol.md` (dispatch loop, review, retries, handoffs), `13-repo-and-toolchain.md` (all code lives under `ios/`; ticket paths map to `VocalisKit` package targets, and only A0 edits `Package.swift` and `project.yml`), and `14-human-gates.md`. A read-only Reviewer role (R) approves every merge and does not count toward the writer cap.

Use **5 agents total**:

- **A0 — Integrator / Tech Lead**
- **A1 — UI + Accessibility Agent**
- **A2 — AI Runtime Agent (LLM, STT, TTS, prompts, routing)**
- **A3 — Data, Model Manager, Privacy Agent**
- **A4 — QA + E2E Agent**

Constraint: **maximum 4 code-writing agents concurrently, plus A4 QA**.  
A4 counts as parallel work but owns only test targets, fixtures, scripts, and test reports. A0 owns the Xcode project and merge integration; other agents do not edit the project file.

Early phases use fewer agents:
- V0: A0 only (project skeleton must land before parallel work).
- V1: A0 + A1 + A4.
- V2 onward: A0 + A1 + A2 + A3 + A4 when independent, max 4 concurrent code writers.

If A2 workload is too large, split into A2-LLM and A2-STT after contracts are frozen, and pause A3 or A1 work so code-writing concurrency stays at 4.

## 2. Agent Roster and Ownership

### A0 — Integrator / Tech Lead

Responsibilities:
- Create and own `ios/project.yml` (XcodeGen), `Package.swift`, and package dependencies.
- Own app entry point, environment composition, shared contracts folder, build settings.
- Own CI, branch/worktree integration, version tags, release gates.
- Freeze interfaces before parallel implementation.
- Resolve cross-agent conflicts and final merge order.
- Run device builds/signing and final gate checklist.

Owned paths (proposed):
- `ios/project.yml` (the `.xcodeproj` is generated and gitignored)
- `Vocalis/App/**`
- `Vocalis/Core/Contracts/**`
- `Package.swift` / dependency config
- `scripts/ci/**`, `scripts/swarm/**`, `.github/workflows/**`
- `Vocalis/Resources/Assets.xcassets` (shared project config only)

Deliverables:
- Buildable empty app (V0).
- Stable environment injection and protocol contracts.
- CI green on every version tag.
- Signed device builds for real-model gates.

Does not:
- Implement feature screens, persistence, or model logic in parallel with feature agents.
- Let agents edit `project.yml` or `Package.swift`; target and dependency changes go through A0. There is no hand-edited `project.pbxproj`.

### A1 — UI + Accessibility Agent

Responsibilities:
- SwiftUI screens and navigation.
- State presentation for idle/capturing/transcribing/expanding/ready/speaking/error.
- Candidate cards, phrase bank UI, history UI, settings, model status UI.
- Accessibility: VoiceOver, Switch Control, keyboard focus, Dynamic Type, contrast, motion.
- Design tokens and reusable UI components.
- Accessibility identifiers for E2E tests.

Owned paths:
- `Vocalis/Features/**`
- `Vocalis/DesignSystem/**`
- `Vocalis/Accessibility/**`
- UI strings resources (`Localizable.strings`) except technical model text owned by A2/A3.

Deliverables by version:
- V1 shell/navigation placeholders.
- V2 phrase/history UI.
- V3 output/TTS UI.
- V4 candidate UI.
- V5 styles/urgent/pt-BR UI.
- V6 mic/listening/transcript UI.
- V7 model manager settings UI.
- V8 accessibility and error/empty state completion.

### A2 — AI Runtime Agent

Responsibilities:
- LLM runtime protocol and adapter.
- Prompt builder, structured output parsing, guardrails, candidate ranking.
- STT runtime protocol, STT router, Core ML adapters.
- Audio capture/VAD integration contract with UI.
- TTS adapter via AVSpeechSynthesizer.
- Model evaluation harness and prompt/eval fixtures.
- pt-BR-specific prompt and language routing behavior.

Owned paths:
- `Vocalis/Services/AI/**`
- `Vocalis/Services/Speech/**`
- `Vocalis/Services/TTS/**`
- `Vocalis/Prompts/**`
- `Vocalis/Resources/ModelManifests/**`

Deliverables by version:
- V3 TTS adapter.
- V4 LLM adapter, prompt builder, parser, guardrails, candidate ranker.
- V5 style/urgent prompt behavior and pt-BR eval.
- V6 STT adapters + router + VAD/segmentation integration.
- V7 model load/unload hooks exposed to ModelManager.
- V8 fallback/thermal policy and real-model performance tuning.

Does not:
- Own SwiftData schema, encryption, model download filesystem, or UI layout.

### A3 — Data, Model Manager, Privacy Agent

Responsibilities:
- SwiftData/SQLite schemas and migrations.
- Repositories for profiles, styles, phrase bank, history, vocabulary, context presets.
- Model registry, storage accounting, download, checksum, verification, quarantine, rollback, delete.
- Local data deletion, export/import bundles, validation.
- Keychain/file protection/app lock/local diagnostics hooks.
- No-network guardrails and local data privacy tests support.

Owned paths:
- `Vocalis/Persistence/**`
- `Vocalis/Services/ModelManager/**`
- `Vocalis/Services/Security/**`
- `Vocalis/Services/ExportImport/**`
- `Vocalis/Resources/SeedData/**`

Deliverables by version:
- V2 schema + repositories + seed phrase bank.
- V3 history persistence wiring contract.
- V4 candidate/history/phrase save wiring contract.
- V5 profile/style/context persistence.
- V6 model manifest metadata for STT.
- V7 full model download/verify/delete/rollback/offline readiness.
- V8 export/import, delete-all, app lock, privacy tests.

### R — Reviewer (read-only)

Spawned by A0 for every merge. Reads the diff and handoff, checks ownership, acceptance-to-test mapping, privacy rules, contract leakage, accessibility, and test honesty; outputs APPROVE or numbered findings. Writes no code and does not count toward the writer cap.

### A4 — QA + E2E Agent

Responsibilities:
- Own test targets and fixtures, not production source.
- Build deterministic fake adapters for CI:
  - Fake LLM adapter with valid/invalid/timeout responses.
  - Fake STT adapter with transcript/confidence/fallback fixtures.
  - Fake TTS adapter recording speak/stop events.
  - Fake model manager with local model fixture metadata.
- Write XCUITest E2E flows and accessibility smoke tests.
- Maintain device real-model test scripts and gate reports.
- Audit: no network, no content logs, delete-all, corrupt model, offline.
- Report failures per version; do not hide failures with skipped tests.

Owned paths:
- `VocalisUITests/**`
- `VocalisTests/**` (except agent-owned unit test files may be added by other agents if coordinated)
- `VocalisTestSupport/**`
- `TestFixtures/**`
- `scripts/e2e/**`

## 3. Dependency and Interface Freeze Rules

Before parallel work on a layer, A0 freezes protocols in `Vocalis/Core/Contracts/`.

Required contracts:
1. **Before V2:** `PhraseRepository`, `HistoryRepository`, `SettingsRepository`.
2. **Before V3:** `TTSService` protocol.
3. **Before V4:** `LLMService`, `ExpansionService`, `Candidate` model, `GuardrailPolicy`.
4. **Before V5:** `ProfileRepository`, `StyleProfile`, `UrgentPhraseProvider`.
5. **Before V6:** `STTService`, `AudioCaptureService`, `VADService`, `STTResult`, `STTRouter`.
6. **Before V7:** `ModelManager`, `ModelDescriptor`, `ModelInstallState`.
7. **Before V8:** `ExportImportService`, `SecurityService`, `DiagnosticsService`.

Rules:
- Protocol changes require A0 review and notification to A1/A2/A3/A4.
- UI must depend only on protocols/view models, not concrete MLX/CoreML/AVAudio types.
- Tests use fake adapters through the same protocols.
- Do not parallelize work on the same file or shared contract.

## 4. Branch, Worktree, and Merge Strategy

- One branch and worktree per ticket (`swarm/<ticket-id>`), cut from `main`. A0 merges each ticket into `main` after Reviewer approval (`12-swarm-operating-protocol.md`). `main` is always the integration branch; there is no separate per-version integration branch.
- When several approved branches are ready, A0 merges them in this dependency order:
  1. Contracts/app shell.
  2. A3 data/model manager foundation.
  3. A2 services/adapters.
  4. A1 UI integration.
  5. A4 tests/fixtures/gate updates.
- Rebase/merge frequently; small PRs per version.
- No agent edits another agent's owned files without A0 coordination.
- A0 runs full CI after each merge; version tag only when gate passes.

## 5. Implementation Order

Serial spine:
```
V0 A0 creates empty Xcode app + CI
  -> A0 freezes V1/V2 contracts
  -> V1 shell (A1 + A4 tests + A0 CI)
  -> V2 data/phrase/history (A3 + A1 UI + A4 tests)
  -> V3 TTS output (A2 + A1 + A3 history + A4 tests)
  -> V4 local text expansion (A2 + A1 + A3 + A4 tests)
  -> V5 style/urgent/pt-BR text (A1 + A2 + A3 + A4)
  -> V6 speech input/STT (A2 + A1 + A4 + A0 real-device gate)
  -> V7 model manager/offline (A3 + A2 + A1 + A4)
  -> V8 privacy/accessibility/export/import + full MVP gate (all)
```

Parallelization by version:

| Version | Code agents in parallel | QA | Notes |
|---|---|---|---|
| V0 | A0 only | none | Project skeleton first |
| V1 | A0 + A1 | A4 | Max 2 code writers |
| V2 | A0 + A1 + A3 | A4 | 3 code writers |
| V3 | A0 + A1 + A2 + A3 | A4 | 4 code writers; freeze TTS/History |
| V4 | A0 + A1 + A2 + A3 | A4 | 4 code writers; A2 prompt runtime is critical path |
| V5 | A0 + A1 + A2 + A3 | A4 | 4 code writers; content/translation can be A1/A4 support |
| V6 | A0 + A1 + A2 (+A3 only model metadata) | A4 | Keep A3 paused if no data work; STT critical |
| V7 | A0 + A1 + A2 + A3 | A4 | 4 code writers; model manager critical |
| V8 | A0 + A1 + A2 + A3 | A4 | 4 code writers; hardening + full test gate |

## 6. Per-Agent Deliverables by Version

| Version | A0 Integrator | A1 UI/AX | A2 AI | A3 Data/Model/Privacy | A4 QA/E2E |
|---|---|---|---|---|---|
| V0 | Xcode app, test targets, CI | — | — | — | — |
| V1 | Shell/env/contracts/CI | Navigation, placeholders, IDs | — | — | Launch/nav E2E |
| V2 | Merge/CI | Phrase/history UI | — | Schema, repos, seed, persistence | Phrase CRUD/persistence E2E |
| V3 | Merge/CI | Output card, TTS controls | TTS adapter | History wiring | Speak/history E2E |
| V4 | Contracts/CI | Candidate UI, edit/select | LLM adapter, prompt, guardrails | Candidate/history save wiring | Expansion E2E + fake LLM; device smoke |
| V5 | CI | Styles, urgent, pt-BR UI | Style prompt, urgent rules, pt-BR eval | Profile/style/context persistence | Style/urgent/pt-BR E2E |
| V6 | Device build | Mic/listen/transcript UI | Audio capture, VAD, STT router, pt-BR/base adapters | STT model metadata | Speech fixtures + real-device STT gate |
| V7 | CI/device build | Model manager UI, offline status | Adapter load/unload hooks | Download, verify, rollback, delete, offline readiness | Model install/corrupt/offline E2E |
| V8 | Release gate | Full accessibility/error states | Fallback/thermal tuning | Export/import, delete-all, app lock | Full E2E + AX/security/device gates |

## 7. Agent Start Checklist

Before starting any version:
- [ ] Previous version's automated gates passed and tagged (human-gate items may still be pending).
- [ ] Contracts for this version frozen and linked.
- [ ] Owned file boundaries clear.
- [ ] Test fixtures/fakes available or scheduled.
- [ ] Test level identified (L0 to L5, Lane B1 on the Mac host; physical-iPad Lane B2 is a human gate).
- [ ] No open blocker in `09-decisions-open-questions.md` affecting the task.

## 8. Agent Completion Checklist

- [ ] Implementation compiles and tests pass locally.
- [ ] No edits outside owned paths without A0 approval.
- [ ] Requirement IDs covered are listed.
- [ ] Error/empty/offline states handled.
- [ ] Accessibility impact checked for UI changes.
- [ ] No new network/upload behavior.
- [ ] No sensitive content logged.
- [ ] Relevant E2E tests added/updated by A4 and passing.
- [ ] A0 merged and CI green.

## 9. Escalation Rules

- Model/runtime decision conflict -> A0 + product owner, add ADR.
- Interface change -> A0 freezes new contract; notify all agents.
- Test failure -> A4 reports failure with logs and failing test ID; owning agent fixes; A0 blocks version tag.
- Device/thermal failure -> A2 + A0 device benchmark; update model policy ADR.
- Privacy/security concern -> A3 + security reviewer; block release until resolved.
- Scope creep -> product owner; defer to later version or non-goal.
