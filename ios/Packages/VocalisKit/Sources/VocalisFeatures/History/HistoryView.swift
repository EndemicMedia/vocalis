import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// History screen: searchable list of recent utterances, per-entry speak,
/// save-as-phrase and delete with confirmation, clear all, empty state, and
/// the history-off state (V2-T09, row actions since V3-T09).
///
/// Holds a ``HistoryViewModel`` that depends only on the frozen
/// ``HistoryRepository``, ``SettingsRepository``, ``TTSService`` and
/// ``PhraseRepository`` protocols; no concrete persistence or speech type is
/// visible here. The shell owns the navigation stack and the
/// `screen-history` identifier, so this view sets only the navigation title
/// and creates no stack of its own. Until the composition root wires this
/// screen in place of ``HistoryPlaceholderView``, callers build it with
/// repositories, optionally with speech and phrase services:
///
///     HistoryView(historyRepository: history, settingsRepository: settings)
///     HistoryView(
///       historyRepository: history, settingsRepository: settings,
///       ttsService: tts, phraseRepository: phrases)
///
/// While history is off, the screen explains that nothing new is stored and
/// still shows entries recorded earlier so they can be read, spoken, saved
/// and deleted, as the contract requires. Every action is at least 44 pt
/// (primary actions 56 pt), text follows Dynamic Type through the design
/// tokens, and every control carries a stable identifier from
/// ``HistoryAccessibilityID`` for E2E-02b and E2E-03b.
public struct HistoryView: View {
  @State private var viewModel: HistoryViewModel

  private let strings: HistoryStrings
  private let screenIdentifier: String?

  /// Creates the screen around `viewModel`.
  ///
  /// - Parameters:
  ///   - viewModel: Screen state over a ``HistoryRepository`` and a
  ///     ``SettingsRepository``.
  ///   - strings: String source. Defaults to the system language.
  ///   - screenIdentifier: Identifier for the whole screen, or `nil` when
  ///     the host already sets `screen-history`.
  public init(
    viewModel: HistoryViewModel,
    strings: HistoryStrings = HistoryStrings(),
    screenIdentifier: String? = nil
  ) {
    _viewModel = State(initialValue: viewModel)
    self.strings = strings
    self.screenIdentifier = screenIdentifier
  }

  /// Creates the screen with a view model over `historyRepository` and
  /// `settingsRepository`.
  ///
  /// - Parameters:
  ///   - historyRepository: History storage.
  ///   - settingsRepository: Store of the history switch.
  ///   - ttsService: Speech service for the speak-again action, or `nil` to
  ///     hide it.
  ///   - phraseRepository: Phrase bank for save-as-phrase, or `nil` to hide
  ///     it.
  ///   - strings: String source. Defaults to the system language.
  ///   - screenIdentifier: Identifier for the whole screen, or `nil` when the
  ///     host already sets `screen-history`.
  public init(
    historyRepository: any HistoryRepository,
    settingsRepository: any SettingsRepository,
    ttsService: (any TTSService)? = nil,
    phraseRepository: (any PhraseRepository)? = nil,
    strings: HistoryStrings = HistoryStrings(),
    screenIdentifier: String? = nil
  ) {
    self.init(
      viewModel: HistoryViewModel(
        historyRepository: historyRepository,
        settingsRepository: settingsRepository,
        ttsService: ttsService,
        phraseRepository: phraseRepository
      ),
      strings: strings,
      screenIdentifier: screenIdentifier
    )
  }

