import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Sections of Settings, in order.
public enum SettingsSectionID: String, Sendable, CaseIterable {
  case conversation
  case showing
  case voice
  case you
  case history
  case model
  case accessibility
}

/// Settings on one screen: the list of sections and the open one, side by side
/// where there is room and one at a time where there is not. No sheets and no
/// pushed screens.
public struct SettingsView: View {
  @State private var viewModel: SettingsViewModel
  @State private var voiceViewModel: TTSSettingsViewModel?
  @State private var historyViewModel: HistorySettingsViewModel?
  @State private var selection: SettingsSectionID?
  @State private var query = ""
  @FocusState private var isSearchFocused: Bool
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  private let strings: SettingsStrings
  private let screenIdentifier: String?
  private let onRunSetupAgain: (@MainActor () -> Void)?
  private let modelProvider: (any OnDeviceModelAvailabilityProviding)?
  private let setupStrings: SetupStrings

  /// - Parameters:
  ///   - availableModes: Modes this build offers, as given to
  ///     ``ConversationSession``.
  ///   - ttsVoiceCatalog: `nil` hides the Voice section.
  ///   - historyRepository: `nil` hides the History section.
  ///   - screenIdentifier: `nil` when the host already sets `screen-settings`.
  ///   - onConversationSettingsChange: For a running conversation.
  ///   - onRunSetupAgain: `nil` hides "Run set-up again".
  ///   - modelProvider: `nil` shows the model's state as unknown.
  public init(
    settingsRepository: any SettingsRepository,
    availableModes: Set<ConversationMode>,
    historyRepository: (any HistoryRepository)? = nil,
    ttsService: (any TTSService)? = nil,
    ttsVoiceCatalog: (any TTSVoiceCatalog)? = nil,
    strings: SettingsStrings = SettingsStrings(),
    screenIdentifier: String? = nil,
    onConversationSettingsChange: (@MainActor (ConversationSettings) -> Void)? = nil,
    onRunSetupAgain: (@MainActor () -> Void)? = nil,
    modelProvider: (any OnDeviceModelAvailabilityProviding)? = nil,
    setupStrings: SetupStrings = SetupStrings()
  ) {
    _viewModel = State(
      initialValue: SettingsViewModel(
        settingsRepository: settingsRepository,
        availableModes: availableModes,
        onChange: onConversationSettingsChange))
    _voiceViewModel = State(
      initialValue: ttsVoiceCatalog.map {
        TTSSettingsViewModel(
          voiceCatalog: $0, ttsService: ttsService, settingsRepository: settingsRepository)
      })
    _historyViewModel = State(
      initialValue: historyRepository.map {
        HistorySettingsViewModel(
          settingsRepository: settingsRepository, historyRepository: $0)
      })
    self.strings = strings
    self.screenIdentifier = screenIdentifier
    self.onRunSetupAgain = onRunSetupAgain
    self.modelProvider = modelProvider
    self.setupStrings = setupStrings
  }

  private var isTwoColumn: Bool {
    horizontalSizeClass != .compact && !dynamicTypeSize.isAccessibilitySize
  }

  private var sections: [SettingsSectionID] {
    SettingsSectionID.allCases.filter {
      switch $0 {
      case .voice: voiceViewModel != nil
      case .history: historyViewModel != nil
      case .conversation, .showing, .you, .model, .accessibility: true
      }
    }
  }

  /// Sections whose name or rows contain the search text.
  private var matchingSections: [SettingsSectionID] {
    let search = SearchQuery(query)
    guard !search.isEmpty else { return sections }
    return sections.filter { section in
      ([title(section)] + rowNames(section)).contains {
        $0.localizedStandardContains(query.trimmingCharacters(in: .whitespaces))
      }
    }
  }

  private var openSection: SettingsSectionID? {
    guard isTwoColumn else { return selection }
    if let selection, matchingSections.contains(selection) { return selection }
    return matchingSections.first
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      titleRow
      if viewModel.error != nil {
        errorRow
      }
      if isTwoColumn {
        HStack(alignment: .top, spacing: VocalisSpacing.l) {
          ScrollView { sectionList }
            .frame(width: VocalisSidebarWidth.minimum)
          if let openSection { detail(openSection) }
        }
      } else if let openSection {
        VocalisButton(.plain, size: .small) {
          open(nil)
        } label: {
          Label(strings(.back), systemImage: "chevron.backward")
        }
        .keyboardShortcut(.cancelAction)
        .accessibilityIdentifier(SettingsAccessibilityID.back)
        detail(openSection)
      } else {
        ScrollView { sectionList }
      }
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(screenIdentifier ?? SettingsAccessibilityID.root)
    .searchShortcut(searchLabel) { isSearchFocused = true }
    .task { await viewModel.load() }
    // In one column the matches are in the list, so it comes back.
    .onChange(of: query) { _, new in
      if !new.isEmpty && !isTwoColumn { selection = nil }
    }
  }

