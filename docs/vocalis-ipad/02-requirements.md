# 02 — Requirements

Requirement IDs are stable. Priorities: P0 = MVP, P1 = Beta/public launch, P2 = future. Every requirement needs design, implementation, and test mapping.

## 1. Functional Requirements

### A. Onboarding and Setup

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-001 | P0 | First-run onboarding explains local-only processing, model storage, and permissions in plain language. | User sees privacy summary and storage estimate before download. |
| FR-002 | P0 | User can choose primary language from supported set. | Language choice persists and configures STT/TTS defaults. |
| FR-003 | P0 | User can download, pause, resume, verify, and delete local models. | Progress, size, status, checksum/verification state, and offline-ready state are visible. |
| FR-004 | P0 | App provides an offline readiness indicator. | Indicator shows Ready only when STT, LLM, TTS and required phrase data are locally available. |
| FR-005 | P0 | User can access the app core without creating an account or connecting to a server. | Airplane-mode first launch after model install reaches input screen. |
| FR-006 | P0 | User can set a display name and optional communication preferences. | Profile saves locally and can be edited/deleted. |
| FR-007 | P0 | User can choose accessibility setup (large targets, high contrast, reduced motion, VoiceOver guidance). | Settings apply immediately and persist. |
| FR-008 | P0 | User can import/export a local profile bundle. | Export creates file via Files/AirDrop; import validates format and asks confirmation. |

### B. Input

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-010 | P0 | User can type or paste a text fragment. | Input submits with keyboard button, return, or explicit action; empty input rejected. |
| FR-011 | P0 | User can select a phrase from local phrase bank to speak immediately. | Phrase plays TTS and appears in history. |
| FR-012 | P0 | User can clear/cancel input and current generation. | Cancel stops STT/LLM/TTS promptly without crash or stale result. |
| FR-013 | P0 | User can capture speech using push-to-talk. | Press/release flow records locally, shows recording state, and transcribes after stop. |
| FR-014 | P0 | App supports live/segmented speech capture with VAD. | Silence segments stop or split capture without requiring manual stop. |
| FR-015 | P0 | User can edit transcript before expansion. | Edited transcript is used for expansion and optionally saved as correction. |
| FR-016 | P0 | User can choose language before or during speech input. | Supported STT language routing follows selection. |
| FR-017 | P2 | User can use quick-select keywords or pictograms as fragment input. | Selecting symbols builds local fragment string shown before expansion. |
| FR-018 | P2 | App supports external switch or eye-gaze keyboard input. | Standard focus/selection events can drive input and candidate selection. |
| FR-019 | P2 | App supports camera/photo symbol capture. | Image stays on-device; extracted symbols/labels feed fragment input. |
| FR-020 | P0 | App displays permission-denied guidance when microphone access unavailable. | Clear recovery path to Settings and fallback to text input. |

### C. Speech-to-Text

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-021 | P0 | App performs all speech recognition locally with no audio upload. | Network capture/log inspection shows no audio request during transcription. |
| FR-022 | P0 | Primary STT for pt-BR is a dedicated Brazilian Portuguese fine-tuned Parakeet CoreML or approved equivalent; other European languages use Parakeet TDT 0.6B v3 CoreML. | Model loads on supported iPad and transcribes test corpus with pt-BR routing and language-specific model selection. |
| FR-023 | P0 | App supports a local fallback if primary STT fails to load or confidence is low. | Fallback model or text input path activates with user-visible status. |
| FR-023A | P0 | App provides Portuguese (Brazil) as first-class input/output locale throughout onboarding, STT, UI, phrase bank, and TTS. | User can select pt-BR on first run and complete P0 flows in Portuguese. |
| FR-024 | P0 | App provides English-only small STT option (Fluid Speech Mini CoreML or approved equivalent). | Toggle/model selection restricts to English and reports model size. |
| FR-025 | P0 | App supports accuracy fallback via Whisper Large v3 Turbo CoreML when device supports memory budget. | Fallback is gated by device check and can be disabled. |
| FR-026 | P0 | App detects language where model supports it and routes accordingly. | Auto mode selects matching STT language or reports unsupported language. |
| FR-027 | P0 | App exposes transcript confidence or uncertainty state. | Low-confidence state shows warning and offers edit/retry/fallback. |
| FR-028 | P0 | App supports push-to-talk windows and segmented audio within model limits. | Audio longer than max window is segmented and stitched deterministically. |
| FR-029 | P1 | App supports dysarthric fine-tuned STT checkpoint. | Pilot checkpoint shows measured WER/CER improvement on target cohort. |
| FR-030 | P0 | App never blocks UI thread during transcription. | UI animates/responds while inference runs; cancellation works. |

