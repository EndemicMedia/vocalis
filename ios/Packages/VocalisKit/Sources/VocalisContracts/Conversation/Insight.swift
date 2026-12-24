/// Reading a conversation on the device (`18` sections 5.2 and 6).
///
/// Every answer is from a closed vocabulary or a pointer into what was given.
/// The model never writes text about other people here.

/// Why the on-device model cannot be used.
public enum OnDeviceModelUnavailableReason: String, Hashable, Sendable, CaseIterable {
  /// Earlier than iPadOS 26, or a build without the framework.
  case systemTooOld
  case deviceNotEligible
  case appleIntelligenceOff
  /// Still downloading or otherwise not ready; may work later.
  case modelNotReady
  case unsupportedLanguage
  case other
}

public enum OnDeviceModelAvailability: Hashable, Sendable {
  case available
  case unavailable(OnDeviceModelUnavailableReason)

  public var isAvailable: Bool { self == .available }
}

/// Says whether rephrasing and reading work right now. When they do not, the
/// screen offers the user's own words and one-tap answers only.
public protocol OnDeviceModelAvailabilityProviding: AppService {
  func availability(for language: LanguageTag) async -> OnDeviceModelAvailability
}

/// Tone from the words only. Raw values match the design system's readings.
public enum ConversationTone: String, Hashable, Sendable, CaseIterable {
  case positive, negative, neutral, mixed, unclear
}

/// Style from the words only.
public enum ConversationStyle: String, Hashable, Sendable, CaseIterable {
  case formal, casual, playful, unclear
}

/// One reading of the conversation, from everyone's words. Indices point into
/// the lines that were read.
public struct ConversationReading: Hashable, Sendable {
  public var tone: ConversationTone
  public var style: ConversationStyle
  /// The line in which something was asked of the user.
  public var askedIndex: Int?
  /// The line that led to the tone, for "Why?".
  public var toneLineIndex: Int?
  /// `false`: too little was said, and no model was asked.
  public var hasEnoughWords: Bool

  public init(
    tone: ConversationTone = .unclear,
    style: ConversationStyle = .unclear,
    askedIndex: Int? = nil,
    toneLineIndex: Int? = nil,
    hasEnoughWords: Bool = true
  ) {
    self.tone = tone
    self.style = style
    self.askedIndex = askedIndex
    self.toneLineIndex = toneLineIndex
    self.hasEnoughWords = hasEnoughWords
  }

  /// Shown when nothing can be read: unavailable, refused or unreadable.
  public static let unclear = ConversationReading()
}

/// How a sentence may sound to the others. It describes and never grades.
public enum ReplyImpression: String, Hashable, Sendable, CaseIterable {
  case clearPolite = "clear-polite"
  case direct
  case warm
  case short
  case maySoundSharp = "may-sound-sharp"
}

/// Conformers never throw: a refusal, an error or an unreadable answer is
/// ``ConversationReading/unclear`` or `nil`. Nothing here may delay or block
/// speaking.
public protocol ConversationReader: AppService {
  /// - Parameter lines: recent lines or sentences, oldest first.
  func read(lines: [String], language: LanguageTag) async -> ConversationReading

  func impression(of reply: String, after lines: [String], language: LanguageTag) async
    -> ReplyImpression?
}
