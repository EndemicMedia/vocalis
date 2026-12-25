# Post-MVP Backlog (after `v1.0.0-mvp`)

Requirements not covered by V0–V8 tickets. Not part of the MVP gate. Convert to versioned tickets after the V8 release candidate. IDs refer to `../02-requirements.md`.

## P1 — Public-launch candidates (decide: deliver or explicitly defer)

| Item | Requirements | Notes |
|---|---|---|
| Dysarthric fine-tuned STT evaluation, Core ML conversion, ship/no-ship decision | FR-029, OQ-006, ADR-005 | Needs consented pilot data; gate for public launch |
| Quick-swipe candidate switching | FR-060 | Explicit buttons remain the accessible default |
| Optional bundled tiny fallback model | FR-075, OQ-007 | Only if App Store review allows |
| es/de/it UI localization | NFR-042 | String catalogs only; base Parakeet STT already routes these languages |
| AAC user/caregiver/SLP pilot | NFR-052, OQ-016 | Local-first, consented pilot handling |

## P2 — Future

| Item | Requirements |
|---|---|
| Pictogram / symbol board input, camera symbol capture | FR-017, FR-019 |
| Dedicated external switch / eye-gaze accessory integration | FR-018, OQ-015 |
| Automatic local preference ranking | FR-041, OQ-014 |
| Conversation continuity (recent turns) | FR-042 |
| Custom partner profile, custom pronunciation lexicon | FR-052, FR-062 |
| Personalized TTS / voice preservation (consent, security review; no voice cloning) | FR-055 |
| Optional encrypted peer-to-peer sync / model transfer | FR-079 |
| Caregiver/clinician sharing with recorded consent | FR-085, NFR-053, OQ-011 |
| Passphrase-encrypted export | FR-088 |
| Qwen3-ASR broader multilingual STT | `../04-on-device-ai.md` |

## Moved past 1.0 by plan 16 (D31, D20, D35)

Profile export/import, app lock, learned preferences, MLX model path and model manager, Parakeet and
other STT adapters, Sound strip, tier C.

## Public launch gate

See `../07-testing-validation.md` section 12.
