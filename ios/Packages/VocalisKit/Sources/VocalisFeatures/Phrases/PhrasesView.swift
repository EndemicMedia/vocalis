import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Phrases screen (sections 6.5 and 6.8): searchable tiles in groups, an Edit
/// mode, an editor panel beside or below the tiles, delete with Undo, and the
/// speaking capsule. No sheets and no dialogs.
///
/// Depends only on ``PhraseRepository`` and, when the host wires speech, on
/// ``TTSService`` and ``TTSVoiceCatalog``. The shell owns the navigation stack
/// and the `screen-phrases` identifier. Every control carries an identifier
/// from ``PhrasesAccessibilityID`` for E2E-02 and E2E-03.
public struct PhrasesView: View {
  private enum Editor: Equatable {
    case add(text: String)
    case edit(PhraseItem)

    var id: String {
      switch self {
      case .add(let text): "add-\(text)"
      case .edit(let phrase): phrase.id.uuidString
      }
    }
  }

  private struct LargeText {
    let text: String
    var phrase: PhraseItem?
  }

  /// Width from which the editor stands beside the tiles.
  private static let besideWidth: CGFloat = 760
  private static let editorWidth: CGFloat = 400
  private static let tileWidth: CGFloat = 260
  private static let editorAnchor = "editor"

  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @State private var viewModel: PhrasesViewModel
  @State private var editor: Editor?
  @State private var isEditing = false
  @State private var selectedGroup = PhraseGroup.all
  @State private var showsCapsule = false
  @State private var largeText: LargeText?
  @FocusState private var isSearchFocused: Bool

  private let strings: PhrasesStrings
  private let screenIdentifier: String?
  private let speakViewModel: PhraseSpeakViewModel?
  private let speakStrings: PhraseSpeakStrings
  private let outputStrings: OutputCardStrings

  /// Creates the screen around `viewModel`.
  ///
  /// - Parameters:
  ///   - viewModel: Screen state over a ``PhraseRepository``.
  ///   - strings: String source. Defaults to the system language.
  ///   - screenIdentifier: Identifier for the whole screen, or `nil` when
  ///     the host already sets `screen-phrases`.
  ///   - speakViewModel: Speak pipeline presented from a row tap, or `nil`
  ///     to keep rows as plain text.
  ///   - speakStrings: Phrase-speak string source.
  ///   - outputStrings: Output card string source.
  public init(
    viewModel: PhrasesViewModel,
    strings: PhrasesStrings = PhrasesStrings(),
    screenIdentifier: String? = nil,
    speakViewModel: PhraseSpeakViewModel? = nil,
    speakStrings: PhraseSpeakStrings = PhraseSpeakStrings(),
    outputStrings: OutputCardStrings = OutputCardStrings()
  ) {
    _viewModel = State(initialValue: viewModel)
    self.strings = strings
    self.screenIdentifier = screenIdentifier
    self.speakViewModel = speakViewModel
    self.speakStrings = speakStrings
    self.outputStrings = outputStrings
  }

  /// Creates the screen with a view model over `repository`.
  public init(
    repository: any PhraseRepository,
    defaultLanguage: LanguageTag = .english,
    strings: PhrasesStrings = PhrasesStrings(),
    screenIdentifier: String? = nil
  ) {
    self.init(
      viewModel: PhrasesViewModel(repository: repository, defaultLanguage: defaultLanguage),
      strings: strings,
      screenIdentifier: screenIdentifier
    )
  }

