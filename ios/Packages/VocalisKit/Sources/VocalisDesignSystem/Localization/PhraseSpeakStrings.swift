import Foundation
import VocalisContracts

/// Localized strings of the phrase-speak output card (V3-T05).
///
/// Wraps ``ShellStrings`` so the phrases screen reads the same string table as
/// the shell. Keys follow `phraseSpeak.<area>.<name>[.<part>]` and are listed
/// in ``PhraseSpeakStringKey/all``; ``ShellStringKey/all`` includes them, so
/// the key-coverage tests require every key in every shipped locale (en and
/// pt-BR). Lookup never crashes and never returns an empty string.
///
/// Voice notices describe system voice metadata only (language and voice
/// name), never utterance text, so they are safe to show and to log
/// (NFR-023).
public struct PhraseSpeakStrings: Sendable {
  private let shell: ShellStrings

  /// Creates a phrase-speak string source from `shell`.
  public init(shell: ShellStrings = .current) {
    self.shell = shell
  }

  /// Creates a phrase-speak string source for `localeIdentifier`, for
  /// example `pt-BR`. `nil` follows the system's preferred languages.
  public init(localeIdentifier: String?) {
    self.shell = ShellStrings(localeIdentifier: localeIdentifier)
  }

  /// Text for `key` through the shell string table.
  public func string(_ key: String) -> String {
    shell.string(key)
  }

  /// Whether the selected locale has a translation for `key`.
  public func hasTranslation(for key: String) -> Bool {
    shell.hasTranslation(for: key)
  }

  // MARK: Card

  /// Title of the phrase-speak output card.
  public var title: String { string(PhraseSpeakStringKey.title) }

  /// Done action that closes the card and stops speaking.
  public var doneAction: String { string(PhraseSpeakStringKey.done) }

  /// Hint of the done action.
  public var closeHint: String { string(PhraseSpeakStringKey.doneHint) }

  /// Hint of the row action that speaks a phrase.
  public var speakHint: String { string(PhraseSpeakStringKey.speakHint) }

  // MARK: Voice notices

  /// Display name of `language` for voice notices: the phrase form's
  /// language names for the MVP languages, otherwise the BCP 47 tag.
  public func languageName(for language: LanguageTag) -> String {
    switch language {
    case .brazilianPortuguese:
      return string(PhrasesStringKey.languageBrazilianPortuguese)
    case .english:
      return string(PhrasesStringKey.languageEnglish)
    default:
      return language.rawValue
    }
  }

  /// Plain-language notice that no voice for `language` is installed and
  /// `voiceName` speaks instead (FR-058).
  public func voiceFallbackText(language: LanguageTag, voiceName: String) -> String {
    String(
      format: string(PhraseSpeakStringKey.voiceFallback),
      languageName(for: language),
      voiceName)
  }

  /// Plain-language notice that no offline voice is installed for
  /// `language`: the text stays visible and the user can retry after
  /// installing one (FR-058, NFR-034).
  public func noVoiceText(language: LanguageTag) -> String {
    String(format: string(PhraseSpeakStringKey.voiceNone), languageName(for: language))
  }

  // MARK: Error fallback

  /// Title of the fallback shown when speaking failed.
  public var fallbackTitle: String { string(PhraseSpeakStringKey.fallbackTitle) }

  /// Body of the fallback: the text stays on screen and retry is offered.
  public var fallbackBody: String { string(PhraseSpeakStringKey.fallbackBody) }

  /// Retry action of the fallback.
  public var retryAction: String { string(PhraseSpeakStringKey.fallbackRetry) }

  /// Hint of the retry action.
  public var retryHint: String { string(PhraseSpeakStringKey.fallbackRetryHint) }
}

/// Keys of the phrase-speak string table.
///
/// Every key must exist in every shipped locale; ``ShellStringKey/all``
/// includes ``all``, so the shell key-coverage test enforces that.
public enum PhraseSpeakStringKey {
  /// Title of the output card.
  public static let title = "phraseSpeak.title"
  /// Done action that closes the card.
  public static let done = "phraseSpeak.done"
  /// Hint of the done action.
  public static let doneHint = "phraseSpeak.done.hint"
  /// Hint of the row speak action.
  public static let speakHint = "phraseSpeak.speak.hint"
  /// Notice when the language voice is missing but a fallback exists.
  public static let voiceFallback = "phraseSpeak.voice.fallback"
  /// Notice when no offline voice is installed at all.
  public static let voiceNone = "phraseSpeak.voice.none"
  /// Title of the speak-failure fallback.
  public static let fallbackTitle = "phraseSpeak.fallback.title"
  /// Body of the speak-failure fallback.
  public static let fallbackBody = "phraseSpeak.fallback.body"
  /// Retry action of the speak-failure fallback.
  public static let fallbackRetry = "phraseSpeak.fallback.retry"
  /// Hint of the retry action.
  public static let fallbackRetryHint = "phraseSpeak.fallback.retry.hint"

  /// Every phrase-speak key. Each must exist in every shipped locale.
  public static var all: [String] {
    [
      title, done, doneHint, speakHint, voiceFallback, voiceNone, fallbackTitle, fallbackBody,
      fallbackRetry, fallbackRetryHint,
    ]
  }
}
