import Foundation
import Observation
import VocalisContracts

/// View model of the Urgent board (`20-ui-specification.md`, section 6.3).
///
/// Needs no model: phrases come from ``UrgentPhraseProvider`` and speech goes
/// through the same ``PhraseSpeakViewModel`` pipeline as the phrase bank, so
/// the voice choice, the fallback notice and history behave the same.
@MainActor
@Observable
public final class UrgentBoardViewModel {
  /// Most tiles the board shows.
  public static let maximumTiles = 6

  /// The content language that follows the user's preferred language, for when
  /// no profile says otherwise.
  public nonisolated static func language(
    preferred: [String] = Locale.preferredLanguages
  ) -> LanguageTag {
    preferred.first?.lowercased().hasPrefix("pt") == true ? .brazilianPortuguese : .english
  }

  /// Speak pipeline of the tiles and of Show large.
  public let speaker: PhraseSpeakViewModel

  /// Language of the phrases.
  public let language: LanguageTag

  /// Tiles, at most ``maximumTiles``, in the provider's order.
  public private(set) var phrases: [UrgentPhrase] = []

  /// Whether a load finished successfully.
  public private(set) var hasLoaded = false

  /// Last load failure, content-free.
  public private(set) var error: RepositoryError?

  /// The sentence last tapped: what "Show it large" shows.
  public private(set) var lastSpoken: UrgentPhrase?

  private let provider: any UrgentPhraseProvider

  public init(
    provider: any UrgentPhraseProvider,
    ttsService: any TTSService,
    voiceCatalog: any TTSVoiceCatalog,
    language: LanguageTag = .english,
    preferredVoiceIdentifier: String? = nil,
    historyRecording: (any HistoryRecording)? = nil
  ) {
    self.provider = provider
    self.language = language
    self.speaker = PhraseSpeakViewModel(
      ttsService: ttsService,
      voiceCatalog: voiceCatalog,
      preferredVoiceIdentifier: preferredVoiceIdentifier,
      historyRecording: historyRecording
    )
  }

  public var showsEmptyState: Bool {
    hasLoaded && phrases.isEmpty
  }

  public func load() async {
    do {
      let loaded = try await provider.urgentPhrases(language: language)
      phrases = Array(loaded.prefix(Self.maximumTiles))
      hasLoaded = true
      error = nil
    } catch let loadError {
      error = loadError
    }
  }

  /// Speaks `phrase` at once, over anything already being said.
  public func speak(_ phrase: UrgentPhrase) async {
    lastSpoken = phrase
    await speaker.speak(Self.item(for: phrase))
  }

  public func stop() async {
    await speaker.stop()
  }

  /// The pipeline takes phrase bank items; urgent phrases are never stored.
  static func item(for phrase: UrgentPhrase) -> PhraseItem {
    PhraseItem(
      id: phrase.id,
      text: phrase.text,
      language: phrase.language,
      source: .seeded,
      createdAt: Date(timeIntervalSince1970: 0),
      updatedAt: Date(timeIntervalSince1970: 0)
    )
  }
}
