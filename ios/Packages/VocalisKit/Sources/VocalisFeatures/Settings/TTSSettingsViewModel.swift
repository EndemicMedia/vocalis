import Foundation
import Observation
import VocalisContracts

/// One language group of the voice picker (V3-T06).
///
/// Voices keep the deterministic catalog order, so the picker shows the best
/// installed quality first inside each language.
public struct TTSVoiceGroup: Identifiable, Hashable, Sendable {
  /// Language all voices in this group speak.
  public let language: LanguageTag

  /// Installed voices for ``language``, in catalog order.
  public let voices: [TTSVoice]

  /// ``LanguageTag/rawValue``, so groups are stable across reloads.
  public var id: String {
    language.rawValue
  }

  /// Creates a group.
  public init(language: LanguageTag, voices: [TTSVoice]) {
    self.language = language
    self.voices = voices
  }
}

/// View model of the speech section in settings (V3-T06, FR-057, FR-091,
/// FR-092).
///
/// Depends only on the frozen ``TTSVoiceCatalog``, ``TTSService`` and
/// ``SettingsRepository`` protocols plus ``TTSVoicePreferencesStore`` for the
/// voice/rate/pitch values that ``AppSettings`` cannot hold yet. No
/// `AVSpeechSynthesizer`, AVFoundation/AVFAudio or concrete adapter type
/// crosses into `VocalisFeatures` (NFR-043, NFR-044); tests drive it with
/// `FakeTTSVoiceCatalog`, `FakeTTSService` and `FakeSettingsRepository`.
///
/// Behavior:
/// - ``load()`` reads stored preferences, the installed voices, the pt-BR
///   availability and the primary language from the settings repository. A
///   stored voice that is no longer installed falls back to automatic.
/// - ``updateRate(_:)`` and ``updatePitch(_:)`` clamp to the frozen utterance
///   bounds in memory; ``commitPreferences()`` persists them (the sliders call
///   it when editing ends).
/// - ``selectVoice(_:)`` persists immediately because it is a discrete choice.
/// - ``preview(text:)`` speaks a short sample through the injected
///   ``TTSService`` with the current voice, rate and pitch; ``stopPreview()``
///   cancels it. A generation token keeps a stale preview from overwriting a
///   newer one (NFR-013).
///
/// Errors are content-free ``TTSError``/``RepositoryError`` values; no
/// utterance text reaches errors or logs (NFR-023).
@MainActor
@Observable
public final class TTSSettingsViewModel {
  /// Installed offline voices. Protocol only.
  public let voiceCatalog: any TTSVoiceCatalog

  /// Speech service used by the preview, or `nil` when the host injects none
  /// and the preview control is hidden.
  public let ttsService: (any TTSService)?

  /// Settings storage read for the primary language. Protocol only.
  public let settingsRepository: any SettingsRepository

  /// Store of the voice, rate and pitch values. Documented temporary adapter
  /// until ``AppSettings`` gains TTS fields.
  public let preferencesStore: any TTSVoicePreferencesStore

  /// Installed voices in catalog order.
  public private(set) var voices: [TTSVoice] = []

  /// ``voices`` grouped by language, in catalog order.
  public private(set) var voiceGroups: [TTSVoiceGroup] = []

  /// Selected voice identifier, or `nil` for automatic selection.
  public private(set) var selectedVoiceIdentifier: String?

  /// Current speech rate.
  public private(set) var rate = TTSUtterance.normalRate

  /// Current pitch multiplier.
  public private(set) var pitch = TTSUtterance.normalPitch

  /// Primary language from the stored profile, used for the preview when no
  /// voice is selected.
  public private(set) var primaryLanguage = LanguageTag.english

  /// Resolved availability of an offline pt-BR voice, or `nil` before load.
  public private(set) var brazilianPortugueseAvailability: VoiceAvailability?

  /// Whether the initial load is in flight.
  public private(set) var isLoading = false

  /// Whether the initial load finished at least once.
  public private(set) var hasLoaded = false

  /// Whether a preview is playing.
  public private(set) var isPreviewing = false

  /// Last preview failure, content-free. `nil` after a successful call.
  public private(set) var previewError: TTSError?

  /// Last settings-repository read failure, content-free.
  public private(set) var settingsError: RepositoryError?

  /// Token of the newest preview or stop. A preview only applies its result
  /// while it is still the newest.
  private var previewGeneration: UInt64 = 0

  /// Creates the view model.
  ///
  /// - Parameters:
  ///   - voiceCatalog: Installed offline voices, a fake in tests.
  ///   - ttsService: Speech service for the preview, a fake in tests. `nil`
  ///     hides the preview control.
  ///   - settingsRepository: Stored settings, read for the primary language.
  ///   - preferencesStore: Voice/rate/pitch storage. Defaults to the
  ///     `UserDefaults` adapter; tests pass an in-memory fake.
  public init(
    voiceCatalog: any TTSVoiceCatalog,
    ttsService: (any TTSService)? = nil,
    settingsRepository: any SettingsRepository,
    preferencesStore: any TTSVoicePreferencesStore = UserDefaultsTTSVoicePreferencesStore()
  ) {
    self.voiceCatalog = voiceCatalog
    self.ttsService = ttsService
    self.settingsRepository = settingsRepository
    self.preferencesStore = preferencesStore
  }

  // MARK: Derived state

  /// Whether the device has any installed system voice.
  public var hasAnyVoice: Bool {
    !voices.isEmpty
  }

  /// The selected voice, or `nil` for automatic selection or a voice that is
  /// no longer installed.
  public var selectedVoice: TTSVoice? {
    guard let selectedVoiceIdentifier else {
      return nil
    }
    return voices.first { $0.identifier == selectedVoiceIdentifier }
  }

