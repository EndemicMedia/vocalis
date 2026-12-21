import Foundation
import VocalisContracts

/// Localized strings of the speech section in settings (V3-T06).
///
/// Wraps ``ShellStrings`` so the settings screen reads the same string table as
/// the shell. Keys follow `settings.tts.<area>.<name>[.<part>]` and are listed
/// in ``TTSSettingsStringKey/all``; ``ShellStringKey/all`` includes them, so the
/// key-coverage tests require every key in every shipped locale (en and
/// pt-BR). Lookup never crashes and never returns an empty string.
///
/// Voice notices describe system voice metadata only (language, voice name,
/// quality), never utterance text, so they are safe to show and to log
/// (NFR-023).
public struct TTSSettingsStrings: Sendable {
  private let shell: ShellStrings

  /// Creates a speech-settings string source from `shell`.
  public init(shell: ShellStrings = .current) {
    self.shell = shell
  }

  /// Creates a speech-settings string source for `localeIdentifier`, for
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

  // MARK: Section and voice picker

  /// Title of the speech section.
  public var sectionTitle: String { string(TTSSettingsStringKey.sectionTitle) }

  /// Label of the voice picker.
  public var voiceLabel: String { string(TTSSettingsStringKey.voiceLabel) }

  /// Hint of the voice picker.
  public var voiceHint: String { string(TTSSettingsStringKey.voiceHint) }

  /// Picker option that lets the system pick the best installed voice.
  public var automaticVoiceOption: String { string(TTSSettingsStringKey.voiceAutomatic) }

  /// Explanation shown when the device has no installed system voice.
  public var noVoicesExplanation: String { string(TTSSettingsStringKey.voiceNone) }

  /// Display name of a voice quality tier.
  public func qualityName(for quality: TTSVoiceQuality) -> String {
    switch quality {
    case .standard:
      return string(TTSSettingsStringKey.qualityStandard)
    case .enhanced:
      return string(TTSSettingsStringKey.qualityEnhanced)
    case .premium:
      return string(TTSSettingsStringKey.qualityPremium)
    }
  }

  /// Picker title of `voice`: its name plus quality tier, so voices that share
  /// a name stay distinguishable.
  public func voiceDisplayName(_ voice: TTSVoice) -> String {
    String(
      format: string(TTSSettingsStringKey.voiceDisplayName),
      voice.name,
      qualityName(for: voice.quality))
  }

  /// Display name of `language`, shared with the phrases screen.
  public func languageName(for language: LanguageTag) -> String {
    PhrasesStrings(shell: shell).languageName(for: language)
  }

  // MARK: Rate and pitch

  /// Label of the speaking-rate slider.
  public var rateLabel: String { string(TTSSettingsStringKey.rateLabel) }

  /// Hint of the speaking-rate slider.
  public var rateHint: String { string(TTSSettingsStringKey.rateHint) }

  /// Visible and spoken value of `rate` (0 to 1), as a percentage.
  public func rateValue(_ rate: Double) -> String {
    let percent = Int((rate * 100).rounded())
    return String(format: string(TTSSettingsStringKey.rateValue), Int32(percent))
  }

  /// Label of the pitch slider.
  public var pitchLabel: String { string(TTSSettingsStringKey.pitchLabel) }

  /// Hint of the pitch slider.
  public var pitchHint: String { string(TTSSettingsStringKey.pitchHint) }

  /// Visible and spoken value of `pitch` (0.5 to 2.0), as a multiplier.
  public func pitchValue(_ pitch: Double) -> String {
    String(format: string(TTSSettingsStringKey.pitchValue), pitch)
  }

  // MARK: Voice availability

  /// Explains that no offline pt-BR voice is installed and `fallbackVoiceName`
  /// speaks instead (FR-058).
  public func portugueseUnavailableText(fallbackVoiceName: String) -> String {
    String(
      format: string(TTSSettingsStringKey.portugueseUnavailable),
      fallbackVoiceName)
  }

  /// Explains that no offline pt-BR voice and no fallback voice exist.
  public var portugueseNoVoiceText: String { string(TTSSettingsStringKey.portugueseNoVoice) }

  // MARK: Preview

  /// Label of the preview/test-speak action.
  public var previewAction: String { string(TTSSettingsStringKey.previewAction) }

  /// Hint of the preview action.
  public var previewHint: String { string(TTSSettingsStringKey.previewHint) }