  public var body: some View {
    VStack(spacing: 0) {
      searchField
      Group {
        if viewModel.isLoading && !viewModel.hasLoaded {
          loadingState
        } else if viewModel.showsDisabledState {
          ScrollView { disabledState }
        } else if viewModel.showsEmptyState {
          ScrollView { emptyState }
        } else if viewModel.showsNoResultsState {
          ScrollView { noResultsState }
        } else {
          historyList
        }
      }
    }
    .vocalisBackground(.background)
    .navigationTitle(Text(verbatim: strings.screenTitle))
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button {
          viewModel.requestClearAll()
        } label: {
          Label {
            Text(verbatim: strings.clearAction)
          } icon: {
            Image(systemName: "trash")
              .accessibilityHidden(true)
          }
          .vocalisTouchTarget(primary: true)
        }
        .accessibilityLabel(Text(verbatim: strings.clearAction))
        .accessibilityHint(Text(verbatim: strings.clearHint))
        .accessibilityIdentifier(HistoryAccessibilityID.clearAction)
      }
    }
    .safeAreaInset(edge: .bottom) {
      VStack(spacing: 0) {
        if viewModel.speakingEntryID != nil {
          stopBar
        }
        if viewModel.savedPhrase != nil {
          savedFeedback
        }
        if viewModel.ttsError != nil {
          speakErrorBanner
        }
        if let error = viewModel.error {
          errorBanner(error)
        }
      }
    }
    .confirmationDialog(
      strings.deleteConfirmTitle,
      isPresented: deleteConfirmationBinding,
      titleVisibility: .visible
    ) {
      Button(strings.deleteConfirmAction, role: .destructive) {
        // Capture before the Task runs: dismissing the dialog clears the
        // pending entry through the isPresented binding, and the task would
        // otherwise find nothing to delete.
        let entry = viewModel.entryPendingDeletion
        Task {
          guard let entry else { return }
          _ = await viewModel.deleteEntry(id: entry.id)
        }
      }
      .accessibilityIdentifier(HistoryAccessibilityID.deleteConfirm)
      Button(strings.cancelAction, role: .cancel) {
        viewModel.cancelDelete()
      }
    } message: {
      Text(verbatim: strings.deleteConfirmBody)
    }
    .confirmationDialog(
      strings.clearConfirmTitle,
      isPresented: clearConfirmationBinding,
      titleVisibility: .visible
    ) {
      Button(strings.clearConfirmAction, role: .destructive) {
        Task { _ = await viewModel.clearAll() }
      }
      .accessibilityIdentifier(HistoryAccessibilityID.clearConfirm)
      Button(strings.cancelAction, role: .cancel) {
        viewModel.cancelClearAll()
      }
    } message: {
      Text(verbatim: strings.clearConfirmBody)
    }
    .modifier(HistoryScreenIdentifier(identifier: screenIdentifier))
    // One structured load path: a search change cancels the previous task
    // and starts the next one, and the view model drops any older result
    // that still finishes late.
    .task(id: viewModel.searchText) {
      await viewModel.load()
    }
    .onChange(of: viewModel.savedPhrase?.id) { _, savedID in
      guard savedID != nil else { return }
      AccessibilityNotification.Announcement(strings.savedFeedback).post()
    }
    .onChange(of: viewModel.ttsError) { _, failure in
      guard failure != nil else { return }
      AccessibilityNotification.Announcement(strings.speakErrorText).post()
    }
    // Leaving the screen stops inline speech, so audio never continues
    // without visible controls.
    .onDisappear {
      Task { await viewModel.stopSpeaking() }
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
            Image(systemName: "xmark.circle.fill")
              .accessibilityHidden(true)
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
    .accessibilityIdentifier(HistoryAccessibilityID.loadingState)
  }

  private var disabledState: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      Image(systemName: "clock.badge.xmark")
        .vocalisFont(.largeTitle)
        .vocalisForeground(.textSecondary)
        .accessibilityHidden(true)
      Text(verbatim: strings.disabledTitle)
        .vocalisFont(.title)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
      Text(verbatim: strings.disabledBody)
        .vocalisFont(.body)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.l)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(HistoryAccessibilityID.disabledState)
  }

  private var emptyState: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      Image(systemName: "clock.arrow.circlepath")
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
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.l)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(HistoryAccessibilityID.emptyState)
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
    .accessibilityIdentifier(HistoryAccessibilityID.noResultsState)
  }

  // MARK: List

  private var historyList: some View {
    VStack(spacing: 0) {
      if viewModel.showsDisabledBanner {
        disabledBanner
      }
      List {
        ForEach(viewModel.entries) { entry in
          HistoryRowView(
            entry: entry,
            strings: strings,
            isSpeaking: viewModel.isSpeaking(entry),
            onSpeak: viewModel.canSpeak
              ? {
                Task<Void, Never> { _ = await viewModel.speak(entry) }
              }
              : nil,
            onSavePhrase: viewModel.canSavePhrase
              ? {
                Task<Void, Never> { _ = await viewModel.saveAsPhrase(entry) }
              }
              : nil,
            onDelete: { viewModel.requestDelete(entry) }
          )
          .listRowBackground(VocalisColor.surface.color)
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityLabel(Text(verbatim: strings.listLabel))
      .accessibilityIdentifier(HistoryAccessibilityID.list)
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

  // MARK: Stop

  /// Stop for speak-again, fixed below the list so it never scrolls away.
  private var stopBar: some View {
    let output = OutputCardStrings()
    return Button {
      Task { await viewModel.stopSpeaking() }
    } label: {
      Label {
        Text(verbatim: output.stopAction)
      } icon: {
        Image(systemName: "stop.fill")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .frame(maxWidth: .infinity)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.borderedProminent)
    .accessibilityHint(Text(verbatim: output.stopHint))
    .accessibilityIdentifier("history-stop")
    .vocalisPadding(VocalisSpacing.m)
    .vocalisBackground(.surface)
  }

  // MARK: Feedback and errors

  /// Confirms a save-as-phrase with visible text and a dismiss action.
  private var savedFeedback: some View {
    HStack(spacing: VocalisSpacing.m) {
      Label {
        Text(verbatim: strings.savedFeedback)
          .vocalisFont(.callout)
          .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(systemName: "checkmark.circle.fill")
          .accessibilityHidden(true)
      }
      .vocalisForeground(.textPrimary)
      Spacer(minLength: VocalisSpacing.s)
      Button {
        viewModel.dismissSavedFeedback()
      } label: {
        Text(verbatim: strings.dismissAction)
          .vocalisFont(.bodyEmphasized)
          .vocalisTouchTarget()
      }
      .accessibilityHint(Text(verbatim: strings.dismissAction))
      .accessibilityIdentifier(HistoryAccessibilityID.dismissFeedback)
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisBackground(.surface)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(HistoryAccessibilityID.savedFeedback)
  }

  /// Content-free speech failure with a dismiss action; the entry text stays
  /// in the list (NFR-023, NFR-034).
  private var speakErrorBanner: some View {
    HStack(spacing: VocalisSpacing.m) {
      Label {
        Text(verbatim: strings.speakErrorText)
          .vocalisFont(.callout)
          .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(systemName: "speaker.slash.fill")
          .accessibilityHidden(true)
      }
      .vocalisForeground(.statusError)
      Spacer(minLength: VocalisSpacing.s)
      Button {
        viewModel.clearTTSError()
      } label: {
        Text(verbatim: strings.dismissAction)
          .vocalisFont(.bodyEmphasized)
          .vocalisTouchTarget()
      }
      .accessibilityHint(Text(verbatim: strings.dismissAction))
      .accessibilityIdentifier(HistoryAccessibilityID.dismissSpeakError)
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisBackground(.surface)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(HistoryAccessibilityID.speakErrorState)
  }

  private func errorBanner(_ error: RepositoryError) -> some View {
    Label(strings.errorText(for: error), systemImage: "exclamationmark.triangle")
      .vocalisFont(.callout)
      .vocalisForeground(.statusError)
      .vocalisPadding(VocalisSpacing.m)
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      .accessibilityLabel(Text(verbatim: strings.errorText(for: error)))
      .accessibilityIdentifier(HistoryAccessibilityID.errorState)
  }

  // MARK: Helpers

  private var deleteConfirmationBinding: Binding<Bool> {
    Binding(
      get: { viewModel.entryPendingDeletion != nil },
      set: { isPresented in
        if !isPresented {
          viewModel.cancelDelete()
        }
      }
    )
  }

  private var clearConfirmationBinding: Binding<Bool> {
    Binding(
      get: { viewModel.isConfirmingClearAll },
      set: { isPresented in
        if !isPresented {
          viewModel.cancelClearAll()
        }
      }
    )
  }
}

/// Adds a container identifier only when one is given.
private struct HistoryScreenIdentifier: ViewModifier {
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
