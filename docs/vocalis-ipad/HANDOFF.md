# Handoff — state at 2026-12-22

## Goal

Vocalis: native iPad AAC app (SwiftUI, all inference on device, no backend) that turns
speech/text fragments into fluent utterances for people with speech disabilities.
Objective: deliver the MVP, `v1.0.0-mvp` (V0 to V8), working the ticket board with all
automated gates green. All work stays on `main`.

Read first: `README.md`, `11-version-map.md`, `12-swarm-operating-protocol.md`,
`13-repo-and-toolchain.md`, `14-human-gates.md`, `tickets/README.md`.
Status lives in `tickets/state.json` (`python3 scripts/swarm/tickets.py report|ready|set|validate`).

## Where we are

- V0 to V3 done and tagged (up to `v0.3.0-speak`). One human item per version pending.
- V4: T01 to T12 complete. **V4-T13 (gate) is In Progress and cannot close yet.**
  `v0.4.0-text-expand` is NOT tagged.
- V5 to V8 not started.

## Last session

- V4 E2E run on `main`: 14 passed, 1 failed
  (`E2E04dInputValidationTests/testEmptyAndWhitespaceInputAreNoOps`, "Submit must be disabled").
- Cause: `d15b7f6` removed `.disabled(!viewModel.canSubmit)` to pass the contrast audit.
- Fixed: `.disabled` restored, disabled state uses `secondary`/`onSecondary` colors through
  `UndimmedButtonStyle`; E2E-04d now appends text (replacing lost keyboard focus).

## Fix verification

- E2E-04d and `AccessibilitySmokeTests`: 8 of 8 pass.
- `scripts/ci/verify.sh L0 L1`: pass. L3, L4, L5 and the full V4 E2E suite not rerun.
- `npm test` (static web page): 13 pass, 4 skipped, 1 fail
  (`tests/landing.spec.js` console errors: HTTP 401 responses; web files unchanged).

## Next tasks (in order)

1. [x] Submit button: E2E-04d and `AccessibilitySmokeTests` pass.
2. [ ] Narrow the audit exclusion in `ios/VocalisUITests/AccessibilitySmokeTests.swift`:
   `d15b7f6` drops `.dynamicType` for every screen; ignore it only for `expansion-submit`.
3. [ ] `d15b7f6` added `.navigationTitle` while the header still shows the same title
   (read twice by VoiceOver; from code review, not checked on screen). Keep one.
4. [ ] Full gate: `bash scripts/ci/verify.sh L0 L1 L3 L4 L5`, `bash scripts/e2e/run-v4-e2e.sh`,
   `bash scripts/e2e/run-v4-golden-eval.sh`. Record exit codes in `evidence/V4-T13.md`.
5. [ ] Lane B1 real-model gate: add the MLX Swift package and a `RealModel` test suite,
   implement `scripts/models/fetch.sh` (a stub today), then `scripts/ci/verify.sh L2` and
   `scripts/e2e/device-gate-v4.sh` (exits 3 BLOCKED today). A green L2 currently proves
   nothing: it skips when there are no RealModel tests. Ask the user before downloading weights.
6. [ ] Golden eval: content-word retention 82.8% (needs at least 90%), 3 guardrail false
   positives, corpus is 12 en + 12 pt-BR (spec: at least 100 per language before V4 closes).
7. [ ] V4-T04 R review is still "deferred to gate batch"; V4-T13 needs R APPROVE.
8. [ ] Then set V4-T13 `Done-Pending-Human`, update `evidence/human-queue.md`, tag
   `v0.4.0-text-expand`, start V5 (`tickets/V5-personalization-ptbr.md`).
   V5 also needs the `AppSettings` TTS fields left over from V3-T06.

9. [ ] Web: fix the 401 console errors that fail `npm test`.

## Human gates (pending)

`evidence/human-queue.md`: H1 signing and physical iPad, H2 model and license approval,
H3 pt-BR review, H4 device runs, H5 manual VoiceOver/Switch Control, H6 to H8 release items.

## Notes

- GitHub Actions has not validated this work; local `verify.sh` is the CI of record.
- Task worktrees and `swarm/*` branches are local only and already merged into `main` by
  the version gates; they are not needed to continue.
- Toolchain: Xcode 27, `export PATH="/opt/homebrew/bin:$PATH"`. Keep logs under `build/`.
