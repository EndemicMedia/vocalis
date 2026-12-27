import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// History grouped by conversation, with a conversation view, speak again,
/// search, delete with Undo and export (`20-ui-specification.md`, section 6.6).
///
/// From 760 pt wide the list and the conversation stand side by side;
/// otherwise the conversation replaces the list and Back returns. Sentence
/// rows are ``HistoryRowView``, so their identifiers are unchanged.
public struct ConversationHistoryView: View {
  @State private var viewModel: ConversationHistoryViewModel
  @State private var isConfirmingClearAll = false
  @Environment(\.scenePhase) private var scenePhase
  @AccessibilityFocusState private var isExportTitleFocused: Bool
  @FocusState private var isSearchFocused: Bool

  private let strings: HistoryStrings
  private let screenIdentifier: String?

  /// Width from which list and conversation stand side by side.
  private static let wideWidth: CGFloat = 760
  private static let listWidth: CGFloat = 340

  public init(
    viewModel: ConversationHistoryViewModel,
    strings: HistoryStrings = HistoryStrings(),
    screenIdentifier: String? = nil
  ) {
    _viewModel = State(initialValue: viewModel)
    self.strings = strings
    self.screenIdentifier = screenIdentifier
  }

  public init(
    historyRepository: any HistoryRepository,
    settingsRepository: any SettingsRepository,
    conversationRepository: (any ConversationRepository)? = nil,
    ttsService: (any TTSService)? = nil,
    phraseRepository: (any PhraseRepository)? = nil,
    exporter: (any HistoryExporting)? = nil,
    strings: HistoryStrings = HistoryStrings(),
    screenIdentifier: String? = nil
  ) {
    self.init(
      viewModel: ConversationHistoryViewModel(
        historyRepository: historyRepository,
        settingsRepository: settingsRepository,
        conversationRepository: conversationRepository,
        ttsService: ttsService,
        phraseRepository: phraseRepository,
        exporter: exporter),
      strings: strings,
      screenIdentifier: screenIdentifier)
  }

  private var base: HistoryViewModel { viewModel.base }

