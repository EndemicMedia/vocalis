/// Stable identifiers of the canvas components. Place items keep
/// `ShellAccessibilityID.tab(_:)`.
public enum CanvasAccessibilityID {
  public static let urgent = "urgent-button"
  public static let status = "talk-status"
  public static let statusWhy = "talk-status-why"

  public static func sentence(_ id: String) -> String { "sentence-\(id)" }
  public static func sentenceSpeak(_ id: String) -> String { "sentence-\(id)-speak" }
  public static func sentenceCopy(_ id: String) -> String { "sentence-\(id)-copy" }
  public static func sentenceMore(_ id: String) -> String { "sentence-\(id)-more" }
}
