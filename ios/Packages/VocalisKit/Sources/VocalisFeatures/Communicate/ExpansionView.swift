import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Communicate expansion screen: fragment input, original fragment, candidate
/// cards with select/edit/speak/save, retry/cancel and every state (V4-T08).
///
/// Holds an ``ExpansionViewModel`` that depends only on the frozen
/// ``ExpansionService``, ``CandidateSaving`` and ``TTSService`` protocols; no
/// MLX, Core ML, SwiftData, AVFoundation or concrete adapter type is visible
/// here (NFR-043, NFR-044). Callers build it with services or a view model:
///
///     ExpansionView(
///       expansionService: expansion, candidateSaving: saving, ttsService: tts)
///
/// The submitted fragment stays visible above the candidates (FR-032), the
/// input is never rewritten (FR-099), and every state has visible text:
/// loading, empty prompt, empty result, partial-malformed notice, error with
/// retry, and the manual phrase-bank fallback when the LLM is unavailable
/// (FR-045, FR-097, NFR-012). All text follows Dynamic Type through the design
/// tokens, primary controls are at least 56 pt, and every element carries a
/// stable identifier from ``ExpansionAccessibilityID`` for E2E-04, E2E-04b,
/// E2E-04c and E2E-04d.
public struct ExpansionView: View {
  @State private var viewModel: ExpansionViewModel
  @FocusState private var isInputFocused: Bool
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  private let strings: ExpansionStrings
  private let screenIdentifier: String?

  /// Creates the screen around `viewModel`.
  ///
  /// - Parameters:
  ///   - viewModel: Screen state over the three service protocols.
  ///   - strings: String source. Defaults to the system language.
  ///   - screenIdentifier: Identifier for the whole screen, or `nil` to use
  ///     ``ExpansionAccessibilityID/screen``.
  public init(
    viewModel: ExpansionViewModel,
    strings: ExpansionStrings = ExpansionStrings(),
    screenIdentifier: String? = nil
  ) {
    _viewModel = State(initialValue: viewModel)
    self.strings = strings
    self.screenIdentifier = screenIdentifier
  }

  /// Creates the screen with a view model over the injected services.
  public init(
    expansionService: any ExpansionService,
    candidateSaving: any CandidateSaving,
    ttsService: any TTSService,
    language: LanguageTag = .english,
    style: ExpansionStyle? = nil,
    strings: ExpansionStrings = ExpansionStrings(),
    screenIdentifier: String? = nil
  ) {
    self.init(
      viewModel: ExpansionViewModel(
        expansionService: expansionService,
        candidateSaving: candidateSaving,
        ttsService: ttsService,
        language: language,
        style: style
      ),
      strings: strings,
      screenIdentifier: screenIdentifier
    )
  }

  public var body: some View {
    scrollingContent
      // Outside the scrolling content, so Stop is always reachable while
      // something is spoken.
      .safeAreaInset(edge: .bottom, spacing: 0) { speechBar }
      .vocalisBackground(.background)
      .navigationTitle(Text(verbatim: strings.title))
      // Leaving the screen stops speech, so audio never continues without
      // visible controls.
      .onDisappear {
        Task { await viewModel.leaveScreen() }
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(screenIdentifier ?? ExpansionAccessibilityID.screen)
      .sheet(isPresented: isEditorPresented) {
        CandidateEditorSheet(
          text: editorText,
          errorText: viewModel.editError.map { strings.repositoryErrorText(for: $0) },
          strings: strings,
          onSave: { viewModel.commitEdit() },
          onCancel: { viewModel.cancelEditing() }
        )
      }
      .toolbar {
        #if os(iOS)
          ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button(strings.submitAction) {
              Task { await submit() }
            }
            .disabled(!viewModel.canSubmit)
          }
        #endif
      }
      .onChange(of: viewModel.stateChangeCount) { _, _ in
        if let announcement = stateAnnouncement {
          AccessibilityNotification.Announcement(announcement).post()
        }
      }
      .onChange(of: viewModel.isShowingSaveFeedback) { _, isShowing in
        if isShowing {
          AccessibilityNotification.Announcement(strings.saveSavedText).post()
        }
      }
      .onChange(of: viewModel.historyError) { _, error in
        if error != nil {
          AccessibilityNotification.Announcement(strings.historyErrorText).post()
        }
      }
  }

  // MARK: Content and input

