# 05 — Data, Privacy, and Security Architecture

## 1. Privacy Principles

1. **Local by default** — no backend server, account, cloud inference, or automatic telemetry.
2. **Data minimization** — store only what is needed for communication, personalization, and user-requested history.
3. **User ownership** — user can inspect, export, and delete local data.
4. **No hidden learning** — personalization is visible and resettable; model training on user data never happens silently.
5. **Content protection** — audio, transcripts, candidates, and profile data are sensitive and must not appear in logs or analytics by default.
6. **Explicit network boundary** — network only for model downloads/updates and user-initiated transfer.

## 2. Data Classification

| Class | Examples | Sensitivity | Storage | Default retention |
|---|---|---|---|---|
| Audio buffers | Live microphone PCM, temp recordings | Critical | Memory/temp file only | Discard after STT/cancel; never persist raw audio by default |
| Transcripts | STT result, edited transcript | High | App DB optionally | Follow history setting; temp buffer short TTL |
| Utterances | Selected candidates, spoken phrases | High | History DB if enabled | User-controlled; default local history unless disabled |
| Profile | Name, style presets, context presets, vocabulary | High | Local DB/file | Until user deletes/reset |
| Phrase bank | Favorites, saved phrases, tags | High | Local DB/file | Until user deletes |
| Consent records | Sharing/export consent state | Medium | Local DB | Retain while relevant; audit local |
| Model files | Weights, tokenizer, config | Public/derived | Application Support | Until user deletes/updates |
| Model registry | checksums, versions, URLs | Low | Local DB/file | Until model removed |
| Diagnostics | timings, error codes, device state | Low if content-free | Local ring buffer | Short retention or user clear |
| Exported bundles | User-selected data | High | User-chosen Files location | Managed by user |

## 3. Data Model (Logical)

### UserProfile
- id
- displayName (optional)
- primaryLanguage
- supportedLanguages
- createdAt/updatedAt
- accessibility settings reference
- historyEnabled
- appLockEnabled
- consent flags

### StyleProfile
- id, name
- tone (`casual`, `formal`, `warm`, `concise`, `witty`, custom)
- lengthPreference
- formality
- emojiAllowed
- customInstructions (bounded)
- isDefault
- updatedAt

### PhraseBankItem
- id
- text
- tags
- favorite
- category
- language
- createdAt/updatedAt
- source (`authored`, `savedFromUtterance`, `imported`)

### VocabularyItem
- id, term, pronunciationHint, category, language, updatedAt

### ContextPreset
- id, name, description, boundedContextText, language, updatedAt

### ConversationSession
- id, startedAt, endedAt, contextPresetID
- ordered utterances

### Utterance
- id, sessionID
- inputText (original fragment)
- inputSource (`text`, `speech`, `pictogram`, `phraseBank`, `imported`)
- selectedText
- editedText (optional)
- wasEdited
- candidates (optional transient or bounded)
- modelID/version, STT modelID/version
- styleProfileID
- createdAt
- spokenAt

### ModelRecord
- descriptor fields: id, role, version, runtime, format, languages, sizeBytes, checksum, sourceURL, license, installState, verificationState, installPath, lastUsedAt

### ConsentRecord
- id, subject, scope, grantedAt, revokedAt, localSignature/note

### DiagnosticsEvent
- id, timestamp, eventType, durationMs, memoryState, thermalState, errorCode, modelID (no raw content)

## 4. Storage Architecture

### Primary store
- SwiftData/SQLite database in app container.
- Store entities above with schema version.
- Migrations are tested and forward-only; corrupt DB recovery path documented.

### File storage
- Model artifacts under Application Support/models/<model-id>/<version>/.
- Temp audio under caches/tmp with short TTL and file protection.
- Export bundles generated in temp directory, moved to user-selected Files destination via document picker/share sheet.
- No model files in Documents visible by default.

### Key and encryption management
- Use iOS Data Protection for app container files (e.g., complete protection where possible; background download exceptions handled carefully).
- Store encryption keys in Keychain; use Secure Enclave-backed keys where feasible.
- Sensitive DB fields or export bundles can be encrypted at application layer with per-install key.
- App lock optional via LocalAuthentication; app lock gates UI access, not a replacement for OS device passcode.
- Document data protection classes and limitations honestly in privacy docs.

### Backup/iCloud
- Decide whether user data participates in iCloud/iTunes backup.
- Default recommendation: exclude model files (large, re-downloadable) from backup; include user data only if user opts in or document OS default behavior clearly.
- Export/import is the explicit sharing mechanism; no CloudKit sync in MVP.