  /// Creates the screen with a repository and the speak pipeline over
  /// `ttsService` and `voiceCatalog`.
  public init(
    repository: any PhraseRepository,
    ttsService: any TTSService,
    voiceCatalog: any TTSVoiceCatalog,
    defaultLanguage: LanguageTag = .english,
    preferredVoiceIdentifier: String? = nil,
    historyRecording: (any HistoryRecording)? = nil,
    strings: PhrasesStrings = PhrasesStrings(),
    speakStrings: PhraseSpeakStrings = PhraseSpeakStrings(),
    outputStrings: OutputCardStrings = OutputCardStrings(),
    screenIdentifier: String? = nil
  ) {
    self.init(
      viewModel: PhrasesViewModel(repository: repository, defaultLanguage: defaultLanguage),
      strings: strings,
      screenIdentifier: screenIdentifier,
      speakViewModel: PhraseSpeakViewModel(
        ttsService: ttsService,
        voiceCatalog: voiceCatalog,
        preferredVoiceIdentifier: preferredVoiceIdentifier,
        historyRecording: historyRecording
      ),
      speakStrings: speakStrings,
      outputStrings: outputStrings
    )
  }

  public var body: some View {
    VStack(spacing: 0) {
      searchField
      content
    }
    .searchShortcut(strings.searchLabel) { isSearchFocused = true }
    .accessibilityHidden(largeText != nil)
    .disabled(largeText != nil)
    .vocalisBackground(.background)
    .navigationTitle(Text(verbatim: strings.screenTitle))
    .toolbar {
      ToolbarItemGroup(placement: .primaryAction) {
        if largeText == nil {
          addButton
          editModeButton
        }
      }
    }
    .safeAreaInset(edge: .bottom) { bottomBars }
    .overlay { showLargeStage }
    .modifier(ScreenIdentifierModifier(identifier: screenIdentifier))
    .onDisappear(perform: stopSpeech)
    // One structured load path: a search change cancels the previous task
    // and starts the next one, and the view model drops any older result
    // that still finishes late.
    .task(id: viewModel.searchText) {
      await viewModel.load()
    }
    .onChange(of: viewModel.pendingUndo?.id, initial: true) { _, deletionID in
      guard deletionID != nil else { return }
      AccessibilityNotification.Announcement(strings.undoMessage).post()
    }
  }

  // MARK: Title actions

  private var addButton: some View {
    Button {
      open(.add(text: ""))
    } label: {
      Label {
        Text(verbatim: strings.addTitle)
      } icon: {
        Image(systemName: "plus")
          .accessibilityHidden(true)
      }
    }
    .vocalisTouchTarget(primary: true)
    .accessibilityLabel(Text(verbatim: strings.addTitle))
    .accessibilityHint(Text(verbatim: strings.addHint))
    .accessibilityIdentifier(PhrasesAccessibilityID.add)
  }

  private var editModeButton: some View {
    let title = isEditing ? strings.string(PhrasesStringKey.editDone) : strings.editAction
    return Button {
      nextAction()
      isEditing.toggle()
    } label: {
      // A symbol, as Add: text in a toolbar does not follow Dynamic Type.
      Label {
        Text(verbatim: title)
      } icon: {
        Image(systemName: isEditing ? "checkmark" : "pencil")
          .accessibilityHidden(true)
      }
    }
    .vocalisTouchTarget(primary: true)
    .accessibilityLabel(Text(verbatim: title))
    .accessibilityAddTraits(isEditing ? .isSelected : [])
    .accessibilityIdentifier(PhrasesAccessibilityID.editMode)
  }

  // MARK: Layout

  private var content: some View {
    GeometryReader { proxy in
      if proxy.size.width >= Self.besideWidth && !dynamicTypeSize.isAccessibilitySize,
        editor != nil
      {
        HStack(alignment: .top, spacing: 0) {
          ScrollView { bank(width: proxy.size.width - Self.editorWidth) }
          ScrollView { editorPanel.vocalisPadding(VocalisSpacing.m) }
            .frame(width: Self.editorWidth)
        }
      } else {
        ScrollViewReader { scroller in
          ScrollView {
            // Above the tiles: below them the keyboard covers Save.
            editorPanel
              .vocalisPadding(VocalisSpacing.m)
              .id(Self.editorAnchor)
            bank(width: proxy.size.width)
          }
          // The keyboard hides Save at large text sizes; a scroll puts it away.
          .scrollDismissesKeyboard(.interactively)
          .onChange(of: editor?.id, initial: true) { _, id in
            if id != nil { scroller.scrollTo(Self.editorAnchor, anchor: .top) }
          }
        }
      }
    }
  }

