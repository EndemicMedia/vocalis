import Foundation

/// Kinds of personalization data a reset can remove (FR-051). History and the
/// phrase bank are deliberately absent: no reset here can touch them.
public enum PersonalizationDataClass: String, Sendable, Hashable, Codable, CaseIterable {
  /// Custom styles, built-in edits and the active selection.
  case styles
  /// Context preset edits, additions and the selection.
  case contextPresets
  /// Custom vocabulary.
  case vocabulary
  /// Feedback and learned preferences.
  case feedback
  /// Display name and communication preferences. The primary language and
  /// onboarding state are kept.
  case profile
}

/// Communication preferences (FR-006, FR-043, FR-044).
public struct CommunicationPreferences: Hashable, Sendable, Codable {
  /// Add one playful candidate.
  public var isQuickWitEnabled: Bool
  /// Show tone hints (text and icon) on candidates.
  public var showsToneHints: Bool

  public init(isQuickWitEnabled: Bool = false, showsToneHints: Bool = true) {
    self.isQuickWitEnabled = isQuickWitEnabled
    self.showsToneHints = showsToneHints
  }
}

/// Style presets, communication preferences and personalization reset
/// (FR-046, FR-051, FR-054).
///
/// Profile basics (name, language) stay in ``SettingsRepository``.
///
/// Rules every conformer follows:
/// - **Atomic and durable** (NFR-014). A call applies completely or throws.
/// - **Read at generation time.** Callers read ``activeStyleProfile()`` for
///   each expansion and never cache it, so changes apply without restart.
/// - **Verbatim** user text (FR-099); content-free errors and logs (NFR-023).
/// - **Local only.** Nothing is transmitted.
public protocol ProfileRepository: AppService {
  /// Built-ins first in ``StyleKind/builtIns`` order, then custom styles in
  /// the order added.
  func styleProfiles() async throws(RepositoryError) -> [StyleProfile]

  /// The selected style, or `nil` for the default (no style).
  func activeStyleProfile() async throws(RepositoryError) -> StyleProfile?

  /// Selects a style; `nil` returns to the default.
  /// - Throws: ``RepositoryError/notFound(id:)``.
  func selectStyleProfile(id: UUID?) async throws(RepositoryError)

  /// Adds a ``StyleKind/custom`` style.
  @discardableResult
  func addStyleProfile(_ content: StyleContent) async throws(RepositoryError) -> StyleProfile

  /// Replaces the content of a style, built-ins included.
  /// - Throws: validation errors, then ``RepositoryError/notFound(id:)``.
  @discardableResult
  func updateStyleProfile(id: UUID, with content: StyleContent) async throws(RepositoryError)
    -> StyleProfile

  /// Deletes a custom style (clearing the selection if it was active). A
  /// built-in is never removed: it is restored to its shipped content.
  /// - Throws: ``RepositoryError/notFound(id:)``.
  func deleteStyleProfile(id: UUID) async throws(RepositoryError)

  func communicationPreferences() async throws(RepositoryError) -> CommunicationPreferences

  func setCommunicationPreferences(_ preferences: CommunicationPreferences)
    async throws(RepositoryError)

  /// Removes the given classes of personalization data and restores their
  /// defaults. The UI confirms with the user before calling. History and the
  /// phrase bank are never affected.
  func resetPersonalization(_ classes: Set<PersonalizationDataClass>)
    async throws(RepositoryError)
}

extension ProfileRepository {
  /// Resets every class of personalization data.
  public func resetAllPersonalization() async throws(RepositoryError) {
    try await resetPersonalization(Set(PersonalizationDataClass.allCases))
  }
}
