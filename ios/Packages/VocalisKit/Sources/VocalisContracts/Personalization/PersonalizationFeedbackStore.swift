import Foundation

/// Explicit feedback the user can give on a candidate (FR-040).
public enum FeedbackKind: String, Sendable, Hashable, Codable, CaseIterable {
  case good
  case bad
  case edit
  case accepted
}

/// Feedback as captured, before it is stored.
public struct FeedbackDraft: Hashable, Sendable, Codable {
  public var kind: FeedbackKind
  /// The candidate text the feedback is about, verbatim. For
  /// ``FeedbackKind/edit`` this is the user's edited text.
  public var text: String
  public var language: LanguageTag
  public var styleProfileID: UUID?

  public init(
    kind: FeedbackKind, text: String, language: LanguageTag, styleProfileID: UUID? = nil
  ) {
    self.kind = kind
    self.text = text
    self.language = language
    self.styleProfileID = styleProfileID
  }

  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)``.
  public func validate() throws(RepositoryError) {
    try ContentLimits.validate(text)
  }
}

/// One visible, editable, deletable learned item (FR-053).
public struct LearnedPreference: Identifiable, Hashable, Sendable, Codable {
  public let id: UUID
  public let kind: FeedbackKind
  public let text: String
  public let language: LanguageTag
  public let styleProfileID: UUID?
  public let createdAt: Date
  public let updatedAt: Date

  public init(
    id: UUID,
    kind: FeedbackKind,
    text: String,
    language: LanguageTag,
    styleProfileID: UUID? = nil,
    createdAt: Date,
    updatedAt: Date
  ) {
    self.id = id
    self.kind = kind
    self.text = text
    self.language = language
    self.styleProfileID = styleProfileID
    self.createdAt = createdAt
    self.updatedAt = updatedAt
  }
}

/// Value model of the learned-preferences screen. It is data, not a SwiftUI
/// view: everything the app has learned is in ``items``.
public struct LearnedPreferencesView: Hashable, Sendable {
  /// Newest first.
  public let items: [LearnedPreference]

  public init(items: [LearnedPreference] = []) {
    self.items = items
  }

  public var isEmpty: Bool { items.isEmpty }

  public func items(of kind: FeedbackKind) -> [LearnedPreference] {
    items.filter { $0.kind == kind }
  }
}

/// Local store of explicit feedback (FR-040, FR-053).
///
/// Only an explicit user action calls ``record(_:)``; nothing is learned
/// implicitly and nothing is transmitted. Same atomicity, verbatim and
/// content-free rules as ``ProfileRepository``.
public protocol PersonalizationFeedbackStore: AppService {
  @discardableResult
  func record(_ draft: FeedbackDraft) async throws(RepositoryError) -> LearnedPreference

  func learnedPreferences() async throws(RepositoryError) -> LearnedPreferencesView

  /// - Throws: validation errors, then ``RepositoryError/notFound(id:)``.
  @discardableResult
  func updateLearnedPreference(id: UUID, text: String) async throws(RepositoryError)
    -> LearnedPreference

  /// - Throws: ``RepositoryError/notFound(id:)``.
  func deleteLearnedPreference(id: UUID) async throws(RepositoryError)
}