  @ViewBuilder
  private func bank(width: CGFloat) -> some View {
    if viewModel.isLoading && !viewModel.hasLoaded {
      loadingState
    } else if viewModel.showsEmptyState {
      emptyState
    } else if viewModel.showsNoResultsState {
      noResultsState
    } else {
      tiles(width: width)
    }
  }

  @ViewBuilder
  private var editorPanel: some View {
    if let editor {
      panel(for: editor).id(editor.id)
    }
  }

  private func panel(for editor: Editor) -> PhraseFormView {
    let phrase: PhraseItem? = if case .edit(let edited) = editor { edited } else { nil }
    var draft = PhraseFormDraft(language: viewModel.defaultLanguage)
    if case .add(let text) = editor { draft.text = text }
    if let phrase { draft = PhraseFormDraft(phrase: phrase) }
    return PhraseFormView(
      title: phrase == nil ? strings.addTitle : strings.editTitle,
      initialDraft: draft,
      showsFavoriteToggle: true,
      strings: strings,
      errorText: errorText,
      onHear: speakViewModel.map { model in
        { draft in
          showsCapsule = true
          Task { await model.preview(draft.content) }
        }
      },
      onClose: close
    ) { draft in
      await save(draft, over: phrase)
    }
  }

  // MARK: Show large

  @ViewBuilder
  private var showLargeStage: some View {
    if let largeText {
      ShowLargeView(
        text: largeText.text,
        isSpeaking: speakViewModel?.isSpeaking ?? false,
        onSpeak: speakViewModel.map { model in
          {
            Task {
              if let phrase = largeText.phrase {
                await model.speak(phrase)
              } else {
                await model.replay()
              }
            }
          }
        },
        onStop: { Task { await speakViewModel?.stop() } },
        onClose: {
          self.largeText = nil
          if !showsCapsule { stopSpeech() }
        }
      )
    }
  }

  // MARK: Search field

