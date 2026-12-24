/// Stable identifiers of Settings and first run. The voice and history
/// sections keep their own identifiers.
public enum SettingsAccessibilityID {
  public static let root = "settings-root"
  public static let title = "screen-settings-title"
  public static let back = "settings-back"
  public static let error = "settings-error"
  public static let retry = "settings-retry"
  public static let name = "settings-name"
  public static let instructions = "settings-instructions"
  public static let instructionsReset = "settings-instructions-reset"
  public static let setupAgain = "settings-run-setup"
  public static let modeTurnOn = "settings-mode-turn-on"
  public static let modeCancel = "settings-mode-cancel"

  public static func section(_ id: String) -> String { "settings-section-\(id)" }
  public static func answer(_ rawValue: String) -> String { "settings-answer-\(rawValue)" }
  public static func mode(_ rawValue: String) -> String { "settings-mode-\(rawValue)" }
  public static func delay(_ rawValue: String) -> String { "settings-delay-\(rawValue)" }
  public static func unsure(_ mode: String, _ choice: String) -> String {
    "settings-unsure-\(mode)-\(choice)"
  }
  public static func countdown(_ mode: String) -> String { "settings-countdown-\(mode)" }
  public static func language(_ tag: String) -> String { "settings-language-\(tag)" }
  public static func style(_ rawValue: String) -> String { "settings-style-\(rawValue)" }

  public static func firstRunStep(_ step: Int) -> String { "firstrun-step-\(step)" }
  public static let firstRunSkip = "firstrun-skip"
  public static let firstRunBack = "firstrun-back"
  public static let firstRunContinue = "firstrun-continue"
  public static func firstRunAnswer(_ rawValue: String) -> String { "firstrun-answer-\(rawValue)" }
}