  /// Label of the action that stops the running preview.
  public var stopPreviewAction: String { string(TTSSettingsStringKey.previewStop) }

  /// Hint of the stop-preview action.
  public var stopPreviewHint: String { string(TTSSettingsStringKey.previewStopHint) }

  /// Short sample sentence for the preview in `language`.
  public func previewSampleText(for language: LanguageTag) -> String {
    if language == .brazilianPortuguese {
      return string(TTSSettingsStringKey.previewSamplePortuguese)
    }
    return string(TTSSettingsStringKey.previewSampleEnglish)
  }

  // MARK: States and errors

  /// Label announced while voices load.
  public var loadingLabel: String { string(TTSSettingsStringKey.loading) }

  /// Content-free text for a failure to read the stored app settings.
  public var settingsErrorText: String { string(TTSSettingsStringKey.settingsError) }

  /// Content-free text for a speech error. No utterance text is included, so
  /// the text is safe to show and to log (NFR-023).
  public func errorText(for error: TTSError) -> String {
    OutputCardStrings(shell: shell).errorText(for: error)
  }
}

/// Keys of the speech-settings string table.
///
/// Every key must exist in every shipped locale; ``ShellStringKey/all``
/// includes ``all``, so the shell history test enforces that.
public enum TTSSettingsStringKey {
  /// Speech section title.
  public static let sectionTitle = "settings.tts.section.title"
  /// Voice picker label.
  public static let voiceLabel = "settings.tts.voice.label"
  /// Voice picker hint.
  public static let voiceHint = "settings.tts.voice.hint"
  /// Automatic voice option.
  public static let voiceAutomatic = "settings.tts.voice.automatic"
  /// Explanation when no system voice is installed.
  public static let voiceNone = "settings.tts.voice.none"
  /// Voice name plus quality format, `%@ (%@)`.
  public static let voiceDisplayName = "settings.tts.voice.displayName"
  /// Standard quality name.
  public static let qualityStandard = "settings.tts.voice.quality.standard"
  /// Enhanced quality name.
  public static let qualityEnhanced = "settings.tts.voice.quality.enhanced"
  /// Premium quality name.
  public static let qualityPremium = "settings.tts.voice.quality.premium"
  /// Speaking-rate slider label.
  public static let rateLabel = "settings.tts.rate.label"
  /// Speaking-rate slider hint.
  public static let rateHint = "settings.tts.rate.hint"
  /// Speaking-rate value format, `%d%%`.
  public static let rateValue = "settings.tts.rate.value"
  /// Pitch slider label.
  public static let pitchLabel = "settings.tts.pitch.label"
  /// Pitch slider hint.
  public static let pitchHint = "settings.tts.pitch.hint"
  /// Pitch value format, `%.2f×`.
  public static let pitchValue = "settings.tts.pitch.value"
  /// Notice when pt-BR is missing but a fallback voice exists.
  public static let portugueseUnavailable = "settings.tts.ptbr.unavailable"
  /// Notice when pt-BR is missing and no fallback voice exists.
  public static let portugueseNoVoice = "settings.tts.ptbr.none"
  /// Preview action label.
  public static let previewAction = "settings.tts.preview.action"
  /// Preview action hint.
  public static let previewHint = "settings.tts.preview.hint"
  /// Stop-preview action label.
  public static let previewStop = "settings.tts.preview.stop"
  /// Stop-preview action hint.
  public static let previewStopHint = "settings.tts.preview.stop.hint"
  /// English preview sample.
  public static let previewSampleEnglish = "settings.tts.preview.sample.en"
  /// Brazilian Portuguese preview sample.
  public static let previewSamplePortuguese = "settings.tts.preview.sample.pt-BR"
  /// Loading label.
  public static let loading = "settings.tts.loading"
  /// Stored-settings read failure.
  public static let settingsError = "settings.tts.error.settings"

  /// Every speech-settings key. Each must exist in every shipped locale.
  public static var all: [String] {
    [
      sectionTitle, voiceLabel, voiceHint, voiceAutomatic, voiceNone, voiceDisplayName,
      qualityStandard, qualityEnhanced, qualityPremium, rateLabel, rateHint, rateValue,
      pitchLabel, pitchHint, pitchValue, portugueseUnavailable, portugueseNoVoice,
      previewAction, previewHint, previewStop, previewStopHint, previewSampleEnglish,
      previewSamplePortuguese, loading, settingsError,
    ]
  }
}