  /// Search field with an explicit identifier and clear action, instead of
  /// the system search controller whose element does not reliably carry
  /// identifiers (the same reason the shell bar is built from buttons).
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
      .focused($isSearchFocused)
      .accessibilityLabel(Text(verbatim: strings.searchLabel))
      .accessibilityHint(Text(verbatim: strings.searchHint))
      .accessibilityIdentifier(PhrasesAccessibilityID.search)
      if !viewModel.searchText.isEmpty {
        Button {
          viewModel.searchText = ""
        } label: {
          Label {
            Text(verbatim: strings.searchClearAction)
          } icon: {
            Image(systemName: "xmark.circle.fill")
              .accessibilityHidden(true)
          }
          .vocalisTouchTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: strings.searchClearAction))
        .accessibilityIdentifier(PhrasesAccessibilityID.searchClear)
      }
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(minHeight: VocalisTouchTarget.primary)
    .vocalisSurface(.control)
    .padding(.horizontal, VocalisSpacing.m)
    .padding(.vertical, VocalisSpacing.xs)
  }

  // MARK: States

  private var loadingState: some View {
    VStack(spacing: VocalisSpacing.m) {
      ProgressView()
        .accessibilityHidden(true)
      Text(verbatim: strings.loadingLabel)
        .vocalisFont(.body)
        .vocalisForeground(.textSecondary)
    }
    .frame(maxWidth: .infinity)
    .vocalisPadding(VocalisSpacing.xl)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: strings.loadingLabel))
    .accessibilityIdentifier(PhrasesAccessibilityID.loadingState)
  }

  private var emptyState: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      Image(systemName: "text.quote")
        .vocalisFont(.largeTitle)
        .vocalisForeground(.textSecondary)
        .accessibilityHidden(true)
      Text(verbatim: strings.emptyTitle)
        .vocalisFont(.title)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
      Text(verbatim: strings.emptyBody)
        .vocalisFont(.body)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
      VocalisButton(.filled, action: { open(.add(text: "")) }) {
        Text(verbatim: strings.addTitle)
      }
      .accessibilityLabel(Text(verbatim: strings.addTitle))
      .accessibilityHint(Text(verbatim: strings.addHint))
      .accessibilityIdentifier(PhrasesAccessibilityID.emptyAdd)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.l)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(PhrasesAccessibilityID.emptyState)
  }

  private var noResultsState: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      Image(systemName: "magnifyingglass")
        .vocalisFont(.largeTitle)
        .vocalisForeground(.textSecondary)
        .accessibilityHidden(true)
      Text(verbatim: strings.noResultsTitle)
        .vocalisFont(.title)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
      Text(verbatim: strings.noResultsBody)
        .vocalisFont(.body)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
      VocalisButton(.plain) {
        viewModel.searchText = ""
      } label: {
        Text(verbatim: strings.searchClearAction)
      }
      VocalisButton(.filled) {
        open(.add(text: viewModel.searchText))
      } label: {
        Text(
          verbatim: String(
            format: strings.string(PhrasesStringKey.noResultsAdd), viewModel.searchText))
      }
      .accessibilityIdentifier(PhrasesAccessibilityID.noResultsAdd)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.l)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(PhrasesAccessibilityID.noResultsState)
  }

  // MARK: Tiles

  private var groups: [PhraseGroup] {
    PhraseGroup.groups(for: viewModel.phrases)
  }

  /// A group whose tag went away falls back to All.
  private var shownGroup: PhraseGroup {
    groups.contains(selectedGroup) ? selectedGroup : .all
  }

  /// A search looks in every group.
  private var shownPhrases: [PhraseItem] {
    viewModel.isSearching
      ? viewModel.phrases : viewModel.phrases.filter(shownGroup.contains)
  }

  private func columnCount(width: CGFloat) -> Int {
    guard !dynamicTypeSize.isAccessibilitySize else { return 1 }
    return min(3, max(1, Int(width / Self.tileWidth)))
  }

  private func tiles(width: CGFloat) -> some View {
    let columns = Array(
      repeating: GridItem(.flexible(), spacing: VocalisSpacing.s, alignment: .top),
      count: columnCount(width: width))
    return VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      if !viewModel.isSearching {
        PhraseGroupChips(groups: groups, selected: shownGroup, strings: strings) {
          selectedGroup = $0
        }
      }
      if shownPhrases.isEmpty {
        Text(verbatim: strings.string(PhrasesStringKey.groupFavoritesEmpty))
          .vocalisFont(.body)
          .vocalisForeground(.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      LazyVGrid(columns: columns, spacing: VocalisSpacing.s) {
        ForEach(shownPhrases) { phrase in
          tile(for: phrase)
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityLabel(Text(verbatim: strings.listLabel))
      .accessibilityIdentifier(PhrasesAccessibilityID.list)
    }
    .vocalisPadding(VocalisSpacing.m)
  }

  private func tile(for phrase: PhraseItem) -> PhraseRowView {
    PhraseRowView(
      phrase: phrase,
      strings: strings,
      onToggleFavorite: {
        nextAction()
        Task { _ = await viewModel.toggleFavorite(phrase) }
      },
      onEdit: { open(.edit(phrase)) },
      onDelete: { delete(phrase) },
      onSpeak: { speak(phrase) },
      onShowLarge: { largeText = LargeText(text: phrase.text, phrase: phrase) },
      isEditing: isEditing,
      isSpeaking: speakViewModel?.isSpeaking == true
        && speakViewModel?.spokenPhrase?.id == phrase.id
    )
  }

  // MARK: Bottom bars

  private var bottomBars: some View {
    VStack(spacing: VocalisSpacing.xs) {
      if isEditing {
        Text(verbatim: strings.string(PhrasesStringKey.editNote))
          .vocalisFont(.callout)
          .vocalisForeground(.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityIdentifier(PhrasesAccessibilityID.editNote)
      }
      if let speakViewModel, showsCapsule || speakViewModel.isSpeaking,
        speakViewModel.displayedText != nil
      {
        SpeakingCapsule(
          viewModel: speakViewModel, strings: speakStrings, outputStrings: outputStrings
        ) { text in
          largeText = LargeText(text: text, phrase: speakViewModel.spokenPhrase)
        }
      }
      if viewModel.showsUndoBar {
        undoBar
      }
      if let error = viewModel.error {
        errorBanner(error)
      }
    }
  }

  // MARK: Undo and errors

  private var undoBar: some View {
    HStack(spacing: VocalisSpacing.m) {
      Text(verbatim: strings.undoMessage)
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
      Spacer()
      VocalisButton(.filled, action: { Task { _ = await viewModel.undoLastDeletion() } }) {
        Text(verbatim: strings.undoAction)
      }
      .accessibilityHint(Text(verbatim: strings.undoHint))
      .accessibilityIdentifier(PhrasesAccessibilityID.undoAction)
      VocalisButton(.plain, action: { viewModel.dismissUndo() }) {
        Text(verbatim: strings.undoDismissAction)
      }
      .accessibilityIdentifier(PhrasesAccessibilityID.undoDismiss)
    }
    .vocalisPadding(VocalisSpacing.m)
    .vocalisSurface(
      .control, in: RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous)
    )
    .padding(.horizontal, VocalisSpacing.m)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(PhrasesAccessibilityID.undoBar)
  }

  private func errorBanner(_ error: RepositoryError) -> some View {
    Label(strings.errorText(for: error), systemImage: "exclamationmark.triangle")
      .vocalisFont(.callout)
      .vocalisForeground(.statusError)
      .vocalisPadding(VocalisSpacing.m)
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      .accessibilityLabel(Text(verbatim: strings.errorText(for: error)))
      .accessibilityIdentifier(PhrasesAccessibilityID.errorState)
  }

  // MARK: Helpers

  private var errorText: String? {
    viewModel.error.map { strings.errorText(for: $0) }
  }

  /// Undo and the finished capsule stay only until the next action.
  private func nextAction() {
    viewModel.dismissUndo()
    showsCapsule = false
  }

  private func speak(_ phrase: PhraseItem) {
    guard let speakViewModel else { return }
    nextAction()
    showsCapsule = true
    Task { await speakViewModel.speak(phrase) }
  }

  private func open(_ new: Editor) {
    nextAction()
    viewModel.clearError()
    editor = new
  }

  private func close() {
    editor = nil
    viewModel.clearError()
  }

  private func delete(_ phrase: PhraseItem) {
    nextAction()
    if editor == .edit(phrase) { close() }
    Task { _ = await viewModel.deletePhrase(id: phrase.id) }
  }

  private func save(_ draft: PhraseFormDraft, over phrase: PhraseItem?) async -> Bool {
    nextAction()
    guard let phrase else {
      guard let added = await viewModel.addPhrase(from: draft) else { return false }
      // The new phrase must be on screen.
      if !shownGroup.contains(added) { selectedGroup = .all }
      return true
    }
    guard await viewModel.updatePhrase(phrase, from: draft) != nil else { return false }
    // An edit keeps the favourite flag by contract, so it is set on its own.
    if draft.isFavorite != phrase.isFavorite {
      return await viewModel.setFavorite(draft.isFavorite, forPhraseID: phrase.id) != nil
    }
    return true
  }

  /// Speech never continues without Stop on screen. `stop` is harmless when
  /// idle and also invalidates a speak still resolving its voice.
  private func stopSpeech() {
    guard let speakViewModel else { return }
    Task { await speakViewModel.stop() }
  }
}

/// Adds a container identifier only when one is given.
private struct ScreenIdentifierModifier: ViewModifier {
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
