# Human queue

Pending human items. The swarm keeps working; a ticket whose automated part is complete is `Done-Pending-Human` and downstream tickets treat it as satisfied. All items must close before `v1.0.0-mvp`.

| ID | Item | Ticket | Status |
|---|---|---|---|
| H1 | Apple Developer signing identity and a signed development build launched on a physical iPad M1/M2 | V0-T06 | Pending |
| H2 | Approve model choices and licenses | V4/V7 | Pending (defaults in use) |
| H3 | Native pt-BR review of UI strings, seed phrases, prompt outputs | V5 | Pending |
| H4 | Lane B2 physical-iPad runs (latency, thermal, battery, soak, memory) | V3–V8 gates | Pending |
| H5 | Lane C manual VoiceOver and Switch Control audit | V8 | Pending |
| H6 | Hosting URL for model artifacts | V7 | Pending |
| H7 | Bundle ID, app name, icon, App Store Connect record, privacy policy URL | V8 | Pending (not required for MVP tag) |
| H8 | AAC user and SLP pilot, dysarthric model decision | Post-V8 | Pending (public launch only) |
| H9 | Owner's signature on a device gate | V9 (P4-7) | Pending |
| H10 | Safety or speech-language review of tips, ready sentences and rules | V9 (P4-3) | Pending |
| H11 | Legal review | V9 (P4-3) | Pending |
| H12 | Advisers and user review | V9 (P3-11, P4-3) | Pending |

Register: `docs/vocalis-ipad/14-human-gates.md`. Regenerate after each state change.
