import VocalisContracts

/// Voice, rate and pitch applied to the next spoken utterance.
///
/// A value snapshot: changing a setting creates a new value, and the next
/// utterance uses it without restarting the TTS service.
public struct TTSSettings: Hashable, Sendable {
  /// Identifier of the selected system voice, or `nil` to use the best voice
  /// for the utterance language.
  public var voiceIdentifier: String?

  /// Speech rate from 0 to 1.
  public var rate: Double

  /// Pitch multiplier from 0.5 to 2.0.
  public var pitch: Double

  /// Fresh-install settings: automatic voice, normal rate and pitch.
  public static let defaults = TTSSettings(
    voiceIdentifier: nil,
    rate: TTSUtterance.normalRate,
    pitch: TTSUtterance.normalPitch
  )

  /// Creates a settings snapshot.
  public init(
    voiceIdentifier: String? = nil,
    rate: Double = TTSUtterance.normalRate,
    pitch: Double = TTSUtterance.normalPitch
  ) {
    self.voiceIdentifier = voiceIdentifier
    self.rate = rate
    self.pitch = pitch
  }

  /// Maps persisted app settings onto TTS settings.
  ///
  /// The frozen V2 ``AppSettings`` has only the history switch and profile
  /// basics; it has no voice, rate or pitch fields yet. Until A0 extends the
  /// settings contract and schema (request recorded in the V3-T03 handoff),
  /// every snapshot maps to ``defaults``.
  public init(appSettings: AppSettings) {
    self = .defaults
  }

  /// Resolves the voice for `language`, preferring ``voiceIdentifier`` when
  /// it is installed and matches.
  public func availability(
    in catalog: any TTSVoiceCatalog,
    for language: LanguageTag
  ) async -> VoiceAvailability {
    await catalog.availability(for: language, preferredIdentifier: voiceIdentifier)
  }

  /// Builds an utterance with these rate and pitch and the resolved `voice`.
  public func utterance(
    text: String,
    language: LanguageTag,
    voice: TTSVoice?
  ) -> TTSUtterance {
    TTSUtterance(text: text, language: language, voice: voice, rate: rate, pitch: pitch)
  }
}

/// Reads TTS settings through the frozen ``SettingsRepository`` contract.
///
/// Views and view models depend on ``TTSSettings`` values; only this adapter
/// touches the repository.
public struct TTSSettingsReader: Sendable {
  private let repository: any SettingsRepository

  /// Creates a reader over `repository`.
  public init(repository: any SettingsRepository) {
    self.repository = repository
  }

  /// Current settings mapped from the stored app settings.
  ///
  /// - Throws: ``RepositoryError`` from the repository unchanged.
  public func currentSettings() async throws(RepositoryError) -> TTSSettings {
    TTSSettings(appSettings: try await repository.settings())
  }
}