  public var body: some View {
    GeometryReader { proxy in
      content(isWide: proxy.size.width >= Self.wideWidth)
        .frame(width: proxy.size.width, height: proxy.size.height)
    }
    .vocalisBackground(.background)
    .navigationTitle(Text(verbatim: strings.screenTitle))
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button {
          isConfirmingClearAll = true
        } label: {
          Label {
            Text(verbatim: strings.clearAction)
          } icon: {
            Image(systemName: "trash").accessibilityHidden(true)
          }
          .vocalisTouchTarget(primary: true)
        }
        .accessibilityLabel(Text(verbatim: strings.clearAction))
        .accessibilityHint(Text(verbatim: strings.clearHint))
        .accessibilityIdentifier(HistoryAccessibilityID.clearAction)
      }
    }
    .safeAreaInset(edge: .bottom) { bottomBars }
    .confirmationDialog(
      strings.clearConfirmTitle, isPresented: $isConfirmingClearAll, titleVisibility: .visible
    ) {
      Button(strings.clearConfirmAction, role: .destructive) {
        Task { await viewModel.clearAll() }
      }
      .accessibilityIdentifier(HistoryAccessibilityID.clearConfirm)
      Button(strings.cancelAction, role: .cancel) {}
    } message: {
      Text(verbatim: strings.clearConfirmBody)
    }
    .modifier(ConversationHistoryIdentifier(identifier: screenIdentifier))
    .task {
      HistoryExportTemporaryFiles.removeAll()
      await viewModel.load()
    }
    .onChange(of: viewModel.pendingDeletion) { _, deletion in
      guard deletion != nil else { return }
      announce("\(text(HistoryBrowseStringKey.deleted)) \(text(HistoryBrowseStringKey.undo))")
    }
    .onChange(of: base.savedPhrase?.id) { _, savedID in
      guard savedID != nil else { return }
      announce(strings.savedFeedback)
    }
    .onChange(of: base.ttsError) { _, failure in
      guard failure != nil else { return }
      announce(strings.speakErrorText)
    }
    // Undo goes away when the app leaves the front, so nothing "deleted" is
    // left on disk.
    .onChange(of: scenePhase) { _, phase in
      guard phase != .active else { return }
      Task { await viewModel.commitPendingDeletion() }
    }
    .onDisappear {
      HistoryExportTemporaryFiles.removeAll()
      Task {
        await viewModel.commitPendingDeletion()
        await base.stopSpeaking()
      }
    }
  }

  private func text(_ key: String) -> String {
    strings.string(key)
  }

  private func announce(_ message: String) {
    AccessibilityNotification.Announcement(message).post()
  }

  // MARK: Layout

  @ViewBuilder
  private func content(isWide: Bool) -> some View {
    let groups = viewModel.groups()
    if viewModel.exportGroupID != nil {
      exportLayout(isWide: isWide)
    } else {
      VStack(spacing: 0) {
        searchField
        if viewModel.showsLoadingState {
          loadingState
        } else if viewModel.showsDisabledState {
          stateView(
            symbol: "clock.badge.xmark", title: strings.disabledTitle,
            body: strings.disabledBody, identifier: HistoryAccessibilityID.disabledState)
        } else if viewModel.showsEmptyState {
          stateView(
            symbol: "clock.arrow.circlepath", title: strings.emptyTitle, body: strings.emptyBody,
            identifier: HistoryAccessibilityID.emptyState)
        } else if groups.isEmpty && !SearchQuery(viewModel.searchText).isEmpty {
          stateView(
            symbol: "magnifyingglass", title: strings.noResultsTitle, body: strings.noResultsBody,
            identifier: HistoryAccessibilityID.noResultsState)
        } else {
          if viewModel.showsDisabledBanner {
            disabledBanner
          }
          browser(groups, isWide: isWide)
        }
      }
    }
  }

  @ViewBuilder
  private func browser(_ groups: [HistoryBrowseGroup], isWide: Bool) -> some View {
    let selected = groups.first { $0.id == viewModel.selectedGroupID }
    if isWide {
      let shown = selected ?? groups.first
      HStack(spacing: 0) {
        groupList(groups, selectedID: shown?.id)
          .frame(width: Self.listWidth)
        Divider()
        if let shown {
          detail(shown, showsBack: false)
        } else {
          Text(verbatim: text(HistoryBrowseStringKey.choose))
            .vocalisFont(.body)
            .vocalisForeground(.textSecondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityIdentifier(HistoryBrowseAccessibilityID.detailEmpty)
        }
      }
    } else if let selected {
      detail(selected, showsBack: true)
    } else {
      groupList(groups, selectedID: nil)
    }
  }

  // MARK: Search

  private var searchField: some View {
    HStack(spacing: VocalisSpacing.s) {
      Image(systemName: "magnifyingglass")
        .vocalisForeground(.textSecondary)
        .accessibilityHidden(true)
      TextField(
        strings.searchLabel, text: $viewModel.searchText,
        prompt: .searchPrompt(strings.searchLabel)
      )
      .vocalisFont(.body)
      .frame(minHeight: VocalisTouchTarget.minimum)
      .focused($isSearchFocused)
      .accessibilityLabel(Text(verbatim: strings.searchLabel))
      .accessibilityHint(Text(verbatim: strings.searchHint))
      .accessibilityIdentifier(HistoryAccessibilityID.search)
      if !viewModel.searchText.isEmpty {
        Button {
          viewModel.searchText = ""
        } label: {
          Label {
            Text(verbatim: strings.searchClearAction)
          } icon: {
            Image(systemName: "xmark.circle.fill").accessibilityHidden(true)
          }
          .vocalisTouchTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: strings.searchClearAction))
        .accessibilityIdentifier(HistoryAccessibilityID.searchClear)
      }
    }
    .vocalisPadding(VocalisSpacing.m)
    .vocalisBackground(.surface)
    .searchShortcut(strings.searchLabel) { isSearchFocused = true }
  }

  // MARK: States

  private var loadingState: some View {
    VStack(spacing: VocalisSpacing.m) {
      ProgressView().accessibilityHidden(true)
      Text(verbatim: strings.loadingLabel)
        .vocalisFont(.body)
        .vocalisForeground(.textSecondary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: strings.loadingLabel))
    .accessibilityIdentifier(HistoryAccessibilityID.loadingState)
  }

  private func stateView(symbol: String, title: String, body: String, identifier: String)
    -> some View
  {
    ScrollView {
      VStack(alignment: .leading, spacing: VocalisSpacing.m) {
        Image(systemName: symbol)
          .vocalisFont(.largeTitle)
          .vocalisForeground(.textSecondary)
          .accessibilityHidden(true)
        Text(verbatim: title)
          .vocalisFont(.title)
          .vocalisForeground(.textPrimary)
          .fixedSize(horizontal: false, vertical: true)
        Text(verbatim: body)
          .vocalisFont(.body)
          .vocalisForeground(.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .vocalisPadding(VocalisSpacing.l)
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(identifier)
    }
  }

  private var disabledBanner: some View {
    Label(strings.disabledBanner, systemImage: "clock.badge.xmark")
      .vocalisFont(.callout)
      .vocalisForeground(.textSecondary)
      .vocalisPadding(VocalisSpacing.m)
      .frame(maxWidth: .infinity, alignment: .leading)
      .vocalisBackground(.surface)
      .accessibilityElement(children: .combine)
      .accessibilityLabel(Text(verbatim: strings.disabledBanner))
      .accessibilityIdentifier(HistoryAccessibilityID.disabledBanner)
  }

  // MARK: List

  private func groupList(_ groups: [HistoryBrowseGroup], selectedID: String?) -> some View {
    let calendar = Calendar.autoupdatingCurrent
    let days = groups.map { calendar.startOfDay(for: $0.group.latestActivity) }
    return ScrollView {
      LazyVStack(alignment: .leading, spacing: VocalisSpacing.xs) {
        ForEach(Array(groups.enumerated()), id: \.element.id) { index, group in
          if index == 0 || days[index] != days[index - 1] {
            Text(verbatim: dayTitle(days[index], calendar: calendar))
              .vocalisFont(.headline)
              .vocalisForeground(.textSecondary)
              .accessibilityAddTraits(.isHeader)
              .padding(.top, VocalisSpacing.s)
          }
          groupRow(group, isSelected: group.id == selectedID)
        }
      }
      .vocalisPadding(VocalisSpacing.m)
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(Text(verbatim: strings.listLabel))
    .accessibilityIdentifier(HistoryAccessibilityID.list)
  }

  private func groupRow(_ group: HistoryBrowseGroup, isSelected: Bool) -> some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous)
    return Button {
      Task { await viewModel.select(group.id) }
    } label: {
      HStack(spacing: VocalisSpacing.s) {
        Image(
          systemName: group.conversationID == nil
            ? "square.grid.2x2" : "bubble.left.and.bubble.right"
        )
        .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
          Text(verbatim: title(of: group))
            .vocalisFont(.bodyEmphasized)
            .vocalisForeground(.textPrimary)
          Text(verbatim: meta(of: group))
            .vocalisFont(.callout)
            .vocalisForeground(.textSecondary)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
      }
      .vocalisPadding(VocalisSpacing.m)
      .frame(maxWidth: .infinity, minHeight: VocalisTouchTarget.place, alignment: .leading)
      .background(
        isSelected ? VocalisColor.accentSoft.color : VocalisColor.surface.color, in: shape
      )
      .contentShape(shape)
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
    .accessibilityIdentifier(identifier(of: group))
  }

  private func title(of group: HistoryBrowseGroup) -> String {
    if group.conversationID == nil {
      return text(HistoryBrowseStringKey.singlePhrases)
    }
    return group.record?.title ?? strings.conversationTitle(partner: group.record?.partnerLabel)
  }

  private func meta(of group: HistoryBrowseGroup) -> String {
    var parts: [String] = []
    if group.conversationID != nil {
      parts.append(group.startedAt.formatted(date: .omitted, time: .shortened))
    }
    if let minutes = group.durationMinutes {
      parts.append(strings.minutes(minutes))
    }
    parts.append(strings.youSaid(group.group.entries.count))
    return parts.joined(separator: " · ")
  }

  private func identifier(of group: HistoryBrowseGroup) -> String {
    if let id = group.conversationID {
      return HistoryBrowseAccessibilityID.conversation(id)
    }
    return HistoryBrowseAccessibilityID.singlePhrases(
      HistoryBrowse.dayKey(group.startedAt, calendar: .autoupdatingCurrent))
  }

  private func dayTitle(_ day: Date, calendar: Calendar) -> String {
    if calendar.isDateInToday(day) { return text(HistoryBrowseStringKey.today) }
    if calendar.isDateInYesterday(day) { return text(HistoryBrowseStringKey.yesterday) }
    return day.formatted(date: .long, time: .omitted)
  }

  // MARK: Conversation

  private func detail(_ group: HistoryBrowseGroup, showsBack: Bool) -> some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: VocalisSpacing.m) {
        if showsBack {
          VocalisButton(.plain) {
            Task { await viewModel.select(nil) }
          } label: {
            Label(text(HistoryBrowseStringKey.back), systemImage: "chevron.backward")
          }
          .keyboardShortcut(.cancelAction)
          .accessibilityIdentifier(HistoryBrowseAccessibilityID.back)
        }
        header(group)
        if let summary = group.record?.summary, !summary.isEmpty, let id = group.conversationID {
          summaryCard(summary, conversationID: id)
        }
        Text(verbatim: text(HistoryBrowseStringKey.saidHeading))
          .vocalisFont(.callout)
          .vocalisForeground(.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
        // A conversation reads in order; single phrases are a log, newest
        // first (FR-064).
        ForEach(
          group.conversationID == nil
            ? Array(group.shownEntries.reversed()) : group.shownEntries
        ) { entry in
          sentence(entry)
        }
      }
      .vocalisPadding(VocalisSpacing.m)
    }
    .id(group.id)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(HistoryBrowseAccessibilityID.detail)
  }

  private func header(_ group: HistoryBrowseGroup) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: title(of: group))
        .vocalisFont(.title)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier(HistoryBrowseAccessibilityID.title)
      Text(
        verbatim: group.startedAt.formatted(date: .long, time: .omitted) + " · " + meta(of: group)
      )
      .vocalisFont(.callout)
      .vocalisForeground(.textSecondary)
      .fixedSize(horizontal: false, vertical: true)
      ViewThatFits(in: .horizontal) {
        HStack(spacing: VocalisSpacing.s) { headerButtons(group) }
        VStack(alignment: .leading, spacing: VocalisSpacing.s) { headerButtons(group) }
      }
    }
  }

  @ViewBuilder
  private func headerButtons(_ group: HistoryBrowseGroup) -> some View {
    if viewModel.exporter != nil {
      VocalisButton(.filled) {
        Task { await viewModel.startExport(of: group) }
      } label: {
        Label(text(HistoryBrowseStringKey.exportAction), systemImage: "square.and.arrow.up")
      }
      .accessibilityIdentifier(HistoryBrowseAccessibilityID.export)
    }
    VocalisButton(.plain) {
      Task { await viewModel.delete(group.deletion) }
    } label: {
      Label(
        text(
          group.conversationID == nil
            ? HistoryBrowseStringKey.deleteGroup : HistoryBrowseStringKey.deleteConversation),
        systemImage: "trash")
    }
    .accessibilityIdentifier(HistoryBrowseAccessibilityID.deleteConversation)
  }

  private func summaryCard(_ summary: ConversationSummary, conversationID: UUID) -> some View {
    let parts: [(String, [String])] = [
      (HistoryBrowseStringKey.summaryTopic, [summary.topic].compactMap(\.self)),
      (HistoryBrowseStringKey.summaryAgreed, summary.agreed),
      (HistoryBrowseStringKey.summaryPromised, summary.userPromised),
      (HistoryBrowseStringKey.summaryOpen, summary.openQuestions),
    ].filter { !$0.1.isEmpty }
    return VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: text(HistoryBrowseStringKey.summaryTitle))
        .vocalisFont(.headline)
        .vocalisForeground(.textSecondary)
      ForEach(parts, id: \.0) { part in
        VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
          Text(verbatim: text(part.0))
            .vocalisFont(.bodyEmphasized)
          ForEach(Array(part.1.enumerated()), id: \.offset) { _, item in
            Text(verbatim: item)
              .vocalisFont(.body)
          }
        }
        .vocalisForeground(.textPrimary)
      }
      if viewModel.canDeleteSummary {
        VocalisButton(.plain) {
          Task { await viewModel.delete(.summary(conversationID: conversationID)) }
        } label: {
          Label(text(HistoryBrowseStringKey.summaryDelete), systemImage: "trash")
        }
        .accessibilityIdentifier(HistoryBrowseAccessibilityID.summaryDelete)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisSurface(
      .soft, in: RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous)
    )
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(HistoryBrowseAccessibilityID.summary)
  }

  private func sentence(_ entry: HistoryEntry) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
      HistoryRowView(
        entry: entry,
        strings: strings,
        isSpeaking: base.isSpeaking(entry),
        onSpeak: base.canSpeak
          ? { Task<Void, Never> { await viewModel.speak(entry) } } : nil,
        onSavePhrase: base.canSavePhrase
          ? { Task<Void, Never> { await viewModel.saveAsPhrase(entry) } } : nil,
        onDelete: { Task { await viewModel.delete(.entry(entry.id)) } })
      if let own = entry.heardText ?? entry.inputText, own != entry.text {
        Text(verbatim: strings.ownWords(own))
          .vocalisFont(.callout)
          .vocalisForeground(.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.horizontal, VocalisSpacing.s)
          .accessibilityIdentifier(HistoryAccessibilityID.row(entry: entry) + "-own-words")
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisSurface(
      .card, in: RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous))
  }

  // MARK: Export

  @ViewBuilder
  private func exportLayout(isWide: Bool) -> some View {
    if isWide {
      HStack(spacing: 0) {
        ScrollView { exportOptions }
          .frame(width: Self.listWidth)
        Divider()
        exportPreview
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    } else {
      ScrollView {
        VStack(spacing: 0) {
          exportOptions
          exportPreview.frame(height: 480)
        }
      }
    }
  }

  private var exportOptions: some View {
    let hasSummary =
      viewModel.conversations.first {
        "conversation-\($0.id.uuidString)" == viewModel.exportGroupID
      }?.summary?.isEmpty == false
    return VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      VocalisButton(.plain) {
        HistoryExportTemporaryFiles.removeAll()
        viewModel.endExport()
      } label: {
        Label(text(HistoryBrowseStringKey.back), systemImage: "chevron.backward")
      }
      .keyboardShortcut(.cancelAction)
      .accessibilityIdentifier(HistoryBrowseAccessibilityID.exportBack)
      Text(verbatim: text(HistoryBrowseStringKey.exportTitle))
        .vocalisFont(.title)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($isExportTitleFocused)
        .onAppear { isExportTitleFocused = true }
      Text(verbatim: text(HistoryBrowseStringKey.exportFileType))
        .vocalisFont(.headline)
        .vocalisForeground(.textSecondary)
      formatButton(
        .pdf, key: HistoryBrowseStringKey.exportPDF,
        identifier: HistoryBrowseAccessibilityID.exportPDF)
      formatButton(
        .markdown, key: HistoryBrowseStringKey.exportMarkdown,
        identifier: HistoryBrowseAccessibilityID.exportMarkdown)
      Label(text(HistoryBrowseStringKey.exportSpoken), systemImage: "lock")
        .vocalisFont(.body)
      choiceToggle(
        \.includesOwnWords, key: HistoryBrowseStringKey.exportOwnWords,
        identifier: HistoryBrowseAccessibilityID.exportOwnWords)
      choiceToggle(
        \.includesTimes, key: HistoryBrowseStringKey.exportTimes,
        identifier: HistoryBrowseAccessibilityID.exportTimes)
      if hasSummary {
        choiceToggle(
          \.includesSummary, key: HistoryBrowseStringKey.exportSummary,
          identifier: HistoryBrowseAccessibilityID.exportSummary)
      }
      shareButton
      Text(verbatim: text(HistoryBrowseStringKey.exportShareNote))
        .vocalisFont(.callout)
        .vocalisForeground(.textSecondary)
    }
    .vocalisForeground(.textPrimary)
    .fixedSize(horizontal: false, vertical: true)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.m)
  }

  private func formatButton(_ format: HistoryExportFormat, key: String, identifier: String)
    -> some View
  {
    let isSelected = viewModel.exportChoices.format == format
    return VocalisButton(isSelected ? .outline : .plain) {
      var choices = viewModel.exportChoices
      choices.format = format
      viewModel.setExportChoices(choices)
    } label: {
      Label(text(key), systemImage: isSelected ? "checkmark.circle.fill" : "circle")
    }
    .accessibilityAddTraits(isSelected ? .isSelected : [])
    .accessibilityIdentifier(identifier)
  }

  private func choiceToggle(
    _ path: WritableKeyPath<HistoryExportChoices, Bool> & Sendable, key: String,
    identifier: String
  ) -> some View {
    let isOn = Binding(
      get: { viewModel.exportChoices[keyPath: path] },
      set: { value in
        var choices = viewModel.exportChoices
        choices[keyPath: path] = value
        viewModel.setExportChoices(choices)
      })
    return Toggle(isOn: isOn) {
      Text(verbatim: text(key)).vocalisFont(.body)
    }
    .frame(minHeight: VocalisTouchTarget.primary)
    .accessibilityIdentifier(identifier)
  }

  @ViewBuilder
  private var exportPreview: some View {
    if viewModel.exportFailed {
      VStack(spacing: VocalisSpacing.m) {
        Label(text(HistoryBrowseStringKey.exportFailed), systemImage: "exclamationmark.triangle")
          .vocalisFont(.body)
          .vocalisForeground(.statusError)
        VocalisButton(.plain) {
          viewModel.makeExportFile()
        } label: {
          Text(verbatim: text(HistoryBrowseStringKey.exportRetry))
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(HistoryBrowseAccessibilityID.exportFailed)
    } else if let file = viewModel.exportFile {
      HistoryExportPreview(file: file)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: text(HistoryBrowseStringKey.exportPreview)))
        .accessibilityIdentifier(HistoryBrowseAccessibilityID.exportPreview)
    }
  }

  @ViewBuilder
  private var shareButton: some View {
    let title = text(HistoryBrowseStringKey.exportShare)
    if let file = viewModel.exportFile {
      ShareLink(item: HistoryShareFile(file: file), preview: SharePreview(file.fileName)) {
        Label(title, systemImage: "square.and.arrow.up")
          .vocalisFont(.bodyEmphasized)
          .foregroundStyle(VocalisColor.onPrimary.color)
          .frame(minHeight: VocalisTouchTarget.primary)
      }
      .buttonStyle(.borderedProminent)
      .buttonBorderShape(.capsule)
      .tint(VocalisColor.primary.color)
      .accessibilityIdentifier(HistoryBrowseAccessibilityID.exportShare)
    } else {
      VocalisButton(.filled, action: {}) {
        Label(title, systemImage: "square.and.arrow.up")
      }
      .disabled(true)
      .accessibilityIdentifier(HistoryBrowseAccessibilityID.exportShare)
    }
  }

  // MARK: Bottom bars

  private var bottomBars: some View {
    VStack(spacing: VocalisSpacing.xs) {
      if viewModel.pendingDeletion != nil {
        undoBar
      }
      if base.speakingEntryID != nil {
        stopBar
      }
      if base.savedPhrase != nil {
        notice(
          strings.savedFeedback, symbol: "checkmark.circle.fill", color: .textPrimary,
          identifier: HistoryAccessibilityID.savedFeedback,
          dismissIdentifier: HistoryAccessibilityID.dismissFeedback
        ) { base.dismissSavedFeedback() }
      }
      if base.ttsError != nil {
        notice(
          strings.speakErrorText, symbol: "speaker.slash.fill", color: .statusError,
          identifier: HistoryAccessibilityID.speakErrorState,
          dismissIdentifier: HistoryAccessibilityID.dismissSpeakError
        ) { base.clearTTSError() }
      }
      if let error = viewModel.error {
        Label(strings.errorText(for: error), systemImage: "exclamationmark.triangle")
          .vocalisFont(.callout)
          .vocalisForeground(.statusError)
          .vocalisPadding(VocalisSpacing.m)
          .frame(maxWidth: .infinity, alignment: .leading)
          .vocalisBackground(.surface)
          .accessibilityElement(children: .combine)
          .accessibilityLabel(Text(verbatim: strings.errorText(for: error)))
          .accessibilityIdentifier(HistoryAccessibilityID.errorState)
      }
    }
  }

  private var undoBar: some View {
    HStack(spacing: VocalisSpacing.m) {
      Text(verbatim: text(HistoryBrowseStringKey.deleted))
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
      VocalisButton(.filled) {
        viewModel.undoDeletion()
      } label: {
        Label(text(HistoryBrowseStringKey.undo), systemImage: "arrow.uturn.backward")
      }
      .accessibilityIdentifier(HistoryBrowseAccessibilityID.undoAction)
    }
    .vocalisPadding(VocalisSpacing.s)
    .vocalisSurface(.control)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(HistoryBrowseAccessibilityID.undoBar)
  }

  private var stopBar: some View {
    let output = OutputCardStrings()
    return VocalisButton(.stop, size: .large) {
      Task { await base.stopSpeaking() }
    } label: {
      Label(output.stopAction, systemImage: "stop.fill")
        .frame(maxWidth: .infinity)
    }
    .accessibilityHint(Text(verbatim: output.stopHint))
    .accessibilityIdentifier("history-stop")
    .vocalisPadding(VocalisSpacing.m)
    .vocalisBackground(.surface)
  }

  private func notice(
    _ message: String, symbol: String, color: VocalisColor, identifier: String,
    dismissIdentifier: String, dismiss: @escaping @MainActor () -> Void
  ) -> some View {
    HStack(spacing: VocalisSpacing.m) {
      Label(message, systemImage: symbol)
        .vocalisFont(.callout)
        .vocalisForeground(color)
        .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: VocalisSpacing.s)
      Button(action: dismiss) {
        Text(verbatim: strings.dismissAction)
          .vocalisFont(.bodyEmphasized)
          .vocalisTouchTarget()
      }
      .accessibilityIdentifier(dismissIdentifier)
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisBackground(.surface)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(identifier)
  }
}

/// Adds a container identifier only when one is given.
private struct ConversationHistoryIdentifier: ViewModifier {
  let identifier: String?

  func body(content: Content) -> some View {
    if let identifier {
      content
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    } else {
      content
    }
  }
}
