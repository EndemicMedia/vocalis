import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// History screen: searchable list of recent utterances, single-entry delete
/// with confirmation, clear all, empty state, and the history-off state
/// (V2-T09).
///
/// Holds a ``HistoryViewModel`` that depends only on the frozen
/// ``HistoryRepository`` and ``SettingsRepository`` protocols; no concrete
/// persistence type is visible here. The shell owns the navigation stack and
/// the `screen-history` identifier, so this view sets only the navigation
/// title and creates no stack of its own. Until the composition root wires
/// this screen in place of ``HistoryPlaceholderView``, callers build it with
/// repositories:
///
///     HistoryView(historyRepository: history, settingsRepository: settings)
///
/// While history is off, the screen explains that nothing new is stored and
/// still shows entries recorded earlier so they can be deleted, as the
/// contract requires. Every action is at least 44 pt (primary actions
/// 56 pt), text follows Dynamic Type through the design tokens, and every
/// control carries a stable identifier from ``HistoryAccessibilityID`` for
/// E2E-02b.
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
  public init(
    historyRepository: any HistoryRepository,
    settingsRepository: any SettingsRepository,
    strings: HistoryStrings = HistoryStrings(),
    screenIdentifier: String? = nil
  ) {
    self.init(
      viewModel: HistoryViewModel(
        historyRepository: historyRepository,
        settingsRepository: settingsRepository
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
          HistoryRowView(entry: entry, strings: strings) {
            viewModel.requestDelete(entry)
          }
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

  // MARK: Errors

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
