import Foundation

/// Built-in style or a user-made one (FR-046). Raw values are persisted; never
/// rename them. The UI localizes built-in names from this value.
public enum StyleKind: String, Sendable, Hashable, Codable, CaseIterable {
  case casual
  case formal
  case warm
  case concise
  case witty
  case custom

  /// The built-in kinds, in picker order.
  public static let builtIns: [StyleKind] = [.casual, .formal, .warm, .concise, .witty]
}

/// Overall tone of generated candidates.
public enum StyleTone: String, Sendable, Hashable, Codable, CaseIterable {
  case casual
  case formal
  case warm
  case concise
  case witty
  case neutral
}

/// Preferred candidate length.
public enum StyleLength: String, Sendable, Hashable, Codable, CaseIterable {
  case short
  case medium
  case long
}

/// Preferred level of formality.
public enum StyleFormality: String, Sendable, Hashable, Codable, CaseIterable {
  case informal
  case neutral
  case formal
}

/// The user-editable part of a style.
public struct StyleContent: Hashable, Sendable, Codable {
  /// Longest custom instruction text, in characters.
  public static let maximumInstructionsLength = 500

  /// Longest style name, in characters.
  public static let maximumNameLength = 100

  /// Name shown for a custom style. Built-ins are localized from their kind.
  public var name: String
  public var tone: StyleTone
  public var length: StyleLength
  public var formality: StyleFormality
  /// Whether candidates may contain emoji.
  public var emojiAllowed: Bool
  /// Extra user instructions, stored verbatim, or `nil`.
  public var customInstructions: String?

  public init(
    name: String,
    tone: StyleTone = .neutral,
    length: StyleLength = .medium,
    formality: StyleFormality = .neutral,
    emojiAllowed: Bool = false,
    customInstructions: String? = nil
  ) {
    self.name = name
    self.tone = tone
    self.length = length
    self.formality = formality
    self.emojiAllowed = emojiAllowed
    self.customInstructions = customInstructions
  }

  /// - Throws: ``RepositoryError/emptyText`` or
  ///   ``RepositoryError/textTooLong(limit:)`` for the name or instructions.
  public func validate() throws(RepositoryError) {
    try ContentLimits.validate(name, maximumLength: Self.maximumNameLength)
    if let customInstructions {
      try ContentLimits.validate(
        customInstructions, maximumLength: Self.maximumInstructionsLength)
    }
  }
}

/// One stored style preset (FR-046, FR-054).
public struct StyleProfile: Identifiable, Hashable, Sendable, Codable {
  public let id: UUID
  public let kind: StyleKind
  public let content: StyleContent
  public let updatedAt: Date

  public init(id: UUID, kind: StyleKind, content: StyleContent, updatedAt: Date) {
    self.id = id
    self.kind = kind
    self.content = content
    self.updatedAt = updatedAt
  }

  /// Whether this is a built-in preset.
  public var isBuiltIn: Bool { kind != .custom }

  /// Stable ID of a built-in preset, or `nil` for ``StyleKind/custom``.
  public static func builtInID(_ kind: StyleKind) -> UUID? {
    guard let index = StyleKind.builtIns.firstIndex(of: kind) else { return nil }
    return UUID(uuidString: "5717E000-0000-4000-8000-00000000000\(index + 1)")
  }

  /// The shipped presets, in picker order.
  public static let builtIns: [StyleProfile] = StyleKind.builtIns.compactMap { kind in
    guard let id = builtInID(kind) else { return nil }
    return StyleProfile(
      id: id, kind: kind, content: defaultContent(for: kind),
      updatedAt: Date(timeIntervalSince1970: 0))
  }

  private static func defaultContent(for kind: StyleKind) -> StyleContent {
    switch kind {
    case .casual:
      StyleContent(name: kind.rawValue, tone: .casual, formality: .informal)
    case .formal:
      StyleContent(name: kind.rawValue, tone: .formal, formality: .formal)
    case .warm:
      StyleContent(name: kind.rawValue, tone: .warm)
    case .concise:
      StyleContent(name: kind.rawValue, tone: .concise, length: .short)
    case .witty:
      StyleContent(name: kind.rawValue, tone: .witty, formality: .informal)
    case .custom:
      StyleContent(name: kind.rawValue)
    }
  }
}
