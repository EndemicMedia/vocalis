import Foundation

/// Built-in context or a user-made one (FR-050). Raw values are persisted.
public enum ContextPresetKind: String, Sendable, Hashable, Codable, CaseIterable {
  case home
  case school
  case work
  case clinic
  case restaurant
  case custom

  public static let builtIns: [ContextPresetKind] = [.home, .school, .work, .clinic, .restaurant]
}

/// The user-editable part of a context preset.
public struct ContextPresetContent: Hashable, Sendable, Codable {
  public static let maximumNameLength = 100
  public static let maximumContextLength = 500

  /// Name shown for a custom preset. Built-ins are localized from their kind.
  public var name: String
  /// Bounded context for the prompt; may be empty.
  public var boundedContextText: String
  /// Language of the text, or `nil` when it applies to any language.
  public var language: LanguageTag?

  public init(name: String, boundedContextText: String = "", language: LanguageTag? = nil) {
    self.name = name
    self.boundedContextText = boundedContextText
    self.language = language
  }

  /// - Throws: ``RepositoryError/emptyText`` for an empty name;
  ///   ``RepositoryError/textTooLong(limit:)`` for either field.
  public func validate() throws(RepositoryError) {
    try ContentLimits.validate(name, maximumLength: Self.maximumNameLength)
    guard boundedContextText.count <= Self.maximumContextLength else {
      throw .textTooLong(limit: Self.maximumContextLength)
    }
  }
}

/// One stored context preset.
public struct ContextPreset: Identifiable, Hashable, Sendable, Codable {
  public let id: UUID
  public let kind: ContextPresetKind
  public let content: ContextPresetContent
  public let updatedAt: Date

  public init(id: UUID, kind: ContextPresetKind, content: ContextPresetContent, updatedAt: Date) {
    self.id = id
    self.kind = kind
    self.content = content
    self.updatedAt = updatedAt
  }

  /// Stable ID of a built-in preset, or `nil` for custom.
  public static func builtInID(_ kind: ContextPresetKind) -> UUID? {
    guard let index = ContextPresetKind.builtIns.firstIndex(of: kind) else { return nil }
    return UUID(uuidString: "C0172000-0000-4000-8000-00000000000\(index + 1)")
  }

  /// The shipped presets, in picker order.
  public static let builtIns: [ContextPreset] = ContextPresetKind.builtIns.compactMap { kind in
    guard let id = builtInID(kind) else { return nil }
    return ContextPreset(
      id: id, kind: kind, content: ContextPresetContent(name: kind.rawValue),
      updatedAt: Date(timeIntervalSince1970: 0))
  }
}

/// Context preset storage (FR-050). Same atomicity, verbatim, content-free and
/// local-only rules as ``ProfileRepository``.
public protocol ContextPresetRepository: AppService {
  /// Built-ins first, then custom presets in the order added.
  func contextPresets() async throws(RepositoryError) -> [ContextPreset]

  /// The selected preset, or `nil` for none.
  func selectedContextPreset() async throws(RepositoryError) -> ContextPreset?

  /// - Throws: ``RepositoryError/notFound(id:)``.
  func selectContextPreset(id: UUID?) async throws(RepositoryError)

  @discardableResult
  func addContextPreset(_ content: ContextPresetContent) async throws(RepositoryError)
    -> ContextPreset

  /// - Throws: validation errors, then ``RepositoryError/notFound(id:)``.
  @discardableResult
  func updateContextPreset(id: UUID, with content: ContextPresetContent)
    async throws(RepositoryError) -> ContextPreset

  /// Deletes a custom preset; restores a built-in to its shipped content.
  /// - Throws: ``RepositoryError/notFound(id:)``.
  func deleteContextPreset(id: UUID) async throws(RepositoryError)
}