  /// The screen in a container whose identity never changes with text size.
  /// `ViewThatFits` swaps its whole subtree when text grows, and the
  /// accessibility audit then reports the replaced elements as not fully
  /// supporting Dynamic Type.
  @ViewBuilder private var scrollingContent: some View {
    #if os(macOS)
      // Only the package rendering tests run here, and `ImageRenderer` cannot
      // draw the contents of a `ScrollView`.
      ViewThatFits(in: .vertical) {
        content
        ScrollView {
          content
        }
      }
    #else
      ScrollView {
        content
      }
      .scrollBounceBehavior(.basedOnSize)
    #endif
  }

  /// Everything on the screen; it scrolls only when it does not fit.
  private var content: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.l) {
      inputSection
      fragmentSection
      requestStateSection
      candidatesSection
      feedbackSection
      fallbackSection
    }
    .vocalisPadding(VocalisSpacing.l)
    .frame(maxWidth: VocalisContentWidth.readable, alignment: .leading)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var inputSection: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      Text(verbatim: strings.inputLabel)
        .vocalisFont(.headline)
        .vocalisForeground(.textPrimary)

      TextField(strings.inputLabel, text: $viewModel.inputText, axis: .vertical)
        .lineLimit(3...8)
        .vocalisFont(.communication)
        .textFieldStyle(.roundedBorder)
        .focused($isInputFocused)
        .submitLabel(.done)
        .onSubmit { Task { await submit() } }
        .accessibilityLabel(Text(verbatim: strings.inputLabel))
        .accessibilityHint(Text(verbatim: strings.inputHint))
        .accessibilityIdentifier(ExpansionAccessibilityID.input)

      actionRow
    }
  }

  /// Side by side, or stacked in a narrow window or at accessibility text
  /// sizes: up to three buttons share this row. `AnyLayout` keeps each
  /// button's identity across the change (see ``scrollingContent``).
  private var actionRow: some View {
    let layout =
      dynamicTypeSize.isAccessibilitySize || horizontalSizeClass == .compact
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: VocalisSpacing.s))
      : AnyLayout(HStackLayout(spacing: VocalisSpacing.s))
    return layout {
      primaryActions
    }
  }

  @ViewBuilder private var primaryActions: some View {
    submitButton
    if viewModel.canSpeakTypedText {
      speakTypedButton
    }
    if viewModel.canCancel {
      cancelButton
    } else if viewModel.showsRetryAction {
      retryButton
    } else if viewModel.canRegenerate {
      regenerateButton
    }
  }

  private var submitButton: some View {
    Button {
      Task { await submit() }
    } label: {
      HStack(spacing: VocalisSpacing.xs) {
        Text(verbatim: strings.submitAction)
        Image(systemName: "sparkles")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .vocalisForeground(viewModel.canSubmit ? .onPrimary : .onSecondary)
      .frame(maxWidth: .infinity)
      .vocalisTouchTarget(primary: true)
      .vocalisPadding(VocalisSpacing.s)
      .background((viewModel.canSubmit ? VocalisColor.primary : .secondary).color)
      .vocalisCornerRadius(VocalisRadius.medium)
    }
    .buttonStyle(UndimmedButtonStyle())
    .disabled(!viewModel.canSubmit)
    .accessibilityLabel(Text(verbatim: strings.submitAction))
    .accessibilityHint(Text(verbatim: strings.submitHint))
    .accessibilityIdentifier(ExpansionAccessibilityID.submit)
  }

  /// Speaks the typed words as they are, without any model and without a
  /// failed request first.
  private var speakTypedButton: some View {
    Button {
      isInputFocused = false
      Task { await viewModel.speakTypedText() }
    } label: {
      Label {
        Text(verbatim: strings.fallbackSpeakAction)
      } icon: {
        Image(systemName: "speaker.wave.2")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .frame(maxWidth: .infinity)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.bordered)
    .accessibilityLabel(Text(verbatim: strings.fallbackSpeakAction))
    .accessibilityHint(Text(verbatim: strings.fallbackSpeakHint))
    .accessibilityIdentifier(ExpansionAccessibilityID.fallbackSpeak)
  }

  private var cancelButton: some View {
    Button {
      Task { await viewModel.cancel() }
    } label: {
      Label {
        Text(verbatim: strings.cancelAction)
      } icon: {
        Image(systemName: "xmark.circle")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .frame(maxWidth: .infinity)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.bordered)
    .accessibilityLabel(Text(verbatim: strings.cancelAction))
    .accessibilityHint(Text(verbatim: strings.cancelHint))
    .accessibilityIdentifier(ExpansionAccessibilityID.cancel)
  }

  private var retryButton: some View {
    Button {
      Task { await viewModel.retry() }
    } label: {
      Label {
        Text(verbatim: strings.retryAction)
      } icon: {
        Image(systemName: "arrow.clockwise")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .frame(maxWidth: .infinity)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.bordered)
    .accessibilityLabel(Text(verbatim: strings.retryAction))
    .accessibilityHint(Text(verbatim: strings.retryHint))
    .accessibilityIdentifier(ExpansionAccessibilityID.retry)
  }

  private var regenerateButton: some View {
    Button {
      Task { await viewModel.regenerate() }
    } label: {
      Label {
        Text(verbatim: strings.regenerateAction)
      } icon: {
        Image(systemName: "arrow.triangle.2.circlepath")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .frame(maxWidth: .infinity)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.bordered)
    .accessibilityLabel(Text(verbatim: strings.regenerateAction))
    .accessibilityHint(Text(verbatim: strings.regenerateHint))
    .accessibilityIdentifier(ExpansionAccessibilityID.regenerate)
  }

  private func submit() async {
    isInputFocused = false
    await viewModel.submit()
  }

  // MARK: Fragment and request state

  @ViewBuilder private var fragmentSection: some View {
    if let fragment = viewModel.submittedFragment {
      VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
        Text(verbatim: strings.fragmentLabel)
          .vocalisFont(.headline)
          .vocalisForeground(.textSecondary)
        Text(verbatim: fragment)
          .vocalisFont(.body)
          .vocalisForeground(.textPrimary)
          .fixedSize(horizontal: false, vertical: true)
          .textSelection(.enabled)
          .accessibilityIdentifier(ExpansionAccessibilityID.fragment)
      }
    }
  }

  @ViewBuilder private var requestStateSection: some View {
    switch viewModel.state {
    case .expanding:
      loadingState
    case .empty:
      emptyResultState
    case .failed(let error):
      errorState(error)
    case .idle, .ready:
      if viewModel.candidates.isEmpty && viewModel.submittedFragment == nil {
        emptyPromptState
      }
    }
    if viewModel.isPartial {
      partialNotice
    }
  }

  private var emptyPromptState: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: strings.emptyPromptTitle)
        .vocalisFont(.headline)
        .vocalisForeground(.textPrimary)
      Text(verbatim: strings.emptyPromptBody)
        .vocalisFont(.body)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.m)
    .vocalisBackground(.surface)
    .vocalisCornerRadius()
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier(ExpansionAccessibilityID.emptyPrompt)
  }

  private var emptyResultState: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Text(verbatim: strings.emptyResultTitle)
        .vocalisFont(.headline)
        .vocalisForeground(.textPrimary)
      Text(verbatim: strings.emptyResultBody)
        .vocalisFont(.body)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.m)
    .vocalisBackground(.surface)
    .vocalisCornerRadius()
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier(ExpansionAccessibilityID.emptyResult)
  }

  private var loadingState: some View {
    HStack(spacing: VocalisSpacing.s) {
      ProgressView()
        .accessibilityHidden(true)
      Text(verbatim: strings.loadingText)
        .vocalisFont(.body)
        .vocalisForeground(.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(Text(verbatim: strings.loadingText))
    .accessibilityIdentifier(ExpansionAccessibilityID.loading)
  }

  private func errorState(_ error: ExpansionError) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      Label {
        Text(verbatim: strings.errorLabel)
          .vocalisFont(.headline)
      } icon: {
        Image(systemName: "exclamationmark.triangle.fill")
          .accessibilityHidden(true)
      }
      Text(verbatim: strings.errorText(for: error))
        .vocalisFont(.body)
        .fixedSize(horizontal: false, vertical: true)
    }
    .vocalisForeground(.statusError)
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      Text(verbatim: "\(strings.errorLabel). \(strings.errorText(for: error))")
    )
    .accessibilityIdentifier(ExpansionAccessibilityID.error)
  }

  private var partialNotice: some View {
    Label {
      Text(verbatim: strings.partialNotice)
    } icon: {
      Image(systemName: "exclamationmark.circle.fill")
        .accessibilityHidden(true)
    }
    .vocalisFont(.callout)
    .vocalisForeground(.statusWarning)
    .fixedSize(horizontal: false, vertical: true)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier(ExpansionAccessibilityID.partialNotice)
  }

  // MARK: Candidates

  @ViewBuilder private var candidatesSection: some View {
    if !viewModel.candidates.isEmpty {
      VStack(alignment: .leading, spacing: VocalisSpacing.m) {
        HStack(alignment: .firstTextBaseline, spacing: VocalisSpacing.s) {
          Text(verbatim: strings.candidatesLabel)
            .vocalisFont(.headline)
            .vocalisForeground(.textPrimary)
          Spacer(minLength: VocalisSpacing.xs)
          Text(verbatim: strings.candidateCount(viewModel.candidates.count))
            .vocalisFont(.callout)
            .vocalisForeground(.textSecondary)
        }
        if viewModel.candidates.count == 1 && viewModel.submittedFragment != nil {
          Text(verbatim: strings.singleCandidateNotice)
            .vocalisFont(.callout)
            .vocalisForeground(.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(ExpansionAccessibilityID.singleCandidateNotice)
        }
        ForEach(viewModel.candidates) { candidate in
          CandidateCardView(
            candidate: candidate,
            strings: strings,
            isSpeaking: viewModel.speakingCandidateID == candidate.id
              && viewModel.speakingState.isSpeaking,
            isSaved: viewModel.savedCandidateIDs.contains(candidate.id),
            onSpeak: { Task { await viewModel.speak(candidate.id) } },
            onEdit: { viewModel.beginEditing(candidate.id) },
            onSave: { Task { await viewModel.saveAsPhrase(candidate.id) } }
          )
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(ExpansionAccessibilityID.candidates)
    }
  }

  // MARK: Speech

  @ViewBuilder private var speechBar: some View {
    if viewModel.speakingCandidateID != nil {
      VStack(alignment: .leading, spacing: VocalisSpacing.s) {
        if let failure = viewModel.speakingState.failure {
          Label {
            Text(verbatim: strings.ttsErrorText(for: failure))
          } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
              .accessibilityHidden(true)
          }
          .vocalisFont(.callout)
          .vocalisForeground(.statusError)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityElement(children: .combine)
        } else if viewModel.isSpeaking {
          Label {
            Text(verbatim: strings.speakingLabel)
          } icon: {
            Image(systemName: "speaker.wave.2.fill")
              .accessibilityHidden(true)
          }
          .vocalisFont(.callout)
          .vocalisForeground(.primary)
          .accessibilityElement(children: .combine)
        }
        ViewThatFits(in: .horizontal) {
          HStack(spacing: VocalisSpacing.s) {
            speechButtons
          }
          VStack(alignment: .leading, spacing: VocalisSpacing.s) {
            speechButtons
          }
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .vocalisPadding(VocalisSpacing.m)
      .vocalisBackground(.surface)
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(ExpansionAccessibilityID.speakingStatus)
    }
  }

  /// Stop and replay are primary communication controls (56 pt), matching the
  /// output card's stop and replay.
  @ViewBuilder private var speechButtons: some View {
    Button {
      Task { await viewModel.stopSpeaking() }
    } label: {
      Label {
        Text(verbatim: strings.stopSpeakingAction)
      } icon: {
        Image(systemName: "stop.fill")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.borderedProminent)
    .disabled(!viewModel.canStopSpeaking)
    .accessibilityLabel(Text(verbatim: strings.stopSpeakingAction))
    .accessibilityHint(Text(verbatim: strings.stopSpeakingHint))
    .accessibilityIdentifier(ExpansionAccessibilityID.stopSpeaking)

    Button {
      Task { await viewModel.replaySpeech() }
    } label: {
      Label {
        Text(verbatim: strings.replayAction(for: viewModel.speakingState))
      } icon: {
        Image(systemName: "arrow.clockwise")
          .accessibilityHidden(true)
      }
      .vocalisFont(.bodyEmphasized)
      .vocalisTouchTarget(primary: true)
    }
    .buttonStyle(.bordered)
    .disabled(!viewModel.canReplaySpeaking)
    .accessibilityLabel(Text(verbatim: strings.replayAction(for: viewModel.speakingState)))
    .accessibilityHint(Text(verbatim: strings.replayHint(for: viewModel.speakingState)))
    .accessibilityIdentifier(ExpansionAccessibilityID.replaySpeaking)
  }

  // MARK: Feedback

  @ViewBuilder private var feedbackSection: some View {
    if viewModel.isShowingSaveFeedback {
      noticeBanner(
        text: strings.saveSavedText,
        symbol: "checkmark.circle.fill",
        color: .statusSuccess,
        identifier: ExpansionAccessibilityID.saveFeedback,
        dismissIdentifier: ExpansionAccessibilityID.saveFeedbackDismiss,
        dismiss: { viewModel.dismissSaveFeedback() }
      )
    }
    if let saveError = viewModel.saveError {
      noticeBanner(
        text: strings.repositoryErrorText(for: saveError),
        symbol: "exclamationmark.triangle.fill",
        color: .statusError,
        identifier: ExpansionAccessibilityID.saveError,
        dismissIdentifier: ExpansionAccessibilityID.saveFeedbackDismiss,
        dismiss: { viewModel.dismissSaveFeedback() }
      )
    }
    if let historyError = viewModel.historyError {
      noticeBanner(
        text: strings.historyErrorText,
        symbol: "clock.badge.exclamationmark",
        color: .statusWarning,
        identifier: ExpansionAccessibilityID.historyError,
        dismissIdentifier: ExpansionAccessibilityID.historyErrorDismiss,
        dismiss: { viewModel.dismissHistoryError() }
      )
      .accessibilityValue(Text(verbatim: strings.repositoryErrorText(for: historyError)))
    }
  }

  private func noticeBanner(
    text: String,
    symbol: String,
    color: VocalisColor,
    identifier: String,
    dismissIdentifier: String,
    dismiss: @escaping () -> Void
  ) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: VocalisSpacing.s) {
      Label {
        Text(verbatim: text)
          .fixedSize(horizontal: false, vertical: true)
      } icon: {
        Image(systemName: symbol)
          .accessibilityHidden(true)
      }
      .vocalisFont(.callout)
      .vocalisForeground(color)
      .accessibilityElement(children: .combine)
      .accessibilityLabel(Text(verbatim: text))

      Spacer(minLength: VocalisSpacing.xs)

      Button(action: dismiss) {
        Text(verbatim: strings.dismissAction)
          .vocalisFont(.bodyEmphasized)
          .vocalisTouchTarget()
      }
      .buttonStyle(.plain)
      .accessibilityHint(Text(verbatim: strings.dismissHint))
      .accessibilityIdentifier(dismissIdentifier)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.m)
    .vocalisBackground(.surface)
    .vocalisCornerRadius()
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(identifier)
  }

  // MARK: Fallback

  @ViewBuilder private var fallbackSection: some View {
    if viewModel.isModelUnavailable && !viewModel.trimmedInput.isEmpty {
      VStack(alignment: .leading, spacing: VocalisSpacing.s) {
        Text(verbatim: strings.fallbackTitle)
          .vocalisFont(.headline)
          .vocalisForeground(.textPrimary)
        Text(verbatim: strings.fallbackBody)
          .vocalisFont(.body)
          .vocalisForeground(.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
        Text(verbatim: strings.fallbackPhraseBank)
          .vocalisFont(.callout)
          .vocalisForeground(.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .vocalisPadding(VocalisSpacing.m)
      .vocalisBackground(.surface)
      .vocalisCornerRadius()
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(ExpansionAccessibilityID.fallback)
    }
  }

  // MARK: Editor presentation

  /// `true` while an edit session is open; dismissing the sheet cancels it.
  private var isEditorPresented: Binding<Bool> {
    Binding(
      get: { viewModel.editSession != nil },
      set: { isPresented in
        if !isPresented {
          viewModel.cancelEditing()
        }
      }
    )
  }

  private var editorText: Binding<String> {
    Binding(
      get: { viewModel.editSession?.text ?? "" },
      set: { viewModel.updateEditText($0) }
    )
  }

  // MARK: Announcements

  private var stateAnnouncement: String? {
    switch viewModel.state {
    case .ready:
      return strings.candidateCount(viewModel.candidates.count)
    case .empty:
      return strings.emptyResultTitle
    case .failed(let error):
      return strings.errorText(for: error)
    case .idle, .expanding:
      return nil
    }
  }
}

/// Draws the label as is: system styles dim disabled labels below the contrast
/// audit, so the disabled state uses its own audited color pair instead.
private struct UndimmedButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.opacity(configuration.isPressed ? 0.8 : 1)
  }
}
