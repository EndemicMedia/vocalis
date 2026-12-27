import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Speech section of the settings screen: voice picker grouped by language,
/// rate and pitch sliders, the pt-BR availability notice and an optional
/// preview (V3-T06, FR-057, FR-091, FR-092).
///
/// Depends only on ``TTSSettingsViewModel``, which is built over the frozen
/// ``TTSVoiceCatalog``, ``TTSService`` and ``SettingsRepository`` protocols
/// (NFR-043, NFR-044). Every control has a visible text label, a VoiceOver
/// label/value/hint and a stable identifier; status is always icon plus text,
/// never color alone (FR-096, NFR-036). Type uses the Dynamic Type tokens and
/// text wraps instead of truncating (NFR-030).
///
/// Hosts embed the section in their settings screen:
///
///     TTSSettingsSection(
///       voiceCatalog: catalog, ttsService: tts,
///       settingsRepository: settings, preferencesStore: store)
public struct TTSSettingsSection: View {
  @State private var viewModel: TTSSettingsViewModel

  private let strings: TTSSettingsStrings

  /// Creates the section around `viewModel`.
  ///
  /// - Parameters:
  ///   - viewModel: Section state over the voice catalog, the speech service,
  ///     the settings repository and the preference store.
  ///   - strings: String source. Defaults to the system language.
  public init(
    viewModel: TTSSettingsViewModel,
    strings: TTSSettingsStrings = TTSSettingsStrings()
  ) {
    _viewModel = State(initialValue: viewModel)
    self.strings = strings
  }

  /// Creates the section with a view model over the injected services.
  ///
  /// - Parameters:
  ///   - voiceCatalog: Installed offline voices.
  ///   - ttsService: Speech service for the preview, or `nil` to hide it.
  ///   - settingsRepository: Stored settings, read for the primary language.
  ///   - preferencesStore: Voice/rate/pitch storage. Defaults to the
  ///     `UserDefaults` adapter.
  ///   - strings: String source. Defaults to the system language.
  public init(
    voiceCatalog: any TTSVoiceCatalog,
    ttsService: (any TTSService)? = nil,
    settingsRepository: any SettingsRepository,
    preferencesStore: any TTSVoicePreferencesStore = UserDefaultsTTSVoicePreferencesStore(),
    strings: TTSSettingsStrings = TTSSettingsStrings()
  ) {
    self.init(
      viewModel: TTSSettingsViewModel(
        voiceCatalog: voiceCatalog,
        ttsService: ttsService,
        settingsRepository: settingsRepository,
        preferencesStore: preferencesStore
      ),
      strings: strings
    )
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      Text(verbatim: strings.sectionTitle)
        .vocalisFont(.headline)
        .vocalisForeground(.textPrimary)

      if viewModel.hasLoaded {
        voiceControls
        rateControl
        pitchControl
        if let notice = portugueseNoticeText {
          noticeBanner(
            notice, symbol: "speaker.slash.fill",
            identifier: TTSSettingsAccessibilityID.portugueseNotice)
        }
        if !viewModel.hasAnyVoice {
          noticeBanner(
            strings.noVoicesExplanation, symbol: "speaker.slash.fill",
            identifier: TTSSettingsAccessibilityID.noVoiceNotice)
        }
        previewControls
        if let error = viewModel.previewError {
          errorBanner(
            strings.errorText(for: error),
            identifier: TTSSettingsAccessibilityID.previewError)
        }
        if viewModel.settingsError != nil {
          errorBanner(
            strings.settingsErrorText,
            identifier: TTSSettingsAccessibilityID.settingsError)
        }
      } else {
        loadingState
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.m)
    .vocalisBackground(.surface)
    .vocalisCornerRadius()
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(TTSSettingsAccessibilityID.section)
    .task {
      await viewModel.load()
    }
  }

  // MARK: Voice picker

  @ViewBuilder private var voiceControls: some View {
    if viewModel.hasAnyVoice {
      Picker(selection: voiceSelection) {
        Text(verbatim: strings.automaticVoiceOption)
          .tag(String?.none)
        ForEach(viewModel.voiceGroups) { group in
          Section {
            ForEach(group.voices) { voice in
              Text(verbatim: strings.voiceDisplayName(voice))
                .tag(String?.some(voice.identifier))
            }
          } header: {
            Text(verbatim: strings.languageName(for: group.language))
          }
        }
      } label: {
        Text(verbatim: strings.voiceLabel)
          .vocalisFont(.body)
          .vocalisForeground(.textPrimary)
      }
      .pickerStyle(.menu)
      .accessibilityLabel(Text(verbatim: strings.voiceLabel))
      .accessibilityValue(Text(verbatim: selectedVoiceAccessibilityValue))
      .accessibilityHint(Text(verbatim: strings.voiceHint))
      .accessibilityIdentifier(TTSSettingsAccessibilityID.voicePicker)
      .disabled(!viewModel.hasLoaded)
      .frame(minHeight: VocalisTouchTarget.minimum)
    }
  }

  private var selectedVoiceAccessibilityValue: String {
    guard let voice = viewModel.selectedVoice else {
      return strings.automaticVoiceOption
    }
    return strings.voiceDisplayName(voice)
  }

