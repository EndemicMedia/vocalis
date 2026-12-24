import Foundation
import Observation
import VocalisContracts

/// State of the Urgent board. Needs no model and no network.
@MainActor
@Observable
public final class UrgentBoardModel {
  /// The board shows this many tiles.
  public static let tileLimit = 6

  public private(set) var phrases: [UrgentPhrase] = []
  public private(set) var hasLoaded = false
  /// The tile being spoken.
  public private(set) var speakingID: UUID?
  /// The last tap did not produce speech.
  public private(set) var hasFailed = false

  private let provider: (any UrgentPhraseProvider)?
  private let ttsService: (any TTSService)?
  private let language: LanguageTag
  private var generation: UInt64 = 0

  public init(
    provider: (any UrgentPhraseProvider)?,
    ttsService: (any TTSService)?,
    language: LanguageTag
  ) {
    self.provider = provider
    self.ttsService = ttsService
    self.language = language
  }

  /// The content language that follows the user's preferred language.
  public nonisolated static func language(
    preferred: [String] = Locale.preferredLanguages
  ) -> LanguageTag {
    preferred.first?.lowercased().hasPrefix("pt") == true ? .brazilianPortuguese : .english
  }

  public func load() async {
    let loaded = try? await provider?.urgentPhrases(language: language)
    phrases = Array((loaded ?? []).prefix(Self.tileLimit))
    hasLoaded = true
  }

  /// Speaks `phrase` at once, replacing anything being said.
  public func speak(_ phrase: UrgentPhrase) async {
    generation &+= 1
    let current = generation
    hasFailed = false
    speakingID = phrase.id
    var failed = false
    if let ttsService {
      do {
        try await ttsService.speak(TTSUtterance(text: phrase.text, language: phrase.language))
      } catch {
        failed = true
      }
    } else {
      failed = true
    }
    guard current == generation else { return }
    speakingID = nil
    hasFailed = failed
  }

  public func stop() async {
    generation &+= 1
    speakingID = nil
    await ttsService?.stop()
  }
}
