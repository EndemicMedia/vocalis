/// Stable accessibility identifiers of the speech section in settings
/// (V3-T06).
///
/// UI tests find the controls through these values, so they never change after
/// this ticket. They share the `settings-tts-` prefix with the section, so a
/// test can tell them apart from the history settings identifiers.
public enum TTSSettingsAccessibilityID {
  /// The speech settings section.
  public static let section = "settings-tts-section"

  /// Loading state of the section.
  public static let loadingState = "settings-tts-loading"

  /// Voice picker.
  public static let voicePicker = "settings-tts-voice-picker"

  /// Explanation shown when no system voice is installed.
  public static let noVoiceNotice = "settings-tts-no-voice"

  /// Speaking-rate slider.
  public static let rateSlider = "settings-tts-rate"

  /// Pitch slider.
  public static let pitchSlider = "settings-tts-pitch"

  /// Notice that no offline pt-BR voice is installed.
  public static let portugueseNotice = "settings-tts-ptbr-notice"

  /// Preview/test-speak action.
  public static let previewAction = "settings-tts-preview"

  /// Action that stops the running preview.
  public static let stopPreviewAction = "settings-tts-preview-stop"

  /// Content-free error of the last preview.
  public static let previewError = "settings-tts-preview-error"

  /// Content-free error of reading the stored app settings.
  public static let settingsError = "settings-tts-settings-error"

  /// Every static identifier, for uniqueness tests.
  public static var all: [String] {
    [
      section, loadingState, voicePicker, noVoiceNotice, rateSlider, pitchSlider,
      portugueseNotice, previewAction, stopPreviewAction, previewError, settingsError,
    ]
  }
}