### D. Fragment Expansion and Candidates

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-031 | P0 | App expands fragment into at least one fluent candidate sentence using local LLM. | Candidate appears within latency budget on supported device. |
| FR-032 | P0 | App shows original fragment/transcript alongside or accessible from candidate view. | User can compare input and generated output. |
| FR-033 | P0 | App provides 2–3 distinct candidates by default when model permits. | Candidates differ meaningfully in phrasing while preserving intent. |
| FR-034 | P0 | User can select a candidate for TTS or copy. | Selection marks active utterance and plays audio. |
| FR-035 | P0 | User can edit a candidate before speaking. | Edit saves locally and edited text becomes output. |
| FR-036 | P0 | Candidate generation applies selected tone/style preset. | Presets casual, formal, concise, warm, witty alter output consistently in eval. |
| FR-037 | P0 | App supports urgent mode producing short, direct, safe output. | Urgent mode returns shorter output and skips decorative phrasing. |
| FR-038 | P0 | App supports explicit meaning-preservation guardrails. | Eval set shows no added facts/commitments; violations tracked. |
| FR-039 | P0 | App supports retry/regenerate. | Retry creates new candidates without losing original fragment. |
| FR-040 | P0 | User can provide feedback (good/bad/edit) stored locally. | Feedback updates local preference signals; no network transmission. |
| FR-041 | P2 | App learns preference ranking locally from accepted/edited candidates. | Recommendation changes are traceable and resettable. |
| FR-042 | P2 | App supports conversation continuity with recent utterance context. | Follow-up fragment can reference previous turn within bounded context. |
| FR-043 | P0 | App provides emotion/tone markers or hints. | Hint is text + icon, not color alone; can be disabled. |
| FR-044 | P0 | App provides quick-wit/short expressive alternatives. | Toggle adds playful candidate(s) without overriding core intent. |
| FR-045 | P0 | App prevents generating output when input empty or unsafe prompt policy requires stop. | Empty input no-op; policy stop shows safe fallback message. |

### E. Personalization

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-046 | P0 | User can create/edit style presets. | Preset fields include tone, length, formality, emoji/no-emoji preference. |
| FR-047 | P0 | User can add/edit/delete phrase bank items. | Changes persist offline and appear in quick phrase UI. |
| FR-048 | P0 | User can mark favorites. | Favorites accessible from main communication screen. |
| FR-049 | P0 | User can define custom vocabulary/names/pronunciations. | Custom words are available to prompt and TTS hints. |
| FR-050 | P0 | User can define context presets (home, school, work, clinic, restaurant). | Selecting preset injects bounded context into prompt. |
| FR-051 | P0 | User can reset personalization data independently from history. | Reset removes profile learning and restores defaults after confirmation. |
| FR-052 | P2 | User can select custom partner profile for style adaptation. | Partner context changes prompt and is stored locally only. |
| FR-053 | P0 | User can see and edit what the app learned about them. | Learned preferences screen shows editable items with delete. |
| FR-054 | P0 | Style/profile changes take effect at next generation. | No app restart required. |
| FR-055 | P2 | App supports optional voice profile for TTS. | Only available with explicit consent and local-only storage. |

### F. Output and Speech

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-056 | P0 | App speaks selected candidate via local TTS. | Audio plays offline, can stop/replay, respects volume. |
| FR-057 | P0 | App allows output rate/pitch/voice selection from system-supported voices. | Settings persist and apply to playback. |
| FR-058 | P0 | App shows speaking state and cancel control. | TTS can be interrupted immediately. |
| FR-059 | P0 | App supports large-text presentation mode for face-to-face communication. | Output text fills readable card; rotates/landscape supported. |
| FR-060 | P1 | App supports quick-swipe/candidate switching with large hit targets. | Gesture or button works; accessible alternatives exist. |
| FR-061 | P0 | App supports urgent mode TTS with shortened utterance. | Urgent output is concise and plays reliably. |
| FR-062 | P2 | App supports custom pronunciation lexicon. | Lexicon entries affect local TTS. |
| FR-063 | P0 | App retains output history locally. | Last N sessions available unless user disables history. |

### G. History and Organization

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-064 | P0 | User can view recent utterances. | History is ordered by time and searchable locally. |
| FR-065 | P0 | User can delete individual history entries. | Deletion immediate and confirmed where appropriate. |
| FR-066 | P0 | User can disable history storage. | Disabled mode does not persist utterance text. |
| FR-067 | P0 | User can save an utterance as phrase bank item. | Saved item appears in phrase bank and favorites. |
| FR-068 | P0 | User can recover deleted phrase bank items during session or via undo. | Undo works for accidental deletion. |
| FR-069 | P0 | User can search phrase bank and history by text/tag. | Query returns local matches quickly. |

