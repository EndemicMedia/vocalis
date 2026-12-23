import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Root view of a destination: the placeholder of each of the five screens.
///
/// Plug it into the `content` builder of ``ShellNavigationView``:
///
///     ShellNavigationView(shell: shell) { DestinationRootView(destination: $0) }
///
/// Each destination gets its own view (``CommunicatePlaceholderView`` and so
/// on), so a real screen replaces one case without touching the others. The
/// shell container sets `screen-<destination>`; pass `screenIdentifier` only
/// in a host without it. No view here creates a `NavigationStack`.
public struct DestinationRootView<Accessory: View>: View {
  private let destination: AppDestination
  private let strings: ShellStrings
  private let screenIdentifier: String?
  private let accessory: Accessory
  private let phraseRepository: (any PhraseRepository)?
  private let historyRepository: (any HistoryRepository)?
  private let settingsRepository: (any SettingsRepository)?
  private let ttsService: (any TTSService)?
  private let ttsVoiceCatalog: (any TTSVoiceCatalog)?
  private let historyRecording: (any HistoryRecording)?
  private let expansionService: (any ExpansionService)?
  private let candidateSaving: (any CandidateSaving)?

  /// Creates the root view of `destination`.
  ///
  /// - Parameters:
  ///   - destination: Destination to show.
  ///   - strings: String source. Defaults to the system language.
  ///   - screenIdentifier: Identifier for the whole screen, or `nil` when the
  ///     host already sets `screen-<destination>`.
  ///   - accessory: Extra content below the text of the placeholder.
  public init(
    destination: AppDestination,
    strings: ShellStrings = .current,
    screenIdentifier: String? = nil,
    phraseRepository: (any PhraseRepository)? = nil,
    historyRepository: (any HistoryRepository)? = nil,
    settingsRepository: (any SettingsRepository)? = nil,
    ttsService: (any TTSService)? = nil,
    ttsVoiceCatalog: (any TTSVoiceCatalog)? = nil,
    historyRecording: (any HistoryRecording)? = nil,
    expansionService: (any ExpansionService)? = nil,
    candidateSaving: (any CandidateSaving)? = nil,
    @ViewBuilder accessory: () -> Accessory
  ) {
    self.destination = destination
    self.strings = strings
    self.screenIdentifier = screenIdentifier
    self.phraseRepository = phraseRepository
    self.historyRepository = historyRepository
    self.settingsRepository = settingsRepository
    self.ttsService = ttsService
    self.ttsVoiceCatalog = ttsVoiceCatalog
    self.historyRecording = historyRecording
    self.expansionService = expansionService
    self.candidateSaving = candidateSaving
    self.accessory = accessory()
  }

  public var body: some View {
    switch destination {
    case .communicate:
      if let expansionService, let candidateSaving, let ttsService {
        ExpansionView(
          viewModel: ExpansionSessionStore.shared.viewModel(
            expansionService: expansionService,
            candidateSaving: candidateSaving,
            ttsService: ttsService
          ),
          screenIdentifier: screenIdentifier
        )
      } else {
        CommunicatePlaceholderView(
          strings: strings, screenIdentifier: screenIdentifier, accessory: { accessory })
      }
    case .phrases:
      if let phraseRepository, let ttsService, let ttsVoiceCatalog {
        PhrasesView(
          repository: phraseRepository,
          ttsService: ttsService,
          voiceCatalog: ttsVoiceCatalog,
          historyRecording: historyRecording,
          screenIdentifier: screenIdentifier
        )
      } else if let phraseRepository {
        PhrasesView(repository: phraseRepository, screenIdentifier: screenIdentifier)
      } else {
        PhrasesPlaceholderView(
          strings: strings, screenIdentifier: screenIdentifier, accessory: { accessory })
      }
    case .history:
      if let historyRepository, let settingsRepository {
        HistoryView(
          historyRepository: historyRepository,
          settingsRepository: settingsRepository,
          ttsService: ttsService,
          phraseRepository: phraseRepository,
          screenIdentifier: screenIdentifier
        )
      } else {
        HistoryPlaceholderView(
          strings: strings, screenIdentifier: screenIdentifier, accessory: { accessory })
      }
    case .personalize:
      PersonalizePlaceholderView(
        strings: strings, screenIdentifier: screenIdentifier, accessory: { accessory })
    case .settings:
      SettingsPlaceholderView(
        strings: strings, screenIdentifier: screenIdentifier, accessory: { accessory })
    }
  }
}

extension DestinationRootView where Accessory == EmptyView {
  /// Creates the root view of `destination` without extra content.
  public init(
    destination: AppDestination, strings: ShellStrings = .current,
    screenIdentifier: String? = nil
  ) {
    self.init(destination: destination, strings: strings, screenIdentifier: screenIdentifier) {
      EmptyView()
    }
  }
}

#if DEBUG
  #Preview("Communicate") {
    NavigationStack { DestinationRootView(destination: .communicate) }
  }

  #Preview("Settings, Portuguese") {
    NavigationStack {
      DestinationRootView(destination: .settings, strings: ShellStrings(localeIdentifier: "pt-BR"))
    }
  }

  #Preview("History, Accessibility 5, dark") {
    NavigationStack { DestinationRootView(destination: .history) }
      .dynamicTypeSize(.accessibility5)
      .preferredColorScheme(.dark)
  }
#endif
