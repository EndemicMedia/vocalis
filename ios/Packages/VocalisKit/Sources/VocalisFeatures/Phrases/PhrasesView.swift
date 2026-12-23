import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Phrases screen: searchable cards with a favorites section, add, edit,
/// favorite, delete with confirmation, and session-scoped undo (V2-T08),
/// plus tap-to-speak through the V3 speak pipeline (V3-T05).
///
/// Holds a ``PhrasesViewModel`` that depends only on the frozen
/// ``PhraseRepository`` protocol and an optional ``PhraseSpeakViewModel``
/// that depends only on ``TTSService`` and ``TTSVoiceCatalog``; no concrete
/// persistence, speech or model type is visible here. The shell owns the
/// navigation stack and the `screen-phrases` identifier, so this view sets
/// only the navigation title and creates no stack of its own. Until the
/// composition root wires this screen in place of ``PhrasesPlaceholderView``,
/// callers build it with a repository, or with a repository and the speak
/// services:
///
///     PhrasesView(repository: repository)
///     PhrasesView(repository: repository, ttsService: tts, voiceCatalog: voices)
///
/// Without a speak view model the rows stay as in V2 (plain text); with one,
/// tapping a phrase speaks it immediately and presents the output card with
/// stop, replay/retry, voice-availability notice and error fallback. Empty
/// and no-search-results states are distinct. Delete asks for confirmation,
/// then shows the undo bar until it is used or dismissed. Every action is at
/// least 44 pt (primary actions 56 pt), text follows Dynamic Type through the
/// design tokens, and every control carries a stable identifier from
/// ``PhrasesAccessibilityID`` for E2E-02 and E2E-03.
public struct PhrasesView: View {
  @State private var viewModel: PhrasesViewModel
  @State private var isShowingAddForm = false
  @State private var isShowingSpeakCard = false
  @State private var phraseBeingEdited: PhraseItem?
  @State private var phraseShownLarge: PhraseItem?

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
      Group {
        if viewModel.isLoading && !viewModel.hasLoaded {
          loadingState
        } else if viewModel.showsEmptyState {
          ScrollView { emptyState }
        } else if viewModel.showsNoResultsState {
          ScrollView { noResultsState }
        } else {
          phraseList
        }
      }
    }
    .accessibilityHidden(phraseShownLarge != nil)
    .disabled(phraseShownLarge != nil)
    .vocalisBackground(.background)
    .navigationTitle(Text(verbatim: strings.screenTitle))
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        if phraseShownLarge == nil {
          Button {
            presentAddForm()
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
      }
    }
    .safeAreaInset(edge: .bottom) {
      if viewModel.showsUndoBar {
        undoBar
      }
      if let error = viewModel.error {
        errorBanner(error)
      }
    }
    .confirmationDialog(
      strings.deleteConfirmTitle,
      isPresented: deleteConfirmationBinding,
      titleVisibility: .visible
    ) {
      Button(strings.deleteConfirmAction, role: .destructive) {
        // Capture before the Task runs: dismissing the dialog clears the
        // pending phrase through the isPresented binding, and the task would
        // otherwise find nothing to delete.
        let phrase = viewModel.phrasePendingDeletion
        Task {
          guard let phrase else { return }
          _ = await viewModel.deletePhrase(id: phrase.id)
        }
      }
      .accessibilityIdentifier(PhrasesAccessibilityID.deleteConfirm)
      Button(strings.cancelAction, role: .cancel) {
        viewModel.cancelDelete()
      }
    } message: {
      Text(verbatim: strings.deleteConfirmBody)
    }
    .sheet(
      isPresented: $isShowingAddForm,
      onDismiss: { viewModel.clearError() }
    ) {
      PhraseFormView(
        title: strings.addTitle,
        initialDraft: PhraseFormDraft(language: viewModel.defaultLanguage),
        showsFavoriteToggle: true,
        strings: strings,
        errorText: errorText
      ) { draft in
        await viewModel.addPhrase(from: draft) != nil
      }
    }
    .sheet(
      item: $phraseBeingEdited,
      onDismiss: { viewModel.clearError() }
    ) { phrase in
      PhraseFormView(
        title: strings.editTitle,
        initialDraft: PhraseFormDraft(phrase: phrase),
        showsFavoriteToggle: false,
        strings: strings,
        errorText: errorText
      ) { draft in
        await viewModel.updatePhrase(phrase, from: draft) != nil
      }
    }
    .overlay { showLargeStage }
    .modifier(ScreenIdentifierModifier(identifier: screenIdentifier))
    .onDisappear(perform: stopSpeechAfterCardDismiss)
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
    .sheet(isPresented: $isShowingSpeakCard, onDismiss: stopSpeechAfterCardDismiss) {
      if let speakViewModel {
        PhraseSpeakCardView(
          viewModel: speakViewModel,
          strings: speakStrings,
          outputStrings: outputStrings
        )
        .presentationDragIndicator(.visible)
      }
    }
  }

  // MARK: Show large

  @ViewBuilder
  private var showLargeStage: some View {
    if let phrase = phraseShownLarge {
      ShowLargeView(
        text: phrase.text,
        isSpeaking: speakViewModel?.isSpeaking ?? false,
        onSpeak: speakViewModel.map { model in
          { Task { await model.speak(phrase) } }
        },
        onStop: { Task { await speakViewModel?.stop() } },
        onClose: {
          phraseShownLarge = nil
          stopSpeechAfterCardDismiss()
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
      TextField(strings.searchLabel, text: $viewModel.searchText)
        .vocalisFont(.body)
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
    .frame(maxWidth: .infinity, maxHeight: .infinity)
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
      VocalisButton(.filled, action: { presentAddForm() }) {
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
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.l)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(PhrasesAccessibilityID.noResultsState)
  }

  // MARK: List

  private var phraseList: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: VocalisSpacing.s) {
        if !viewModel.favoritePhrases.isEmpty {
          sectionHeader(
            strings.favoritesSectionTitle,
            identifier: PhrasesAccessibilityID.favoritesSection)
          ForEach(viewModel.favoritePhrases) { phrase in
            row(for: phrase)
          }
        }
        if !viewModel.otherPhrases.isEmpty {
          sectionHeader(
            strings.otherSectionTitle, identifier: PhrasesAccessibilityID.otherSection)
          ForEach(viewModel.otherPhrases) { phrase in
            row(for: phrase)
          }
        }
      }
      .vocalisPadding(VocalisSpacing.m)
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(Text(verbatim: strings.listLabel))
    .accessibilityIdentifier(PhrasesAccessibilityID.list)
  }

  private func sectionHeader(_ title: String, identifier: String) -> some View {
    Text(verbatim: title)
      .vocalisFont(.headline)
      .vocalisForeground(.textSecondary)
      .accessibilityAddTraits(.isHeader)
      .accessibilityIdentifier(identifier)
  }

  private func row(for phrase: PhraseItem) -> some View {
    PhraseRowView(
      phrase: phrase,
      strings: strings,
      onToggleFavorite: { Task { _ = await viewModel.toggleFavorite(phrase) } },
      onEdit: { presentEditForm(phrase) },
      onDelete: { viewModel.requestDelete(phrase) },
      onSpeak: speakViewModel.map { model in
        {
          isShowingSpeakCard = true
          Task { await model.speak(phrase) }
        }
      },
      onShowLarge: { phraseShownLarge = phrase }
    )
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisSurface(
      .card, in: RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous))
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

  /// Opens the add form without a stale error from an earlier action.
  private func presentAddForm() {
    viewModel.clearError()
    isShowingAddForm = true
  }

  /// Opens the edit form without a stale error from an earlier action.
  private func presentEditForm(_ phrase: PhraseItem) {
    viewModel.clearError()
    phraseBeingEdited = phrase
  }

  private var deleteConfirmationBinding: Binding<Bool> {
    Binding(
      get: { viewModel.phrasePendingDeletion != nil },
      set: { isPresented in
        if !isPresented {
          viewModel.cancelDelete()
        }
      }
    )
  }

  /// Stops speech when the card is dismissed (Done or swipe), so audio never
  /// continues without visible controls. `stop` is harmless when idle and also
  /// invalidates a speak that is still resolving its voice.
  private func stopSpeechAfterCardDismiss() {
    guard let speakViewModel else {
      return
    }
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
