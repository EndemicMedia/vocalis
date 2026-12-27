import Foundation

/// Stable identifiers of the Urgent board. The button that opens it keeps
/// ``CanvasAccessibilityID/urgent``.
public enum UrgentAccessibilityID {
  public static let board = "urgent-board"
  public static let title = "urgent-title"
  public static let close = "urgent-close"
  public static let stop = "urgent-stop"
  public static let showLarge = "urgent-show-large"
  public static let changePhrases = "urgent-change-phrases"
  public static let empty = "urgent-empty"
  public static let error = "urgent-error"
  public static let retry = "urgent-retry"
  public static let voiceNotice = "urgent-voice-notice"
  public static let speakFailure = "urgent-speak-failure"

  public static func phrase(id: UUID) -> String { "urgent-phrase-\(id.uuidString)" }
}

/// Stable identifiers of the Show large stage.
public enum ShowLargeAccessibilityID {
  public static let stage = "show-large"
  public static let text = "show-large-text"
  public static let close = "show-large-close"
  public static let copy = "show-large-copy"
  public static let speak = "show-large-speak"
  public static let stop = "show-large-stop"
  public static let said = "show-large-said"
}
