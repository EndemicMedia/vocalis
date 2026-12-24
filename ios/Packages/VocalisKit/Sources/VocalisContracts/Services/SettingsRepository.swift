/// Settings and profile basics storage (FR-066; frozen in V2-T01).
///
/// Views and view models hold `any SettingsRepository` and never see the
/// store behind it.
///
/// Rules every conformer follows:
/// - **Atomic and durable.** Each write applies completely or throws and
///   changes nothing, and survives relaunch (NFR-014).
/// - **Fresh install.** Before any write, ``settings()`` returns
///   ``AppSettings/defaults(primaryLanguage:)``; history is on.
/// - **Idempotent no-ops.** Writing the current value writes nothing and
///   returns the stored snapshot.
/// - **Content-free errors and logs.** No profile data reaches logs
///   (NFR-023).
/// - **Shared switch.** The ``HistoryRepository`` of the same store reads
///   ``AppSettings/isHistoryEnabled`` from here on every append.
///
/// Requirement names are distinct from ``PhraseRepository`` and
/// ``HistoryRepository``, so one store type may conform to all three.
public protocol SettingsRepository: AppService {
  /// The stored settings.
  func settings() async throws(RepositoryError) -> AppSettings

  /// Turns history recording on or off (FR-066) and returns the new
  /// settings. Turning it off does not delete recorded entries.
  @discardableResult
  func setHistoryEnabled(_ isEnabled: Bool) async throws(RepositoryError) -> AppSettings

  /// Replaces the profile basics and returns the new settings.
  ///
  /// - Throws: validation errors of ``ProfileBasics/validate()``.
  @discardableResult
  func setProfileBasics(_ profile: ProfileBasics) async throws(RepositoryError) -> AppSettings

  /// The user's conversation choices. `isHistoryEnabled` of the result is
  /// always ``AppSettings/isHistoryEnabled``.
  func conversationSettings() async throws(RepositoryError) -> ConversationSettings

  /// Replaces the conversation choices. `isHistoryEnabled` is ignored: only
  /// ``setHistoryEnabled(_:)`` changes it, so a stale copy can never turn
  /// history back on.
  func setConversationSettings(_ settings: ConversationSettings)
    async throws(RepositoryError)

  /// Style and instructions. Name and language stay in ``ProfileBasics``.
  func personalizationBasics() async throws(RepositoryError) -> PersonalizationBasics

  /// - Throws: validation errors of ``PersonalizationBasics/validate()``.
  func setPersonalizationBasics(_ basics: PersonalizationBasics)
    async throws(RepositoryError)

  func firstRunProgress() async throws(RepositoryError) -> FirstRunProgress

  func setFirstRunProgress(_ progress: FirstRunProgress) async throws(RepositoryError)
}

extension SettingsRepository {
  // A conformer without storage for these fails closed, like a broken store.

  public func conversationSettings() async throws(RepositoryError) -> ConversationSettings {
    throw .storageFailure
  }

  public func setConversationSettings(_ settings: ConversationSettings)
    async throws(RepositoryError)
  {
    throw .storageFailure
  }

  public func personalizationBasics() async throws(RepositoryError) -> PersonalizationBasics {
    throw .storageFailure
  }

  public func setPersonalizationBasics(_ basics: PersonalizationBasics)
    async throws(RepositoryError)
  {
    throw .storageFailure
  }

  public func firstRunProgress() async throws(RepositoryError) -> FirstRunProgress {
    throw .storageFailure
  }

  public func setFirstRunProgress(_ progress: FirstRunProgress)
    async throws(RepositoryError)
  {
    throw .storageFailure
  }

  /// Whether history recording is on.
  public func isHistoryEnabled() async throws(RepositoryError) -> Bool {
    try await settings().isHistoryEnabled
  }

  /// The stored profile basics.
  public func profileBasics() async throws(RepositoryError) -> ProfileBasics {
    try await settings().profile
  }
}