### H. Model Management, Offline, and Storage

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-070 | P0 | Models are stored locally with version and checksum metadata. | Model manager displays versions and verification state. |
| FR-071 | P0 | App verifies model integrity before loading. | Corrupt model is rejected; re-download path offered. |
| FR-072 | P0 | App works offline after required models installed. | Airplane mode: STT, LLM, TTS, phrase bank, history work. |
| FR-073 | P0 | App exposes storage usage and free-space check before download. | Insufficient space blocks download with clear guidance. |
| FR-074 | P0 | App supports model rollback to previous verified version. | Last-known-good model can be restored locally. |
| FR-075 | P1 | App optionally supports bundled fallback model. | If bundled, first-run offline text expansion works without download. |
| FR-076 | P0 | App clears temporary audio/transcript buffers after use according to retention policy. | Temp files expire and are removed on session end. |
| FR-077 | P0 | App reports thermal/battery state and suggests lighter model if needed. | Thermal state visible and fallback policy can switch. |
| FR-078 | P0 | App allows disabling model auto-updates. | Manual update mode persists. |
| FR-079 | P2 | App supports peer-to-peer local model transfer if approved. | Transfer verified by checksum and never requires server. |

### I. Privacy, Consent, Export, and Deletion

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-080 | P0 | No audio, transcript, profile, or history leaves device without explicit user action. | Network audit shows no automatic outbound product data. |
| FR-081 | P0 | App has local data deletion for session, history, phrase bank, profile, and all data. | Deletion removes database entries and files; confirmation shown. |
| FR-082 | P0 | App stores no required account. | App works without login/email/phone. |
| FR-083 | P0 | User can export data in documented local format. | Export includes manifest, schema version, and chosen data classes. |
| FR-084 | P0 | User can import exported data with validation and preview. | Invalid/unsupported bundle rejected safely; no partial corruption. |
| FR-085 | P2 | Caregiver/clinician sharing requires explicit user consent and local transfer. | Sharing UI explains what is shared and revocable on device. |
| FR-086 | P0 | App provides plain-language privacy summary. | User can review permissions, storage, and network behavior. |
| FR-087 | P0 | App supports optional app lock via device authentication. | Enabling lock requires passcode/biometric; disabling requires auth. |
| FR-088 | P2 | App supports encrypted local export. | Export requires passphrase or device key; import verifies integrity. |
| FR-089 | P0 | App logs local-only diagnostics without content by default. | Diagnostics never include raw audio/transcripts unless user explicitly exports. |
| FR-090 | P0 | User can disable candidate/transcript caching. | No text persistence for disabled classes. |

### J. Accessibility and Safety

| ID | Priority | Requirement | Acceptance Criteria |
|---|---|---|---|
| FR-091 | P0 | All primary controls have accessible labels, roles, hints, and focus order. | VoiceOver can complete input, select candidate, play TTS, delete history. |
| FR-092 | P0 | Touch targets meet minimum 44x44 pt and primary communication actions are larger. | Audit passes; primary controls >= 56 pt preferred. |
| FR-093 | P0 | App supports Dynamic Type and large text without truncating critical content. | Layout test passes at largest accessibility sizes. |
| FR-094 | P0 | App supports Voice Control / Switch Control / full keyboard focus. | Core flows operable without touch. |
| FR-095 | P0 | App respects Reduce Motion and offers high contrast. | Motion removed/reduced; contrast verified. |
| FR-096 | P0 | App never relies on color alone for mood/status. | Icons/text accompany all color cues. |
| FR-097 | P0 | App presents clear safe fallback when AI unavailable. | User can still use phrase bank and type output. |
| FR-098 | P0 | App provides emergency/urgent phrase path independent of LLM. | Curated urgent phrases play without model inference. |
| FR-099 | P0 | App prevents hidden alteration of user-authored text. | User edit shown as authored/selected, not regenerated silently. |
| FR-100 | P0 | App provides local audit/activity view of model actions without cloud logging. | User can see selected model, local timestamp, and failure status. |

## 2. Non-Functional Requirements

### Performance and Resource Budgets

| ID | Requirement | Target / Acceptance |
|---|---|---|
| NFR-001 | Full expansion latency on target M1/M2 iPad (short fragment, 4-bit 1–3B model, warm cache) | First token < 800 ms; complete 2–3 candidates < 2.5 s; stretch < 1 s total for UI-ready first candidate |
| NFR-002 | STT latency | Push-to-talk short utterance (<10 s) transcription ready < 1 s after release on target device; streaming first partial < 500 ms when supported |
| NFR-003 | TTS start latency | Playback begins < 300 ms after selection for cached/system voice |
| NFR-004 | Peak app memory | Stay within device budget with safety margin; no jetsam crash on 8 GB iPad; define measured ceiling per model |
| NFR-005 | Sustained thermal performance | 30-minute mixed session without severe throttling or forced model unload; fallback policy documented |
| NFR-006 | Battery | Measure %/hour per model/mode; set device-specific budget before release |
| NFR-007 | App launch to ready screen | < 2 s warm launch, < 5 s cold launch excluding model first compile |
| NFR-008 | Storage | Display actual model + data footprint; free-space check before download |

