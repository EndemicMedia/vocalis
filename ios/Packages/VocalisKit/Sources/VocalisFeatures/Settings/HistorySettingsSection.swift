import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// History section of the settings screen: the history-storage toggle with a
/// plain-language explanation, and an explicit action to delete stored
/// entries (V2-T09, FR-066).
///
/// The toggle writes through ``SettingsRepository`` only; no concrete
/// persistence type is visible here. It is a standard switch with a visible
/// text label, at least 44 pt, and a stable identifier. Hosts embed this
/// section in their settings screen:
///
///     HistorySettingsSection(
///       settingsRepository: settings, historyRepository: history)
public struct HistorySettingsSection: View {
  @State private var viewModel: HistorySettingsViewModel

  private let strings: HistoryStrings

  /// Creates the section around `viewModel`.
  ///
  /// - Parameters:
  ///   - viewModel: Section state over a ``SettingsRepository`` and a
  ///     ``HistoryRepository``.
  ///   - strings: String source. Defaults to the system language.
  public init(
    viewModel: HistorySettingsViewModel,
    strings: HistoryStrings = HistoryStrings()
  ) {
    _viewModel = State(initialValue: viewModel)
    self.strings = strings
  }

  /// Creates the section with a view model over the two repositories.
  public init(
    settingsRepository: any SettingsRepository,
    historyRepository: any HistoryRepository,
    strings: HistoryStrings = HistoryStrings()
  ) {
    self.init(
      viewModel: HistorySettingsViewModel(
        settingsRepository: settingsRepository,
        historyRepository: historyRepository
      ),
      strings: strings
    )
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      Text(verbatim: strings.settingsSectionTitle)
        .vocalisFont(.headline)
        .vocalisForeground(.textPrimary)

      Toggle(isOn: historyBinding) {
        Text(verbatim: strings.settingsToggleLabel)
          .vocalisFont(.body)
          .vocalisForeground(.textPrimary)
          .vocalisTouchTarget()
      }
      .accessibilityHint(Text(verbatim: strings.settingsToggleHint))
      .accessibilityIdentifier(HistoryAccessibilityID.settingsToggle)
      .disabled(!viewModel.hasLoaded || viewModel.isSaving)

      Text(
        verbatim: viewModel.isHistoryEnabled
          ? strings.settingsExplanation : strings.settingsDisabledExplanation
      )
      .vocalisFont(.callout)
      .vocalisForeground(.textSecondary)
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityIdentifier(HistoryAccessibilityID.settingsExplanation)

      if viewModel.offersDeleteStoredHistory {
        Button(role: .destructive) {
          viewModel.requestDeleteExisting()
        } label: {
          Text(verbatim: strings.settingsDeleteExistingAction)
            .vocalisFont(.bodyEmphasized)
            .vocalisTouchTarget(primary: true)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(Text(verbatim: strings.settingsDeleteExistingAction))
        .accessibilityHint(Text(verbatim: strings.settingsDeleteExistingHint))
        .accessibilityIdentifier(HistoryAccessibilityID.settingsDeleteExisting)
      }

      if let error = viewModel.error {
        Label(strings.errorText(for: error), systemImage: "exclamationmark.triangle")
          .vocalisFont(.callout)
          .vocalisForeground(.statusError)
          .accessibilityElement(children: .combine)
          .accessibilityLabel(Text(verbatim: strings.errorText(for: error)))
          .accessibilityIdentifier(HistoryAccessibilityID.errorState)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.m)
    .vocalisBackground(.surface)
    .vocalisCornerRadius()
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(HistoryAccessibilityID.settingsSection)
    .task {
      await viewModel.load()
    }
    .confirmationDialog(
      strings.settingsDeleteExistingConfirmTitle,
      isPresented: deleteExistingConfirmationBinding,
      titleVisibility: .visible
    ) {
      Button(strings.settingsDeleteExistingConfirmAction, role: .destructive) {
        Task { _ = await viewModel.deleteExistingHistory() }
      }
      .accessibilityIdentifier(HistoryAccessibilityID.settingsDeleteExistingConfirm)
      Button(strings.cancelAction, role: .cancel) {
        viewModel.cancelDeleteExisting()
      }
    } message: {
      Text(verbatim: strings.settingsDeleteExistingConfirmBody)
    }
  }

  private var historyBinding: Binding<Bool> {
    Binding(
      get: { viewModel.isHistoryEnabled },
      set: { isEnabled in
        Task { await viewModel.setHistoryEnabled(isEnabled) }
      }
    )
  }

  private var deleteExistingConfirmationBinding: Binding<Bool> {
    Binding(
      get: { viewModel.isConfirmingDeleteExisting },
      set: { isPresented in
        if !isPresented {
          viewModel.cancelDeleteExisting()
        }
      }
    )
  }
}
