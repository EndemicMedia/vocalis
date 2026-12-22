# Vocalis: plan to production

Revision 2, 2026-12-22 21:00 UTC. Revision 1 was written against `a5dbc1a` plus an uncommitted
tree. This revision is the result of an adversarial pass and is checked against local
`main-3ms7dd` at `0f4641d`. Section 7 lists what changed and why.
Inputs: five reviews (architecture, safety, quality, docs, product), the repo, the one CI run,
and two public pages fetched today (GitHub `actions/runner-images` README, `mlx-swift` docs).
Read-only: nothing in the repo was edited, run, pushed or triggered to write this.

## Owner answers (2026-12-22)

These override anything below that disagrees. Sections 1 and 7 describe the tree before them.

- Agents may merge into `main`.
- The only landing page is the GitHub Pages one (https://endemicmedia.github.io/vocalis/).
- The minimum iPadOS is **not** raised to 26. The owner said "keep to 19". No iPadOS 19 was
  released (18 was followed by 26), so the target stays 18.0 pending confirmation.

## 1. Where the product

Checked today (file:line at `0f4641d`; other workflows are still committing to this branch):

- **Nothing after `a5dbc1a` has been on CI, and CI has never been green.** The only iOS run
  (51120613883, `a5dbc1a`): L0 passed, L1 failed with
  `NSUnknownKeyException ... HistoryRecord ... "inputText"`, L3 and L4 were skipped. It waited
  about 10 minutes in the queue and ran for 3.
- **Local `main-3ms7dd` is 13 first-parent commits ahead of the remote and unpushed.** They are: a web fetch
  fix, the audit narrowing and duplicate-title fix, a guardrail name fix, the 100 + 100 corpus,
  the CI repair (`80e19ba`), `linux-test.sh`, V5 seeds, release-doc drafts, and the V5-T01,
  V5-T03, V5-T10, V6-T01 (provisional) and V7-T01 merges. `origin/main` and
  `origin/main-3ms7dd` are both `a5dbc1a`. No pull request is open. `state.json` still lists
  every V5 to V8 ticket as Todo.
- **A push now starts CI only because of the repair**: `.github/workflows/ios.yml:5` lists
  `main-3ms7dd`. The workflow has no V3 E2E step (`ios.yml:57-71`, `verify.sh:175-185` call the
  V1, V2 and V4 runners). `scripts/ci/run-e2e.sh:27-33` already runs every UI test in one call.
- **The landing page is live from `main`** through GitHub Pages (run 51120608226). The claims
  below are public now and stay public until a fix is merged into `main`.
- **The live app has no AI and does not save Communicate output.**
  `ios/Vocalis/App/LiveComposition.swift:34-35,47-48` wire `PlaceholderExpansionService` and
  `PlaceholderCandidateSaving`. `Package.swift` has no external dependency (no MLX).
  `scripts/models/fetch.sh` is a stub that exits 0. `verify.sh:79-81` skips L2 and returns 0.
- **Settings and Personalize are placeholders** (`Placeholders/DestinationRootView.swift:108,111`).
  `TTSSettingsSection` and `HistorySettingsSection` are used only by tests.
- **Guardrails accept meaning inversions.** The only negation rule is `negationLost`
  (`RuleBasedGuardrailPolicy.swift:100`); bare "no" is not a marker
  (`GuardrailLexicon.swift:75-82`); `hasUnsafeContent` ignores the input (`GuardrailText.swift:247`).
- **Speak-as-typed appears only after a failure** (`ExpansionViewModel.swift:265-267`).
- **Test fakes ship in Release** (`ios/project.yml:61`; `LaunchOptions.swift:32-38` has no
  `#if DEBUG`).
- **The public page makes unsupported claims.** `index.html:653` advisory board, `:661` HIPAA,
  `:775` PayPal link, `:996` waitlist only logs to console. It calls Pollinations with key
  `pk_...` (`:33,45,64,1233`). That key is a publishable client-side key by the provider's design
  (`docs/POLLINATIONS_API.md:68,214`), not a leaked secret; the calls return 401 and fail
  `npm test`. No `LICENSE`, no `PrivacyInfo.xcprivacy`, no entitlements file, `.claude/` not ignored.
- **Golden eval:** 100 en + 100 pt-BR fragments; pinned retention 642/829 = 77.4%
  (`GoldenEvalHarnessTests.swift:55-56`), below the 90% oracle. The fake LLM is scripted.
- **The ticket tool blocks risk-based ordering.** `tickets.py:136` (run by L0) fails when a Done
  ticket has an open dependency, and V5-T01 depends on V4-T13 (`V5-personalization-ptbr.md:13`;
  V6, V7, V8 chain the same way). `tickets.py:186` refuses Done without an evidence file.
  V4-T02 is Done although no MLX runtime exists.
- **Runner facts** (runner-images README, image 20261215): `macos-26` is macOS 26.7.3 with
  Xcode 26.0.1 to 26.6 and iOS 26.2, 26.4 and 26.5 simulators. It has no iOS 18 simulator, and
  the deployment target is 18.0 (`project.yml:6`). A second label, `xcode-27`, is macOS 27.0.1
  with Xcode 27.0 to 27.3 and iOS 27 simulators. Every earlier local "pass" came from a Mac on
  macOS 27.3 and Xcode 27.3 (`13-repo-and-toolchain.md:9-11`), a toolchain CI has never used.
- **Tool pins break by themselves.** `ios.yml:34` installs whatever Homebrew has;
  `check-toolchain.sh:5-6` demands xcodegen 2.49.1 and xcbeautify 3.2.1 exactly.
- **MLX limits** (`mlx-swift` README and `running-on-ios` article): it does not run in the iOS
  Simulator; command-line SwiftPM cannot build its Metal shaders (also `13`, section 4); large
  models need the Increased Memory Limit entitlement.
- **Linux can run some Swift.** No `swift` binary, but Docker has `swift:6.2-noble`, which
  `scripts/ci/linux-test.sh` uses for the Apple-independent targets. Not gate evidence.

## 2. Decisions

| # | Decision | Reason |
|---|---|---|
| D1 | CI of record is GitHub Actions on `macos-26` with Xcode 26.6. A second, non-blocking leg on `xcode-27` starts in P0-2. The Linux Docker run is a pre-check only. | No Mac. The pinned toolchain is 26.6; the release build will need whatever Xcode Apple requires at upload time. |
| D2 | Gate by what a change touches. Package-only changes need L0 and L1 green on CI. App, UI and project changes wait for one run with L0, L1, L3, every UI test and L5 green on one SHA. Web-only changes need the web workflow. The 13 unpushed commits form the baseline run. If L4 or L5 is still red after five iterations, each remaining failure becomes a filed defect with its xcresult and the rule becomes "no new failures". | A single all-or-nothing gate would block guardrail and web fixes on simulator problems, and could deadlock. |
| D3 | The integration branch is `main-3ms7dd`, which other workflows already commit to. Work is merged into it one ticket at a time and pushed; CI runs on each push. One standing PR goes from it to `main`, and `main` only moves to a SHA with green required checks. Drop `integration/**` and `swarm/**`. If agents turn out to have rights to push other branches and merge, use one PR per ticket instead. | It matches what is happening. Per-ticket PRs assume rights nobody has tested. |
| D4 | Evidence is the CI run on the SHA. `tickets.py set` takes a run ID in place of an evidence file. `tickets.json` and `state.json` stay the only status source; steps here with no ticket become tickets (P0-12). Drop ownership lists and time budgets. | Hand-written evidence has already been false, and two status lists drift. |
| D5 | Order by risk, not version number. This needs the `Depends on` lines in the V5 to V8 ticket files changed first (P0-12). Tags still need the full gate. | Four versions tagged, zero real inference; the tool rejects the order otherwise. |
| D6 | A build with no model must be a complete, honest AAC app (phrase bank, type-to-speak, urgent phrases, settings, history). It is Beta A: internal TestFlight first, external once the owner supplies the app record and privacy policy URL. | It needs no model approval and exercises signing and release early. |
| D7 | Guardrail fixes land before any real model reaches the live composition. | The stub runtime hides inversions such as "no pain" becoming "I am in pain". |
| D8 | Speak-as-typed is always one tap away, and the typed fragment is always the first card. | The emergency path must never depend on generation. |
| D9 | MLX lives in its own local package, `ios/Packages/VocalisMLX`, behind `LocalModelRuntime`, linked only by the app and tested with `xcodebuild`. One LLM, pinned by revision and SHA-256, licence allowlist, fail closed. | A target inside VocalisKit would pull MLX into L0, L1 and the Linux pre-check, where its shaders cannot be built. |
| D10 | Revise the LLM contract once, before MLX, and only as far as needed: role-tagged messages and one deadline across attempts. Streamed candidates, timing metadata and prefix caching wait until device numbers miss NFR-001 (2 to 3 candidates in 2.5 s). | Chat templates need roles. The rest optimises a path nobody has measured. |
| D11 | L2 and `fetch.sh` exit 3 (blocked) when nothing real runs. | A green L2 currently proves nothing. |
| D12 | Split the golden eval: pipeline regression (fake LLM) and quality eval (real model). The fake-LLM report is not V4 quality evidence. | The fake is scripted with the expected answers. |
| D13 | Thresholds stay (retention at least 90%, 0 adversarial violations, format at least 99%, pt-BR at least 98%, at least 100 items per language) and are judged on the real-model run. On the fake run the 77.4% is a ratchet that may not fall. Metric bugs are fixed with one test each; scripted answers are not rewritten to raise the score. A real-model miss after two prompt iterations goes to the owner. | Tuning fixtures until a scripted fake passes would manufacture evidence. Lowering a safety threshold is not mine to do. |
| D14 | Model lifecycle (lazy load, unload on memory warning, device ceiling) and the Increased Memory Limit entitlement ship with the first runtime, not in V8. | A 1 to 2 GB model with no unload policy will be killed on 8 GB iPads. |
| D15 | Test support leaves Release by being compiled out: `#if DEBUG` around the fakes, the test composition and the test-mode flag. The corpus stays as Swift literals inside that guard. | A package product cannot be linked per configuration in the XcodeGen spec without a second app target. |
| D16 | Engineering default for backup (OQ-009/010): user data stays in device backup, disclosed, with an opt-out toggle. | Losing a phrase bank is a real harm to an AAC user. |
| D17 | Landing page states only what the app does. Unsupported claims are removed now; they return only with owner proof. Page locales shrink to en and pt-BR. | False compliance claims beside a donation link are the largest legal exposure, and they are live. |
| D18 | Page images become repo-authored SVG and CSS. Remove the Pollinations calls and key. Use a system font stack. Add SRI to the remaining pinned CDN files. | Removes a dead third-party dependency, the 401 test failure, visitor IP disclosure and any image-licence question, with no new files to host. |
| D19 | Replace the fake-success waitlist with a plain link until the owner picks an endpoint. | It tells people they signed up and discards the address. |
| D20 | V6 speech input stays in v1.0.0-mvp but narrows to two STT artifacts (pt-BR Parakeet, base Parakeet), and comes after the model manager. Whisper Turbo, Moonshine and Fluid Speech Mini adapters are deferred. | Each adapter adds a licence, a memory profile and a device gate; STT models are downloads. |
| D21 | Deferred past 1.0, unchanged: dysarthric models, es/de/it in the app, pictograms, sync, care-team sharing. | Already post-MVP in the docs. |
| D22 | L4 on CI is one call that runs every UI test (`scripts/ci/run-e2e.sh`), plus a list of required test IDs. The per-version runners stay only for their network and log audits until those move over. | CI skips the V3 suites today, and four runners each rebuild the app. |
| D23 | Performance budgets are recorded on CI and enforced on device (Lane B2). | Wall-clock asserts on shared runners flake. |
| D24 | Existing tags `v0.1.0` to `v0.3.0` are left alone. `v0.4.0` waits for a real-model run. V4-T02 stays Done; the MLX runtime is a new ticket that V4-T13 depends on. | Rewriting tags is irreversible; reopening V4-T02 would fail `tickets.py validate` for V4-T06. |
| D25 | Human gates H1 to H8 stand. A short VoiceOver and Switch Control pass is added at Beta A, in addition to H5 at V8. | For an AAC app this is the core path, not polish. |
| D26 | The deployment target stays 18.0 (ADR-014) and is not raised to 26.0, pending the owner confirming what "keep to 19" meant (there is no iPadOS 19). | Owner answer, 2026-12-22. Cost: no hosted image has an iOS 18 simulator, so the declared minimum is not tested on CI. |
| D27 | Before Beta A the schema history is squashed to one baseline. After Beta A every schema change ships with a migration test from a stored fixture. | No store older than Beta A exists outside development, and the V1 to V2 test is what crashes L1. |
| D28 | Real inference inside the app is verified only on a physical iPad. CI covers the no-model path in the simulator and the runtime on the macOS host. | MLX does not run in the simulator. |
| D29 | Three releases: Beta A (no model), Beta B (first AI build: runtime, model download, V4 gate), 1.0. The model manager is built before the V5 remainder and V6. | No tester can get a model onto an iPad without the download path. |
| D30 | TestFlight uploads come from a CI workflow that signs with an App Store Connect API key held in repository secrets. | There is no Mac to archive and upload from. |

## 3. Steps

Where: **Linux** (edit and static checks, plus Docker pre-check for Apple-independent targets),
**CI** (hosted macOS run), **Device** (a physical iPad), **Human**. Size: S under half a day,
M one to two days, L three to five days. Steps in different lanes of one phase can run in
parallel once their dependencies are met.

### Phase 0: stabilise

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P0-1 | Read the 13 unpushed commits for weakened assertions, then push `main-3ms7dd` in three fast-forward stages (`80e19ba`, `fdd09d7`, head) and open the standing PR into `main`. | Three macos-26 runs, each reporting every level, pass or fail. | Linux, CI | none | S | A |
| P0-2 | Iterate to green: legacy-store test isolation, simulator device type (`sim-setup.sh:7`), E2E00 5 s budget becomes a metric, L4 runs every UI test (D22), non-blocking `xcode-27` leg. | One run with L0, L1, L3, all UI tests and L5 green on one SHA (D2). If the L1 crash survives isolation, do D27 now. | CI | P0-1 | M | A |
| P0-3 | Close out the in-flight work: remove merged worktrees and branches once their workflows end; record V6-T01 as provisional. | `git worktree list` shows one entry. | Linux | P0-1 | S | A |
| P0-5 | Workflow hygiene: `concurrency` and one run per SHA (push and pull_request both fire once the PR is open), `permissions: contents: read`, actions pinned to SHAs, refs through `env`, path filters so web-only pushes skip macOS, fast job (L0, L1) apart from the simulator job, L4 reuses the L3 build, SwiftPM cache, xcodegen and xcbeautify installed at pinned versions. | `actionlint` clean; unit failures report without waiting for the simulator; a Homebrew update cannot fail the run. | Linux, CI | P0-1 | M | B |
| P0-6 | L2 and `fetch.sh` fail closed. | `verify.sh L2` exits 3 on today's tree. | Linux | none | S | C |
| P0-7 | Hygiene: ignore `.claude/worktrees/`, trim `.gitignore`, drop graft lines from `.ignore`. | `git status` clean with worktrees present. | Linux | none | S | C |
| P0-8 | Web workflow on ubuntu: `npm ci`, Playwright, `npm test`. | Green on the SHA that carries P1-4 and P1-5. | Linux, CI | P1-4, P1-5 | S | D |
| P0-9 | Rewrite process docs: `12`, `13` sections 1, 4, 5, 8, HANDOFF notes; ticket status generated by `tickets.py`. | No doc names a local Mac as CI of record; toolchain versions match `ios.yml`. | Linux | P0-2 | M | E |
| P0-10 | `tickets.py set <gate ticket> Done` requires a run ID and checks through the GitHub API that the run succeeded on the tagged SHA. | The command refuses a failed run and a run on another SHA. | Linux | P0-12 | S | B |
| P0-11 | MLX runner spike: a workflow that builds `mlx-swift` at a pinned tag and runs its own tests with `xcodebuild` on `macos-26`. No weights. Removed afterwards. | Yes or no, with the run link. If no, Lane B1 needs a real Mac; tell the owner at once. | CI | P0-1 | S | F |
| P0-12 | Ticket graph follows D4 and D5: edit the `Depends on` lines, rebuild `tickets.json`, add tickets for steps here that have none (MLX runtime, Beta gates, web), mark the merged V5, V6, V7 tickets. | `tickets.py validate` passes with V5-T01 Done and V4-T13 open. | Linux | none | S | C |

### Phase 1: safety and honesty

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P1-4 | **Start now.** Landing page truth pass: remove HIPAA, advisory board, SLP audit, outcome figure, insurance, encrypted sync, end-to-end encryption, eye-tracking; say local-only, pre-release, not a medical device; en and pt-BR; privacy notice; no fake-success form. Update `tests/landing.spec.js:143,150`. | `rg` finds none of those terms in `index.html` or `translations.js`; `npm test` and axe green on Linux. Live only after the merge into `main`. | Linux | none | M | C |
| P1-5 | **Start now.** Remove third-party runtime calls and the key (D18); delete `docs/POLLINATIONS_API.md`; update `tests/landing.spec.js:48`. | No `pk_` anywhere in the tree; a Playwright test sees no request outside the origin and pinned CDN. | Linux | with P1-4 | S | C |
| P1-1 | Symmetric polarity: `negationAdded` rule, count or scope comparison, English "no" before a content word (language passed into the policy), protected polarity, quantity and time words. | Must-reject inversion pairs for en and pt-BR all rejected; 0 violations on the adversarial set; no new golden false positives. | Linux, CI | P0-1 (L0, L1 green) | M | A |
| P1-2 | Input-aware safety rules; pt-BR emergency terms (192, 190, 193, SAMU); narrower diagnosis frames; a safety block never dead-ends. | Disclosure fixtures (self-harm, abuse, pain) give a faithful candidate or a specific message with speak-as-typed first. No copy implies the app contacts emergency services. | Linux, CI, Human | P1-1 | M | A |
| P1-3 | Speak-as-typed in every state; fragment as first card; neutral "AI model not installed" state. | Unit tests per state; one live-mode UI test shows no error on first use without a model. | Linux, CI | P0-2 | M | B |
| P1-6 | LLM-free urgent phrase sheet, en and pt-BR (V5-T04, V5-T06). | E2E-05b green; reachable in two taps; works in live mode without a model. | Linux, CI, Human | P0-2 | M | D |

### Phase 2: complete app without a model (Beta A)

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P2-1 | Pass the repository as `candidateSaving` in live composition. | Hosted test: live origins are not fake or placeholder when the store opens. | CI | P0-2 | S | A |
| P2-2 | Real Settings screen (speech, history, language, about and privacy); stored voice, rate and pitch applied to every speak path; hide Personalize until V5-T05. | Test fails if any live destination renders a placeholder; history-off stores no text. | CI | P2-1 | M | A |
| P2-3 | Resolve working language once (profile, else device locale); pass it to Communicate and Phrases; filter the seed bank. | pt-BR launch speaks and records pt-BR in the fake TTS log; every string on a live screen has a pt-BR value. | CI | P2-2 | S | A |
| P2-4 | Minimal first run: what it does and local-only, language, phrase bank. | E2E: shown once, skipped after relaunch. | CI, Human | P2-3 | M | A |
| P2-5 | One `SpeakAndRecord` use case for Communicate and Phrases; speech starts before the history write. | Ordering unit test; E2E-03 and E2E-04 stay green. | CI | P1-3 | M | B |
| P2-6 | Store work: schema baseline (D27), two-phase startup, trim by count, fetch limits, retention cap on activity and feedback rows, clear-history removes them. | Unit tests; a stored Beta A fixture opens in a migration test; launch metric recorded. | CI | P2-1 | M | C |
| P2-7 | Release hygiene (D15) plus a Release simulator build in CI. | Release binary has no `Fake*` symbols; test-mode flag ignored in Release. | CI | P0-2 | M | D |
| P2-8 | `PrivacyInfo.xcprivacy` (UserDefaults reason), `ITSAppUsesNonExemptEncryption`, backup default (D16), entitlements file. | Source-audit test; manifest present in the built bundle. | CI | P0-2 | S | E |
| P2-9 | Store-failure screen: typed text still speaks; reset offered. | Hosted test with a corrupt store. | CI | P1-3 | M | B |
| P2-10 | TTS interruption and route-change handling; largest Dynamic Type test for Communicate; disabled-button screenshot. | Unit and L5 tests green; screenshot in the CI artifact. | CI | P0-2 | S | F |
| P2-11 | Unsigned Release archive job; version from tag and run number. | Archive artifact on every `main` run. | CI | P2-7 | S | D |
| P2-13 | Keep deployment target 18.0 (D26); the simulator job also runs L3 on the lowest installed runtime (iOS 26.2). Record that iPadOS 18 is untested. | `project.yml` still says 18.0; both runtimes green; known limitations say 18.x is untested. | CI | P0-2 | S | E |
| P2-14 | Signed upload workflow (D30), manual trigger, on `main` only. | Without secrets it stops with a clear message; with them the build appears in TestFlight. | CI, Human | P2-11, H1 | S | D |
| P2-12 | Beta A gate: all of the above green; device checklist (mute switch, call interruption, Bluetooth route, largest text, VoiceOver, Switch Control, pt-BR); internal TestFlight build. | Checklist signed by the owner. | Device, Human | all P2 | S | - |

### Phase 3: real model, close V4

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P3-1 | Contract revision (D10); retry changes seed or temperature; drop `tone` if the UI does not use it. | Contract tests and fakes updated; Docker pre-check and CI green. | Linux, CI | P1-2 | M | A |
| P3-2 | ADR and model manifest schema with licence allowlist. | Validator rejects a non-commercial licence fixture. ADR marked pending H2. | Linux | none | S | B |
| P3-3 | Real `fetch.sh`: pinned revision, SHA-256 check, fail closed, cache path from an environment variable. | Passes against a local fixture server. No real download before H2. | Linux | P3-2 | S | B |
| P3-4 | `VocalisMLX` package and `MLXModelRuntime` (D9), loading from a local path only; chat template with the model's reasoning output switched off. | CI builds the app for device (unsigned) and simulator with the package linked; L3 to L5 unchanged; L0, L1 and the Linux pre-check do not resolve MLX; the zero-network test passes with the tokenizer library linked. | CI | P3-1, P0-11 | L | A |
| P3-5 | Weights on a hosted runner: fetch once, keep in the Actions cache, run one generation. | A run that generates text from cached weights, or a written reason why not. | CI | P3-4, P3-3, H2 | S | A |
| P3-6 | `RealModel` suite and quality eval over the 100 + 100 corpus, as a manual or nightly workflow. | L2 exits 0 with tests executed; every oracle verdict passes (D13). | CI, or a real Mac if P0-11 or P3-5 says no | P3-5 | M | A |
| P3-7 | Golden eval split and ratchet (D12, D13); the script fails on any FAIL verdict in the quality eval and on any drop in the regression run. | A lowered baseline fails CI; each metric fix has its own test. | CI (the harness is a hosted test) | P0-2 | M | C |
| P3-8 | `ModelLifecycleCoordinator`, a "loading model" UI state, and the Increased Memory Limit entitlement. | Fake-driven tests for load, memory warning, background, over-ceiling refusal. | CI, Human (capability on the App ID) | P3-1, P2-8 | M | D |
| P3-9 | Live wiring: real services when a verified artifact is on disk, else the no-model state. Gate rule added to `11-version-map.md`: no placeholder for a feature of the version. | CI: runtime selection tested with a fixture directory; the simulator always takes the no-model path. Device: one real generation, offline. | CI, Device | P3-4, P3-8, P1-1 to P1-3, H1 | M | A |
| P3-10 | Close V4: full ladder, all UI tests, golden regression and L2 green on one SHA; R review of V4-T04 and V4-T13; tag `v0.4.0-text-expand`. | `tickets.py set` accepts the run ID (P0-10); tag points at that SHA. | CI, Human | all P3 | S | - |

### Phase 4: breadth

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P4-1 | Required-ID list for the single UI run; move the network and log audits out of `run-v1..v4` and delete those runners. | L4 fails when any required V1 to V4 ID is missing. | Linux, CI | P0-2 | S | A |
| P4-2 | Test depth: package tests on the iPad simulator; minimum executed-test count per target; one logged retry. | UIKit-gated tests show as executed; a target that runs zero tests fails. | CI | P0-5 | S | B |
| P4-4 | V7 model manager, built first: registry, resumable download, quarantine and last-known-good, storage, modes, UI, E2E-07 on a local fixture server; download consent step in first run; privacy text and manifest name the download host and the disk-space API. | V7 gate green. | CI, Human | P0-12, P3-2, P3-3 | L | D |
| P4-7 | Beta B gate: a tester installs from TestFlight, downloads the model, gets candidates offline on an 8 GB iPad. | Device report with latency and peak memory; owner sign-off. | Device, Human | P3-10, P4-4, P2-14 | S | - |
| P4-3 | V5 remainder: persistence, Personalize hub, pt-BR prompt variants and eval, E2E-05 suite, review sheet. | V5 gate green; `v0.5.0` tagged only after P3-10. | CI, Human | P0-12, P3-1, P3-6 for the pt-BR eval | L | C |
| P4-5 | V6 speech, narrowed (D20): permission and localized usage text, capture, VAD, router, two CoreML adapters, transcript edit, temp audio TTL, E2E-06. | V6 gate green; WER on fixtures within `13` section 5 limits; microphone path checked on a device. | CI, Device, Human | P4-4, H2 | L | E |
| P4-6 | Organise code: split `ExpansionView` (677 lines), name test support by feature, one typed launch-config builder. | No behaviour change; all UI tests green. | CI | P2-5 | M | F |

### Phase 5: hardening and release

| ID | What | Acceptance | Where | Deps | Size | Lane |
|---|---|---|---|---|---|---|
| P5-1 | Export and import (V8-T02, T03). | E2E-08b and 08c green. | CI | P4-3 | L | A |
| P5-2 | Delete-all, app lock, file and backup protection (V8-T04, T05). | E2E-08d and 08e green; device audit done. | CI, Device | P2-6 | M | B |
| P5-3 | Diagnostics buffer, content-free logging, log audits for every version in CI. | A leaked fragment in logs fails CI. | CI | P4-1 | M | C |
| P5-4 | Thermal, memory and battery fallback tuned on device numbers (V8-T07). | NFR budgets met on an 8 GB iPad. | Device, Human | P3-8, P4-4 | M | D |
| P5-5 | Accessibility remediation; error, empty and offline states (V8-T08, T09). | E2E-08f green; 0 audit issues. | CI | P4-3 to P4-5 | L | E |
| P5-6 | `release.yml` on `v*` tags: reruns the ladder at that SHA with the Xcode Apple requires for upload, and refuses if the gate ticket is open. | A manual dry run is refused while the ticket is open. | CI | P0-10 | S | F |
| P5-7 | Docs: root README as front door, AGENTS.md iOS section, as-built architecture, privacy summary, known limitations, third-party notices, recovery runbook. | A new reader can build, test and find the status from the README. | Linux | P4 | M | G |
| P5-8 | RC: E2E-08 and 08g, all automated gates on one SHA. | Green run ID recorded. | CI | all P5 | S | - |
| P5-9 | Human gates H1 to H6, then tag `v1.0.0-mvp`. | Every "required for MVP tag" row in `14-human-gates.md` closed. | Human | P5-8 | - | - |
| P5-10 | App Store submission (H7), then public launch after the H8 pilot. | Owner sign-off. | Human | P5-9 | - | - |

## 4. What runs in parallel now

- At once, no dependency: P0-1, P0-6, P0-7, P0-12, P1-4 with P1-5, P3-2.
- As soon as the branch is pushed: P0-5, P0-11. As soon as L0 and L1 are green on CI: P1-1.
- After the first fully green run: P1-3, P1-6, P2-1, P2-7, P2-8, P2-10, P2-13, P3-7, P4-1 together.
- Single-writer files, one merge at a time: `AppEnvironment.swift`, `LiveComposition.swift`,
  `DestinationRootView.swift`, `ExpansionView.swift` and its view model, the guardrail files,
  `ios/project.yml`, `verify.sh`, `ios.yml`, `tickets.py`, `index.html` with `translations.js`.
- Critical path to Beta A: P0-1, P0-2, P1-3, P2-1 to P2-4, P2-12. It needs the owner only for
  H1 and the upload key.
- Critical path to Beta B: P3-1, P3-4, H2, P3-5, P3-6, P3-9, P3-10 alongside P4-4.

## 5. Not checked

- Nothing was built or run: no Swift tests, no `npm test`, no Docker run, no CI trigger.
- Whether the 13 unpushed commits pass anything. They merged contracts for V5, V6 and V7 before
  any CI run, so the first run tests all of it at once.
- Whether the repair fixes the L1 crash, and whether Xcode 26.6 has the
  `iPad-Pro-11-inch-M4-16GB` device type (`sim-setup.sh:7`). The iOS 26.4 runtime is listed.
- Whether this session may push branches other than `main-3ms7dd`, merge into `main`, or use the
  `xcode-27` label. Only the repository-level push check was run. Branch protection and Pages
  settings could not be read.
- Whether a hosted runner can run MLX (P0-11 exists to find out), and whether MLX links for the
  simulator without changes.
- Which Xcode Apple will require for uploads in 2027.
- Persistence code. D27 rests on the crash report and on the fact that nothing has shipped.
- Whether every live screen already has pt-BR strings; only the shell strings were seen.
- Model licences, the domain, the PayPal handle, App Store rules as currently enforced.
- Most review details on parser, ranker and TTS internals were taken as given. I confirmed the
  items in section 1, that history is recorded before speech (`ExpansionViewModel.swift:449`),
  and that speech uses the `.playback` audio category (`SystemSpeechEngine.swift:122`).

## 6. Needs the owner

In the order in which each one starts to block work.

1. **Merging into `main`: answered.** Agents may merge. Still recommended: protect `main`
   with the iOS and web checks required.
2. **Landing page facts and money.** Answered: the only landing page is the GitHub Pages one, so
   `vocalis.app` and its email address are not used. Still needed: confirm you own
   `paypal.me/vocalisapp`; say whether any removed claim can be proven; get legal review of the
   donation wording; choose a waitlist endpoint if you want a waitlist; approve the privacy
   notice text.
3. **Apple account and hardware (H1).** Paid Developer Program membership, team ID, bundle ID,
   an App Store Connect app record, an App Store Connect API key added to the repository
   secrets, the Increased Memory Limit capability on the App ID, and a physical iPad M1 or M2
   with 8 GB. Beta A cannot ship without these.
4. **Model approval and downloads (H2).** Approve one LLM (the docs' default is a
   `mlx-community/Qwen3-1.7B-4bit` class model, licence unverified) and the two STT artifacts,
   and allow weight downloads (size, host, where they are cached). Nothing is fetched before this.
5. **A real Mac, only if P0-11 or P3-5 says hosted runners cannot run MLX.** One you own, rent
   or register as a runner. Standard hosted runners cost nothing for a public repository.
6. **Minimum iPadOS (D26).** You said "keep to 19"; there is no iPadOS 19, so it stays 18.0.
   Confirm that, and accept that 18.x is not tested on CI, or name another version. Confirm the
   8 GB M1 baseline (OQ-002). Both end up in public statements.
7. **Quality thresholds.** If the real model misses the 90% retention or zero-violation
   thresholds after two prompt iterations, choose: another model, a changed threshold with
   written reasons, or 1.0 without AI expansion.
8. **Repository licence.** Choose it; the public repo has none.
9. **Human reviews.** Native pt-BR review (H3); manual VoiceOver and Switch Control audit (H5);
   a speech-language or safeguarding reviewer for urgent phrases and disclosure handling; the
   user and SLP pilot before public launch (H8).
10. **Release identity (H6, H7).** Model hosting, app name, icon, privacy policy and support
    URLs, App Store age-rating and AI answers. The app record and privacy policy URL are needed
    earlier, for an external Beta A.
11. **Privacy position.** Confirm or overrule the backup default (D16).
12. **Housekeeping, optional.** Delete the unused Pollinations key in your account; decide on
    the stale remote branches (`codex/*`) and whether `main-3ms7dd` is deleted after the merge.

## 7. Changed in revision 2

- Facts corrected: the working-tree changes and the V5, V6, V7 contracts are now merged locally
  and unpushed; the Pollinations key is publishable, not a leak; the iOS 26.4 runtime is on the
  runner; macOS minutes are free here; a hosted `xcode-27` image exists.
- Ordering fixed: push and PR first (P0-1 rewritten; old P0-3 and P0-4 are done locally and
  replaced by a cleanup step); landing page fix
  starts now; ticket graph fixed before any V5 to V8 status change (P0-12); MLX runner question
  answered in Phase 0 without weights (P0-11); model manager before V5 remainder and V6;
  Phase 4 builds no longer wait for the V4 tag.
- Blockers added: merge path to `main`, tool pin fragility, V3 E2E missing from CI, untested
  minimum OS (D26, P2-13), schema baseline (D27), MLX simulator limit (D28), memory
  entitlement, signing from CI (D30, P2-14), Beta B (D29, P4-7), device checklist at Beta A.
- Verification moved to where it can happen: real generation in the app is Device, not CI;
  the 90% oracle is judged on the real model, not on the scripted fake.
- Cut: gate-summary file format, JSON corpus conversion, self-hosted font, moving web docs,
  coverage report and requirement matrix, streamed candidates and prefix caching, the
  per-version E2E manifest. D2 no longer blocks package and web fixes on the simulator.