  /// Language of the preview: the selected voice's language, otherwise the
  /// stored primary language.
  public var previewLanguage: LanguageTag {
    selectedVoice?.language ?? primaryLanguage
  }

  /// Whether the host injected a speech service, so the preview is shown.
  public var canPreview: Bool {
    ttsService != nil
  }

  /// Whether the missing-pt-BR explanation is shown. Only after a load and
  /// only when the catalog reports the language unavailable (FR-058).
  public var showsPortugueseUnavailableNotice: Bool {
    hasLoaded && brazilianPortugueseAvailability?.isAvailable == false
  }

  /// Name of the voice that speaks instead when pt-BR is missing, or `nil`
  /// when the device has no usable voice at all.
  public var brazilianPortugueseFallbackVoiceName: String? {
    brazilianPortugueseAvailability?.fallbackVoice?.name
  }

  /// The values the sliders and picker currently show.
  public var currentPreferences: TTSVoicePreferences {
    TTSVoicePreferences(
      voiceIdentifier: selectedVoiceIdentifier, rate: rate, pitch: pitch
    ).clamped()
  }

  // MARK: Loading

  /// Loads stored preferences, installed voices, pt-BR availability and the
  /// primary language.
  ///
  /// A failing settings read is reported in ``settingsError`` and does not
  /// stop the voice controls: they work with the defaults and the English
  /// preview.
  public func load() async {
    guard !isLoading else {
      return
    }
    isLoading = true
    let stored = (await preferencesStore.load()).clamped()
    let installedVoices = await voiceCatalog.availableVoices()
    let installedIdentifiers = Set(installedVoices.map(\.identifier))
    voices = installedVoices
    voiceGroups = Self.groups(of: installedVoices)
    if let storedVoice = stored.voiceIdentifier, installedIdentifiers.contains(storedVoice) {
      selectedVoiceIdentifier = storedVoice
    } else {
      selectedVoiceIdentifier = nil
    }
    rate = stored.rate
    pitch = stored.pitch
    await refreshPortugueseAvailability()
    do {
      let settings = try await settingsRepository.settings()
      primaryLanguage = settings.profile.primaryLanguage
      settingsError = nil
    } catch let repositoryError {
      settingsError = repositoryError
    }
    hasLoaded = true
    isLoading = false
  }

  // MARK: Rate and pitch

  /// Sets the speech rate, clamped to the frozen bounds, without persisting.
  ///
  /// The slider calls ``commitPreferences()`` when editing ends.
  public func updateRate(_ newValue: Double) {
    var candidate = currentPreferences
    candidate.rate = newValue
    rate = candidate.clamped().rate
  }

  /// Sets the pitch, clamped to the frozen bounds, without persisting.
  public func updatePitch(_ newValue: Double) {
    var candidate = currentPreferences
    candidate.pitch = newValue
    pitch = candidate.clamped().pitch
  }

  /// Persists the current voice, rate and pitch.
  public func commitPreferences() async {
    guard hasLoaded else {
      return
    }
    await preferencesStore.save(currentPreferences)
  }

  // MARK: Voice

  /// Selects `identifier` (or automatic with `nil`) and persists it.
  ///
  /// An identifier that is not installed selects automatic, so the picker can
  /// never point at a voice the device does not have.
  public func selectVoice(_ identifier: String?) async {
    let installed = identifier.flatMap { wanted in
      voices.first { $0.identifier == wanted }?.identifier
    }
    guard installed != selectedVoiceIdentifier else {
      return
    }
    selectedVoiceIdentifier = installed
    await preferencesStore.save(currentPreferences)
    await refreshPortugueseAvailability()
  }

  /// Re-resolves the offline pt-BR voice for the current selection.
  private func refreshPortugueseAvailability() async {
    brazilianPortugueseAvailability = await voiceCatalog.availability(
      for: .brazilianPortuguese, preferredIdentifier: selectedVoiceIdentifier)
  }

  // MARK: Preview

  /// Speaks `text` with the current voice, rate and pitch.
  ///
  /// Does nothing without an injected ``TTSService``. A newer preview or
  /// ``stopPreview()`` wins over an older one, also while the voice catalog is
  /// still resolving.
  public func preview(text: String) async {
    guard let ttsService else {
      return
    }
    previewGeneration &+= 1
    let current = previewGeneration
    let language = previewLanguage
    let availability = await voiceCatalog.availability(
      for: language, preferredIdentifier: selectedVoiceIdentifier)
    guard current == previewGeneration else {
      return
    }
    let utterance = TTSUtterance(
      text: text,
      language: language,
      voice: availability.voice,
      rate: rate,
      pitch: pitch
    )
    isPreviewing = true
    previewError = nil
    do {
      try await ttsService.speak(utterance)
      guard current == previewGeneration else {
        return
      }
      isPreviewing = false
    } catch {
      guard current == previewGeneration else {
        return
      }
      previewError = error
      isPreviewing = false
    }
  }

  /// Stops the preview and clears its speaking state.
  public func stopPreview() async {
    previewGeneration &+= 1
    isPreviewing = false
    previewError = nil
    await ttsService?.stop()
  }

  /// Clears the last preview error.
  public func clearPreviewError() {
    previewError = nil
  }

  // MARK: Grouping

  /// Groups `voices` by language, keeping the order they appear in.
  private static func groups(of voices: [TTSVoice]) -> [TTSVoiceGroup] {
    var order: [LanguageTag] = []
    var byLanguage: [LanguageTag: [TTSVoice]] = [:]
    for voice in voices {
      if byLanguage[voice.language] == nil {
        order.append(voice.language)
      }
      byLanguage[voice.language, default: []].append(voice)
    }
    return order.map { language in
      TTSVoiceGroup(language: language, voices: byLanguage[language] ?? [])
    }
  }
}
