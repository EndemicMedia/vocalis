# 14 — Human Gates and Autonomy Boundaries

The swarm does everything it can without you. These items need a person, an account, or a physical device. For each one the swarm keeps going with a safe fallback and records the item as pending.

## 1. Rule

A ticket flagged `needs_human` in `tickets/tickets.json` is finished by the swarm up to the human step, then set to `Done-Pending-Human`. Downstream tickets treat `Done-Pending-Human` as satisfied, so work is never blocked on you. Pending items are listed in `docs/vocalis-ipad/evidence/human-queue.md`, which the dispatcher regenerates.

Tag policy:
- **Version tags `v0.0.0-empty` to `v0.7.0-offline`** are created when every automated gate (L0 to L5, Lane B1) is green. Human items for that version stay in the human queue.
- **`v1.0.0-mvp`** is created only after every item in this document marked "required for MVP tag" is closed.

## 2. Register

| ID | Gate | Needed when | What the swarm does meanwhile | What you do | Required for MVP tag |
|---|---|---|---|---|---|
| H1 | Apple Developer account, signing identity, provisioning for a physical iPad | First device build (V0-T06 onward) | Builds and tests on simulator; produces an unsigned archive and a signing checklist | Add team ID and signing in Xcode once; connect a physical iPad M1/M2 | Yes |
| H2 | Approve model choices and licenses (OQ-003, 004, 008, 019, ADR-003) | By V4 and V7 | Uses the defaults in `13-repo-and-toolchain.md`; records license text and revisions in manifests | Confirm or change the model list and redistribution terms | Yes |
| H3 | Native pt-BR (and later es/de/it) review of UI strings, seed phrases, prompt outputs | V5 | Writes strings and seeds; runs language-ID and rule checks; marks `needs-native-review` | Review a generated review sheet | Yes for pt-BR |
| H4 | Lane B2: physical iPad runs (latency, thermal, battery, 30-minute soak, memory) | V3 to V8 gates | Runs the same scripts on the Mac host (Lane B1) and simulator; leaves ready-to-run device scripts | Run `scripts/e2e/device-gate.sh` with the iPad connected and share the report | Yes |
| H5 | Lane C: manual VoiceOver and Switch Control audit of P0 flows | V8 | Runs automated accessibility audit, screenshot review, checklists | Do the 30-minute guided audit using a generated script | Yes |
| H6 | Hosting URL for model artifacts if not using Hugging Face directly | V7 | Uses pinned Hugging Face revisions and local fixture server for tests | Approve the hosting choice | Yes |
| H7 | Bundle ID, app name, icon, App Store Connect record, privacy policy URL | V8 | Uses placeholders; generates privacy nutrition-label inputs and attribution file | Provide real IDs and assets | No (post-RC) |
| H8 | AAC user and SLP pilot, dysarthric model decision | Post-V8 | Nothing | Run the pilot | No (public launch only) |
| H9 | Owner's signature on a device gate (latency, memory, heat, long session) | Plan P4-7 and each mode release | Keeps Quick and Live out of Release | Run the device session and sign the report | Yes |
| H10 | Safety or speech-language reviewer: tips, ready sentences, rule tables, Quick and Live | Before any outside tester | Ships only to the owner and named internal testers | Name the reviewer; answer the findings | Yes |
| H11 | Legal review: open microphone, tone readings, summaries, consent and notice text | Before any outside tester | No "school"/"work" copy, no feelings from the voice, summaries out of backup | Engage a lawyer | Yes |
| H12 | Advisers and user review (neurodivergent adults, one speech-language professional) | Before 1.0 | Readings labelled "probably" | Recruit them | Yes |

## 3. Escalation to a person

Set a ticket `Blocked` with a human question only when all of these hold: it is not in the register above, two re-plans by A0 failed, and no fake or default can unblock it. The dispatcher writes the question and options into `evidence/human-queue.md`. All other failures stay inside the swarm.

## 4. Evidence you receive

Per version: `docs/vocalis-ipad/evidence/Vn/` with the `.xcresult` summaries, screenshots, quality-oracle reports, and the human checklist. You read one summary file, not logs.