### Reliability and Availability

| ID | Requirement | Target / Acceptance |
|---|---|---|
| NFR-010 | Offline core operation | 100% of core flows work with no network after model install |
| NFR-011 | Crash-free sessions | >= 99.5% in beta, >= 99.9% release target |
| NFR-012 | Graceful model failure | Missing/corrupt/OOM model leads to fallback or usable manual path, never blank screen |
| NFR-013 | Cancellation safety | Cancel mid-STT/LLM/TTS leaves consistent state, no stale playback |
| NFR-014 | Data integrity | Atomic writes for profile/history; no corruption after force quit |
| NFR-015 | Model integrity | Checksum verification before every load; failed verify quarantines model |

### Security and Privacy

| ID | Requirement | Target / Acceptance |
|---|---|---|
| NFR-020 | No automatic network transfer of user content | Network audit confirms zero unsolicited content upload |
| NFR-021 | Encryption at rest for sensitive local data where supported | App data protection class set; keys protected by Keychain/Secure Enclave; documented limitations |
| NFR-022 | Least privilege | Microphone permission requested only on first speech use; no contacts/photos unless feature requires |
| NFR-023 | Safe logs | No raw audio, transcript, or personal data in system logs by default |
| NFR-024 | Secure model download | HTTPS + checksum + metadata validation; no arbitrary executable code from model repo |
| NFR-025 | Deletion completeness | Delete-all removes database, caches, temp audio, model-derived user data; models can be separately deleted |
| NFR-026 | Privacy disclosure | App explains local-only behavior and model download network use accurately |
| NFR-027 | No silent telemetry | No analytics/crash SDK enabled without explicit opt-in and clear data description |

### Accessibility

| ID | Requirement | Target / Acceptance |
|---|---|---|
| NFR-030 | Accessibility standard | WCAG 2.2 AA-equivalent for native app where applicable; Apple accessibility APIs used correctly |
| NFR-031 | Motor accessibility | Core communication flow usable with Switch Control and one-switch scanning |
| NFR-032 | Vision accessibility | VoiceOver and large text complete all P0 flows |
| NFR-033 | Cognitive accessibility | Consistent layout, plain language, minimal choices per step, clear status feedback |
| NFR-034 | Hearing accessibility | Visual text for all spoken output/status; caption/TTS state visible |
| NFR-035 | Motion/vestibular | Reduce Motion honored; no essential information conveyed by animation |
| NFR-036 | Color/contrast | Minimum contrast verified; status uses text/icon plus color |

### Compatibility and Maintainability

| ID | Requirement | Target / Acceptance |
|---|---|---|
| NFR-040 | Device target | iPad M1/M2 or newer, 8 GB+ recommended for primary models; minimum OS set by runtime (target iPadOS 18+) |
| NFR-041 | Orientation/layout | Portrait and landscape, Stage Manager/window resize where supported |
| NFR-042 | Localization | UI strings externalized; MVP locales en + pt-BR (pt-BR first-class); es/de/it remain post-MVP P1; RTL readiness for future |
| NFR-043 | Model abstraction | Runtime and model are behind protocol; swap without UI rewrite |
| NFR-044 | Testability | Core logic deterministic unit-testable; model interfaces mockable |
| NFR-045 | Observability local-only | Local diagnostics ring buffer with no content by default |
| NFR-046 | Schema migration | Local data schema versioned; migrations tested |
| NFR-047 | Accessibility regression | Automated accessibility checks + manual assistive tech test in CI/release gates |
| NFR-048 | License compliance | Model licenses recorded in app/legal attribution; redistribution terms verified |

### Clinical and Ethical

| ID | Requirement | Target / Acceptance |
|---|---|---|
| NFR-050 | Non-diagnostic positioning | UI/marketing do not claim diagnosis, treatment, or clinical replacement |
| NFR-051 | Meaning preservation | Human evaluation shows low unsupported-addition rate on representative fragments |
| NFR-052 | Co-design | Pilot includes AAC users, caregivers, and SLP input before public launch |
| NFR-053 | Consent | Any caregiver/clinician sharing requires explicit, recorded local consent |
| NFR-054 | Transparency | User can identify AI-generated candidate versus authored phrase |
| NFR-055 | Emergency clarity | Urgent path uses curated phrases and does not depend on generative model |

## 3. Traceability Notes

- `03-system-architecture.md` maps requirements to components.
- `04-on-device-ai.md` maps AI-related requirements to models/runtimes.
- `06-ux-accessibility.md` maps interaction requirements to screens.
- `07-testing-validation.md` defines verification methods and gates.
- `08-implementation-roadmap.md` maps requirements to phases and epics.
