import Foundation
import OSLog

/// Unified logging for the Vocalis app target.
///
/// Logging rules (NFR-023, `docs/vocalis-ipad/05-data-privacy-security.md`):
/// - Log content-free facts only: event names, states, durations, counts,
///   error codes, and model IDs and versions.
/// - Never pass user content to a logger, not even with `privacy: .private`.
///   User content is audio, transcripts, typed fragments, candidates,
///   phrases, history, profile data, vocabulary, context presets, and
///   user-chosen file names.
/// - Never log an `Error` value or its description; it can carry user
///   content. Log a stable error code instead.
/// - Mark an interpolated value `privacy: .public` only when it is a static
///   identifier, an enum case name, a number, or an error code.
/// - Use `.debug` for developer detail; the system does not persist it.
/// - Do not use `print`, `debugPrint`, `dump`, or `NSLog` in app code.
enum Log {
  /// Unified logging subsystem, which follows the bundle identifier.
  static let subsystem = Bundle.main.bundleIdentifier ?? "com.vocalis.app"

  /// Log categories, one per app area. Raw values are the category names
  /// shown in Console and `log stream`.
  enum Category: String, CaseIterable, Sendable {
    case app
    case lifecycle
    case composition
    case ui
    case persistence
    case ai
    case speech
    case tts
    case modelManager = "model-manager"
    case security
    case exportImport = "export-import"
    case diagnostics
  }

  static let app = logger(.app)
  static let lifecycle = logger(.lifecycle)
  static let composition = logger(.composition)
  static let ui = logger(.ui)
  static let persistence = logger(.persistence)
  static let ai = logger(.ai)
  static let speech = logger(.speech)
  static let tts = logger(.tts)
  static let modelManager = logger(.modelManager)
  static let security = logger(.security)
  static let exportImport = logger(.exportImport)
  static let diagnostics = logger(.diagnostics)

  /// Returns a logger for `category` in the Vocalis subsystem.
  static func logger(_ category: Category) -> Logger {
    Logger(subsystem: subsystem, category: category.rawValue)
  }
}
