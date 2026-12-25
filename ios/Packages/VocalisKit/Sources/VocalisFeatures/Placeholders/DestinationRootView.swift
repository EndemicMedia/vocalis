import SwiftUI
import VocalisContracts
import VocalisConversation
import VocalisDesignSystem

/// Root view of a destination: the screen of the place, or its placeholder
/// while the host wires no services for it.
///
/// Plug it into the `content` builder of ``VocalisCanvas``:
///
///     VocalisCanvas(shell: shell) { DestinationRootView(destination: $0) }
///
/// ``VocalisCanvas`` owns the `NavigationStack`; pass `screenIdentifier` so
/// the screen carries `screen-<destination>`. No view here creates a stack.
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
  private let talkStore: TalkStore?
  private let conversationRepository: (any ConversationRepository)?
  private let historyExporter: (any HistoryExporting)?
  private let modelProvider: (any OnDeviceModelAvailabilityProviding)?
  private let onConversationSettingsChange: (@MainActor (ConversationSettings) -> Void)?
  private let onRunSetupAgain: (@MainActor () -> Void)?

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
    talkStore: TalkStore? = nil,
    conversationRepository: (any ConversationRepository)? = nil,
    historyExporter: (any HistoryExporting)? = nil,
    modelProvider: (any OnDeviceModelAvailabilityProviding)? = nil,
    onConversationSettingsChange: (@MainActor (ConversationSettings) -> Void)? = nil,
    onRunSetupAgain: (@MainActor () -> Void)? = nil,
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
    self.talkStore = talkStore
    self.conversationRepository = conversationRepository
    self.historyExporter = historyExporter
    self.modelProvider = modelProvider
    self.onConversationSettingsChange = onConversationSettingsChange
    self.onRunSetupAgain = onRunSetupAgain
    self.accessory = accessory()
  }

  public var body: some View {
    switch destination {
    case .communicate:
      if let talkStore {
        TalkPlace(
          store: talkStore, phraseRepository: phraseRepository,
          screenIdentifier: screenIdentifier)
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
        ConversationHistoryView(
          historyRepository: historyRepository,
          settingsRepository: settingsRepository,
          conversationRepository: conversationRepository,
          ttsService: ttsService,
          phraseRepository: phraseRepository,
          exporter: historyExporter,
          screenIdentifier: screenIdentifier
        )
      } else {
        HistoryPlaceholderView(
          strings: strings, screenIdentifier: screenIdentifier, accessory: { accessory })
      }
    case .settings:
      if let settingsRepository {
        SettingsView(
          settingsRepository: settingsRepository,
          availableModes: talkStore?.session.availableModes ?? [.choose],
          historyRepository: historyRepository,
          ttsService: ttsService,
          ttsVoiceCatalog: ttsVoiceCatalog,
          screenIdentifier: screenIdentifier,
          onConversationSettingsChange: onConversationSettingsChange,
          onRunSetupAgain: onRunSetupAgain,
          modelProvider: modelProvider
        )
      } else {
        SettingsPlaceholderView(
          strings: strings, screenIdentifier: screenIdentifier, accessory: { accessory })
      }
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