## 5. Network Boundary and Threat Model

### Assets
- Audio and transcripts
- Communication history and phrase bank
- Personal profile and vocabulary
- Model files and integrity metadata
- Local encryption keys

### Trust boundaries
- iPad app sandbox vs iOS system
- App vs model distribution server (untrusted network, HTTPS + checksum)
- App vs user-selected export destination (Files/AirDrop)
- App UI vs other apps/processes on device

### Threats and mitigations

| Threat | Mitigation |
|---|---|
| Unauthorized access to lost iPad | OS data protection, optional app lock, encryption; user education |
| Malicious/corrupt model file | HTTPS, pinned metadata/checksum, quarantine, no code execution from model repo |
| Network exfiltration | No telemetry/upload code paths in P0; audit outbound requests; network entitlement review |
| Sensitive content in logs/crash reports | Content-free logs; no third-party crash SDK; redact errors |
| Malicious export/import bundle | Schema validation, size limits, checksum, no arbitrary code/scripts |
| Shared device/caregiver access | Optional app lock; explicit consent for sharing; clear data ownership |
| Temp audio remnants | Short TTL, protected storage, overwrite/delete after use, clear on launch/cancel |
| Prompt injection from phrase bank/imported context | Treat imported text as data, not instructions; bounded prompt structure; validate outputs |
| Model hallucination / harmful output | Guardrails, candidates with original, urgent curated phrases, no diagnosis |

### Outbound request allowlist
- Model download endpoints (HTTPS)
- Optional update metadata endpoint if enabled
- User-initiated export via OS share (not app network code)
- No other network calls in P0.

## 6. Consent and Sharing

- User is default owner of all data.
- MVP sharing is limited to explicit user-initiated local export/import via Files/AirDrop; there is no caregiver/clinician care-team workflow or sync in MVP (FR-085 is post-MVP P2).
- Any future caregiver/clinician feature requires explicit local action and consent record.
- Export bundle includes manifest:
  - schema version
  - app version
  - exported categories
  - checksums
  - optional encryption indicator
- Import shows preview and asks confirmation before applying.
- Sharing is local (Files/AirDrop); no remote server.
- Revoking consent does not delete user's data; it disables future sharing/export options if implemented.
- Minors/guardianship: out of scope for MVP; institution deployment requires separate policy review.

## 7. Deletion and Retention

- Delete individual utterance: removes row and derived search index.
- Delete phrase: removes from DB; undo available briefly.
- Disable history: stops future persistence; offers delete existing history.
- Reset personalization: clears learned preferences/styles optionally.
- Delete all data: removes DB, caches, temp audio, exported temp files, diagnostics; leaves models unless user chooses delete models.
- Delete model: removes model files and registry entry; keeps user data.
- Temp audio: delete after STT result/cancel/error; on app launch cleanup older than short TTL.

## 8. Security Requirements Mapping

| Requirement | Implementation |
|---|---|
| NFR-020 | No upload paths; outbound allowlist; test network isolation |
| NFR-021 | iOS file protection + Keychain/Secure Enclave keys; app-layer encryption option |
| NFR-022 | Permission prompts only when feature used; no contacts/photos in MVP |
| NFR-023 | Content-free logs; debug builds gated; no print of transcripts/audio |
| NFR-024 | HTTPS, checksum, metadata validation, quarantine |
| NFR-025 | Complete delete-all implementation and tests |
| NFR-026 | In-app privacy summary and accurate store disclosure |
| NFR-027 | No analytics/crash SDK by default; explicit opt-in only if added later |

## 9. Compliance Notes

- No backend lowers network compliance surface, but local health-adjacent data still requires privacy care.
- HIPAA: not automatically applicable without covered entity relationship; if sold to clinics, evaluate BAAs, audit, access controls, and device management.
- GDPR: local-only processing may reduce controller/processor complexity, but user rights (access, deletion, portability) should be supported via export/delete.
- App Store privacy nutrition labels must accurately state no data collection, no tracking, and no developer data collection; model artifact downloads fetch assets only, and user-initiated transfers happen through OS share/document pickers.
- Accessibility and medical-device claims require legal/regulatory review before public launch. Do not market as diagnosis or treatment.

## 10. Security Test Plan

- Static check for outbound network calls and third-party SDKs.
- Runtime network capture during speech, expansion, TTS, history, settings.
- Corrupt/truncated/wrong-hash model install tests.
- Import malformed/malicious bundle tests.
- File protection and backup exposure inspection.
- App lock bypass and background snapshot review.
- Log inspection for content leakage.
- Delete-all forensic check on simulator/device container.