  private var voiceSelection: Binding<String?> {
    Binding(
      get: { viewModel.selectedVoiceIdentifier },
      set: { identifier in
        Task { await viewModel.selectVoice(identifier) }
      }
    )
  }

  // MARK: Rate and pitch

  private var rateControl: some View {
    sliderControl(
      label: strings.rateLabel,
      value: rateBinding,
      range: TTSUtterance.minimumRate...TTSUtterance.maximumRate,
      valueText: strings.rateValue(viewModel.rate),
      hint: strings.rateHint,
      identifier: TTSSettingsAccessibilityID.rateSlider
    )
  }

  private var pitchControl: some View {
    sliderControl(
      label: strings.pitchLabel,
      value: pitchBinding,
      range: TTSUtterance.minimumPitch...TTSUtterance.maximumPitch,
      valueText: strings.pitchValue(viewModel.pitch),
      hint: strings.pitchHint,
      identifier: TTSSettingsAccessibilityID.pitchSlider
    )
  }

  private var rateBinding: Binding<Double> {
    Binding(
      get: { viewModel.rate },
      set: { viewModel.updateRate($0) }
    )
  }

  private var pitchBinding: Binding<Double> {
    Binding(
      get: { viewModel.pitch },
      set: { viewModel.updatePitch($0) }
    )
  }

  /// One labeled slider. The visible title-and-value line is one wrapping
  /// text; VoiceOver reads the same value from the slider itself, so the line
  /// is hidden from accessibility to avoid a duplicate announcement.
  private func sliderControl(
    label: String,
    value: Binding<Double>,
    range: ClosedRange<Double>,
    valueText: String,
    hint: String,
    identifier: String
  ) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: "\(label): \(valueText)")
        .vocalisFont(.body)
        .vocalisForeground(.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityHidden(true)
      Slider(
        value: value,
        in: range,
        step: 0.05,
        onEditingChanged: { isEditing in
          if !isEditing {
            Task { await viewModel.commitPreferences() }
          }
        }
      )
      .accessibilityLabel(Text(verbatim: label))
      .accessibilityValue(Text(verbatim: valueText))
      .accessibilityHint(Text(verbatim: hint))
      .accessibilityIdentifier(identifier)
      .frame(minHeight: VocalisTouchTarget.minimum)
    }
  }

  // MARK: Notices

  /// Text of the pt-BR notice, or `nil` when the language is available.
  private var portugueseNoticeText: String? {
    guard viewModel.showsPortugueseUnavailableNotice else {
      return nil
    }
    guard let fallbackName = viewModel.brazilianPortugueseFallbackVoiceName else {
      return strings.portugueseNoVoiceText
    }
    return strings.portugueseUnavailableText(fallbackVoiceName: fallbackName)
  }

  private func noticeBanner(
    _ text: String,
    symbol: String,
    identifier: String
  ) -> some View {
    Label {
      Text(verbatim: text)
        .fixedSize(horizontal: false, vertical: true)
    } icon: {
      Image(systemName: symbol)
        .accessibilityHidden(true)
    }
    .vocalisFont(.callout)
    .vocalisForeground(.textSecondary)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: text))
    .accessibilityIdentifier(identifier)
  }

  private func errorBanner(_ text: String, identifier: String) -> some View {
    Label {
      Text(verbatim: text)
        .fixedSize(horizontal: false, vertical: true)
    } icon: {
      Image(systemName: "exclamationmark.triangle.fill")
        .accessibilityHidden(true)
    }
    .vocalisFont(.callout)
    .vocalisForeground(.statusError)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: text))
    .accessibilityIdentifier(identifier)
  }

  // MARK: Loading and preview

  private var loadingState: some View {
    HStack(spacing: VocalisSpacing.s) {
      ProgressView()
        .accessibilityHidden(true)
      Text(verbatim: strings.loadingLabel)
        .vocalisFont(.callout)
        .vocalisForeground(.textSecondary)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: strings.loadingLabel))
    .accessibilityIdentifier(TTSSettingsAccessibilityID.loadingState)
  }

  @ViewBuilder private var previewControls: some View {
    if viewModel.canPreview {
      if viewModel.isPreviewing {
        Button {
          Task { await viewModel.stopPreview() }
        } label: {
          Label(strings.stopPreviewAction, systemImage: "stop.fill")
            .vocalisFont(.bodyEmphasized)
            .vocalisTouchTarget(primary: true)
        }
        .buttonStyle(.bordered)
        .accessibilityHint(Text(verbatim: strings.stopPreviewHint))
        .accessibilityIdentifier(TTSSettingsAccessibilityID.stopPreviewAction)
      } else {
        Button {
          Task {
            await viewModel.preview(
              text: strings.previewSampleText(for: viewModel.previewLanguage))
          }
        } label: {
          Label(strings.previewAction, systemImage: "speaker.wave.2")
            .vocalisFont(.bodyEmphasized)
            .vocalisForeground(.onPrimary)
            .vocalisTouchTarget(primary: true)
        }
        .buttonStyle(.borderedProminent)
        // The asset accent fails 4.5:1 under a white label; the audited `primary` pair passes (NFR-036).
        .tint(VocalisColor.primary.color)
        .accessibilityHint(Text(verbatim: strings.previewHint))
        .accessibilityIdentifier(TTSSettingsAccessibilityID.previewAction)
      }
    }
  }
}