  private var titleRow: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: VocalisSpacing.m) {
        titleText
        Spacer()
        titleRowSearchField
      }
      VStack(alignment: .leading, spacing: VocalisSpacing.s) {
        titleText
        searchField
      }
    }
  }

  /// Beside the title, so the sections keep their room. At accessibility sizes
  /// a field of the sidebar's width would clip its own label.
  @ViewBuilder
  private var titleRowSearchField: some View {
    if dynamicTypeSize.isAccessibilitySize {
      searchField.fixedSize(horizontal: true, vertical: false)
    } else {
      searchField.frame(width: VocalisSidebarWidth.minimum)
    }
  }

  private var titleText: some View {
    Text(verbatim: strings(.title))
      .vocalisFont(.largeTitle)
      .vocalisForeground(.textPrimary)
      .accessibilityAddTraits(.isHeader)
      .accessibilityIdentifier(SettingsAccessibilityID.title)
  }

  private var searchLabel: String {
    setupStrings("Search settings", "Buscar nos ajustes")
  }

  private var searchField: some View {
    TextField(searchLabel, text: $query, prompt: .searchPrompt(searchLabel))
      .vocalisFont(.body)
      .focused($isSearchFocused)
      .vocalisPadding(VocalisSpacing.s)
      .frame(minHeight: VocalisTouchTarget.minimum)
      .vocalisSurface(.control)
      // The system draws the field's underline and icon with the tint; the asset accent fails the
      // contrast audit, the audited `primary` passes (NFR-036).
      .tint(VocalisColor.primary.color)
      .accessibilityLabel(Text(verbatim: searchLabel))
      .accessibilityIdentifier("settings-search")
  }

  private var errorRow: some View {
    HStack(spacing: VocalisSpacing.s) {
      Label(strings(.errorRead), systemImage: "exclamationmark.triangle")
        .vocalisFont(.callout)
        .vocalisForeground(.statusError)
        .accessibilityIdentifier(SettingsAccessibilityID.error)
      VocalisButton(.plain, size: .small) {
        Task { await viewModel.load() }
      } label: {
        Text(verbatim: strings(.retry))
      }
      .accessibilityIdentifier(SettingsAccessibilityID.retry)
    }
  }

  private var sectionList: some View {
    VStack(spacing: VocalisSpacing.s) {
      if matchingSections.isEmpty {
        Text(verbatim: setupStrings("No setting matches.", "Nenhum ajuste corresponde."))
          .vocalisFont(.body)
          .vocalisForeground(.textSecondary)
      }
      ForEach(matchingSections, id: \.self) { section in
        SettingsChoiceRow(
          title: title(section),
          detail: summary(section),
          isSelected: openSection == section,
          identifier: SettingsAccessibilityID.section(section.rawValue)
        ) {
          open(section)
        }
      }
    }
  }

  private func detail(_ section: SettingsSectionID) -> some View {
    ScrollView {
      VStack(alignment: .leading, spacing: VocalisSpacing.m) {
        switch section {
        case .conversation:
          ConversationSettingsSection(viewModel: viewModel, strings: strings)
        case .voice:
          if let voiceViewModel { TTSSettingsSection(viewModel: voiceViewModel) }
        case .you:
          PersonalizationSettingsSection(viewModel: viewModel, strings: strings)
        case .history:
          if let historyViewModel { HistorySettingsSection(viewModel: historyViewModel) }
          PrivacySettingsCard(strings: setupStrings)
        case .showing:
          ShowingSettingsSection(viewModel: viewModel, strings: setupStrings)
        case .model:
          ModelSettingsSection(viewModel: viewModel, strings: setupStrings)
            .task(id: viewModel.profile.primaryLanguage) {
              await viewModel.checkModel(with: modelProvider)
            }
        case .accessibility:
          AccessibilitySettingsSection(
            viewModel: viewModel, strings: setupStrings, setUpAgainTitle: strings(.setupAgain),
            onRunSetupAgain: onRunSetupAgain)
        }
      }
      .frame(maxWidth: VocalisContentWidth.readable, alignment: .leading)
      .disabled(!viewModel.hasLoaded)
    }
    .frame(maxWidth: .infinity)
    .id(section)
    .transition(.opacity)
  }

  private func open(_ section: SettingsSectionID?) {
    withVocalisAnimation(.standard, reduceMotion: reduceMotion) {
      selection = section
    }
  }

  private func title(_ section: SettingsSectionID) -> String {
    switch section {
    case .conversation: strings(.sectionConversation)
    case .voice: strings(.sectionVoice)
    case .you: strings(.sectionYou)
    case .history: strings(.sectionHistory)
    case .showing: setupStrings("What I show you", "O que eu mostro")
    case .model: setupStrings("AI on this iPad", "IA neste iPad")
    case .accessibility: setupStrings("Accessibility", "Acessibilidade")
    }
  }

  /// Names of the rows a section holds, for the search.
  private func rowNames(_ section: SettingsSectionID) -> [String] {
    switch section {
    case .conversation:
      [strings(.answerTitle), strings(.modeTitle), strings(.delayTitle), strings(.unsureTitle)]
    case .you:
      [
        strings(.languageTitle), strings(.nameTitle), strings(.styleTitle),
        strings(.instructionsTitle),
      ]
    case .showing:
      [
        setupStrings("How much to show", "Quanto mostrar"),
        setupStrings("Readings", "Leituras"), setupStrings("Tone", "Tom"),
        setupStrings("Style", "Estilo"), setupStrings("How it may land", "Como pode soar"),
      ]
    case .history: [setupStrings("What is kept", "O que é guardado")]
    case .accessibility:
      [setupStrings("Answer by voice", "Responder falando"), strings(.setupAgain)]
    case .voice, .model: []
    }
  }

  /// The current value in a few words, where one says it.
  private func summary(_ section: SettingsSectionID) -> String? {
    guard section == .conversation, let style = viewModel.conversation.answeringStyle else {
      return nil
    }
    return strings(style == .vocalisSpeaks ? .answerVocalis : .answerMe)
  }
}
