import SwiftUI
import VocalisContracts
import VocalisConversation
import VocalisDesignSystem

/// What is open over or inside the screen. View state only.
enum TalkPanel: Equatable {
  case howYouAnswer
  case why
  case phrases
  case view
  /// "What was said", opened from its one line in Focus.
  case said
}

/// The Talk screen (`20` section 6.2): how it is going, what was said, what you
/// can do now, and the dock.
///
/// The caller owns the ``TalkStore`` so a conversation survives a change of
/// place.
public struct TalkScreen: View {
  @Bindable var store: TalkStore
  let strings: TalkStrings
  let phrases: [TalkPhrase]
  private let screenIdentifier: String?

  @State var panel: TalkPanel?
  /// Show large for a sentence the session is not itself showing.
  @State var localLarge: String?
  @State var editingIndex: Int?
  @State var editDraft = ""
  @State var editFailed = false
  @State var showsRewording = false
  /// Focus: the user swapped their own words into the large place.
  @State var focusShowsOwn = false
  /// `nil` until a group was asked for or picked.
  @State var phraseGroup: ReadyPhraseGroup?
  /// "Check a line": each heard line can be tapped.
  @State var isCheckingLines = false
  @State var checkedLine: Int?
  /// The room Talk has, keyboard or not.
  @State var canvasSize = CGSize.zero
  /// The height of the scrolling content, above the dock.
  @State private var visibleHeight = CGFloat.zero
  @State private var scrollPosition = ScrollPosition()
  @FocusState var isFieldFocused: Bool
  /// Where VoiceOver and Switch Control are sent when a panel opens or closes.
  @AccessibilityFocusState var focus: TalkFocusTarget?

  @Environment(\.dynamicTypeSize) var typeSize
  @Environment(\.vocalisAccessibility) private var accessibility
  @Environment(\.sentencePasteboard) var pasteboard
  @Environment(\.openURL) var openURL
  /// False under a stage, where the keyboard must not reach Talk.
  @Environment(\.isEnabled) private var isEnabled

  public init(
    store: TalkStore,
    phrases: [TalkPhrase]? = nil,
    strings: TalkStrings = TalkStrings(),
    screenIdentifier: String? = TalkAccessibilityID.screen
  ) {
    self.store = store
    self.strings = strings
    self.phrases = phrases ?? []
    self.screenIdentifier = screenIdentifier
  }

  public var body: some View {
    Group {
      // Face to face shows a large sentence on the far half, not on a stage.
      if let large = largeText, !isFaceToFace {
        largeStage(large)
      } else if store.message.isOpen {
        MessageScreen(message: store.message, strings: strings)
      } else {
        halves
      }
    }
    .background {
      GeometryReader { proxy in
        Color.clear.onChange(of: proxy.size, initial: true) { _, size in canvasSize = size }
      }
      .ignoresSafeArea(.keyboard)
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(screenIdentifier ?? "talk-screen")
    .onAppear {
      store.activate()
      store.setAssistiveTechnology(isRunning: accessibility.assistiveTechnologyRunning)
    }
    .onDisappear { store.leftTalkScreen() }
    // Settings, first run or History may have changed the choices meanwhile.
    .task { await store.load() }
    .onChange(of: accessibility.assistiveTechnologyRunning) { _, running in
      store.setAssistiveTechnology(isRunning: running)
    }
    .onChange(of: store.session.turn) { _, _ in
      editingIndex = nil
      showsRewording = false
      focusShowsOwn = false
      localLarge = nil
    }
    // A sentence on Show large belongs to the conversation it was shown in.
    .onChange(of: store.isConversationRunning) { _, _ in localLarge = nil }
    // What is being spoken replaces what was only shown.
    .onChange(of: store.session.isVocalisSpeaking) { _, isSpeaking in
      if isSpeaking { localLarge = nil }
    }
    .onChange(of: panel) { old, new in
      // The microphone never stays on behind a closed panel.
      if old == .howYouAnswer { store.cancelVoiceLevelSample() }
      moveFocus(TalkFocusTarget.after(old, new))
    }
    .focusedSceneValue(\.vocalisTalkActions, isEnabled ? talkActions : nil)
    // Any touch stops a countdown.
    .simultaneousGesture(
      TapGesture().onEnded {
        if case .countdown = store.session.answer { store.send(.touched) }
      })
  }

  var showsReadings: Bool { store.showsReadings }

  /// The near half of Face to face is Focus, also where the far half does not fit.
  var isFocus: Bool { store.view != .full }

  private var isFaceToFace: Bool {
    store.view == .faceToFace && TalkViewRow.fitsFaceToFace(canvasSize)
  }

  private var halves: some View {
    GeometryReader { proxy in
      VStack(spacing: 0) {
        if isFaceToFace {
          PartnerPanel(
            model: PartnerPanelModel(session: store.session, shown: localLarge), strings: strings
          )
          .frame(height: farHeight(visible: proxy.size.height))
          // Above the keyboard it can be shorter than its content.
          .clipped()
          // Read last: it repeats what the user already chose.
          .accessibilitySortPriority(-1)
        }
        content
      }
    }
  }

  /// Half the canvas; less while the keyboard is up, so the near half stays usable.
  private func farHeight(visible: CGFloat) -> CGFloat {
    max(0, min(canvasSize.height / 2, visible - TalkViewRow.minimumHalfHeight))
  }

  private var content: some View {
    GeometryReader { proxy in
      let isWide = proxy.size.width >= 900 && !typeSize.isAccessibilitySize
      // In one column the controls above the wording push Speak below the screen.
      let picksInColumn =
        !isWide && !isFocus && !typeSize.isAccessibilitySize && store.moment == .pick
      // The controls sit below the scrolling content, never over it.
      VStack(spacing: 0) {
        ScrollViewReader { scroller in
          ScrollView {
            VStack(alignment: .leading, spacing: VocalisSpacing.m) {
              if store.settings.needsAnsweringStyleQuestion {
                answeringStyleQuestion
              }
              // While picking, the controls move below the wording, so Speak needs no scrolling.
              // The near half of Face to face is too short even for the status line above it.
              if picksInColumn {
                statusFrame
              } else if !picksInFocus {
                status
              } else if !isFaceToFace {
                statusFrame
              }
              if store.session.mode != .choose { modeIndicator }
              if let problem = store.speechProblem { speechProblemCard(problem) }
              if panel == .howYouAnswer { howYouAnswerPanel }
              if panel == .why { whyPanel }
              if panel == .view { viewPanel(in: canvasSize) }
              if picksInFocus {
                answerZone.environment(\.largeSentenceHeight, largeSentenceRoom)
                if isFaceToFace { status } else { controls }
                if showsSaidZone { focusSaidZone }
              } else if isFocus {
                if showsSaidZone { focusSaidZone }
                answerZone
              } else if isWide && showsSaidZone {
                HStack(alignment: .top, spacing: VocalisSpacing.m) {
                  // The rest is for the answers, so they take fewer rows (`20` section 5).
                  saidZone.frame(width: 404)
                  answerZone
                }
              } else {
                if showsSaidZone { saidZone }
                answerZone
                if picksInColumn { controls }
              }
              // The text is large: pinned, the dock would leave no room for the conversation.
              if dockScrolls { controls(dock: dockWithoutStop) }
            }
            .vocalisPadding(picksInFocus ? VocalisSpacing.s : VocalisSpacing.m)
          }
          .scrollPosition($scrollPosition)
          .onGeometryChange(for: CGFloat.self, of: \.size.height) { visibleHeight = $0 }
          // The wording is at the top: an earlier scroll or rotation must not hide it.
          .onChange(of: picksInFocus) {
            // The open typing field would cover the wording; Type opens it again.
            if picksInFocus { store.isTyping = false }
            scrollToWording()
          }
          .onChange(of: canvasSize) { scrollToWording() }
          // A conversation that starts or ends is read from its status down.
          .onChange(of: store.phase) { scroll(to: store.phase, with: scroller) }
        }
        Group {
          if dockScrolls { stopBar } else { controls(dock: dock) }
        }
        .vocalisPadding(VocalisSpacing.s)
        .accessibilitySortPriority(stopPriority)
      }
      .background { viewShortcuts(in: canvasSize) }
    }
  }

  /// Focus with wordings to pick from, at ordinary text sizes (`20` section 6.2.15).
  var picksInFocus: Bool {
    isFocus && !typeSize.isAccessibilitySize && store.moment == .pick
  }

  /// At accessibility sizes the question to end is far below the top, so it is
  /// brought up with its buttons.
  private func scroll(to phase: ConversationPhase, with scroller: ScrollViewProxy) {
    if phase == .askingEnd && typeSize.isAccessibilitySize {
      scroller.scrollTo(TalkAccessibilityID.endConfirm, anchor: .top)
    } else {
      scrollPosition.scrollTo(edge: .top)
    }
  }

  private func scrollToWording() {
    if picksInFocus { scrollPosition.scrollTo(edge: .top) }
  }

  /// What is left for the large sentence beside the status line and the card's buttons.
  private var largeSentenceRoom: CGFloat {
    // The note of how it may land can take a line of its own.
    max(0, min(280, visibleHeight - (store.impressions.isEmpty ? 250 : 280)))
  }

  private var showsSaidZone: Bool { store.isConversationRunning }

  /// The phrases panel, when open, above the dock.
  private func controls(dock: some View) -> some View {
    VStack(spacing: VocalisSpacing.s) {
      if panel == .phrases { phrasesPanel }
      dock
    }
  }

  // MARK: Status and controls

  private var hearingState: HearingState {
    HearingState(rawValue: store.hearing.rawValue) ?? .notListening
  }

  /// Tone and style from the words only, so both are "probably".
  private var readings: [Reading] {
    guard let reading = store.reading else { return [] }
    var result: [Reading] = []
    if store.settings.shows(.tone), let tone = ReadingValue(rawValue: reading.tone.rawValue) {
      result.append(Reading(kind: .tone, value: tone, isProbable: true))
    }
    if store.settings.shows(.style),
      let style = ReadingValue(rawValue: reading.style.rawValue)
    {
      result.append(Reading(kind: .style, value: style, isProbable: true))
    }
    return result
  }

  private var statusFrame: some View {
    ConversationStatus(
      hearing: hearingState, readings: readings, showsReadings: showsReadings,
      level: store.level, isCompact: isFocus, onWhy: { toggle(.why) }
    )
    // Closing "Why?" comes back to the frame that holds its button.
    .accessibilityFocused($focus, equals: .opener(.why))
  }

  /// The controls sit under the status, never beside it: a column of them there
  /// pushed the answers off the screen.
  private var status: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      statusFrame
      controls
    }
  }

  /// A pinned dock would cover the content at large text, or the sentence editor and its Save
  /// button above the keyboard. Then it scrolls, and only Stop voice stays pinned.
  private var dockScrolls: Bool { typeSize.isAccessibilitySize || editingIndex != nil }

  /// Shown for as long as Quick or Live is on, so that nobody is surprised by
  /// a voice: text and a symbol, not colour.
  private var modeIndicator: some View {
    HStack(alignment: .top, spacing: VocalisSpacing.xs) {
      Image(systemName: "waveform.badge.mic").accessibilityHidden(true)
      text(
        store.session.mode == .live
          ? strings(
            "Live is on. Vocalis speaks when you stop talking.",
            "Ao vivo está ligado. O Vocalis fala quando você para de falar.")
          : strings(
            "Quick is on. Vocalis speaks after a short wait, unless you touch the screen.",
            "Rápido está ligado. O Vocalis fala depois de uma pequena espera, a não ser que você toque na tela."
          ),
        .callout)
    }
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier(TalkAccessibilityID.modeIndicator)
  }

  /// Never inside the status. Only while a conversation runs.
  @ViewBuilder
  private var controls: some View {
    if store.isConversationRunning {
      // In one row where they fit: a second row pushes the answers below the dock.
      buttonRow { controlButtons }
    } else {
      howYouAnswerButton
    }
  }

  @ViewBuilder
  private var controlButtons: some View {
    if store.phase == .paused {
      button(
        strings("Resume listening", "Voltar a ouvir"), "play.fill",
        id: TalkAccessibilityID.resume
      ) { store.send(.resume) }
    } else {
      button(
        strings("Pause listening", "Pausar a escuta"), "pause.fill",
        id: TalkAccessibilityID.pause
      ) { store.send(.pause) }
    }
    button(
      showsReadings ? strings("Show less", "Mostrar menos") : strings("Show more", "Mostrar mais"),
      showsReadings ? "eye.slash" : "eye", id: TalkAccessibilityID.less
    ) {
      store.setShowsReadings(!showsReadings)
      if panel == .why { panel = nil }
    }
    button(strings("View", "Vista"), "rectangle.split.1x2", id: TalkAccessibilityID.view) {
      toggle(.view)
    }
    .accessibilityFocused($focus, equals: .opener(.view))
    howYouAnswerButton
    button(strings("End", "Encerrar"), "xmark", id: TalkAccessibilityID.end) {
      panel = nil
      store.send(.askEnd)
    }
  }

  private var howYouAnswerButton: some View {
    button(
      strings("How you answer", "Como você responde"), "person.wave.2",
      id: TalkAccessibilityID.options
    ) { toggle(.howYouAnswer) }
    .accessibilityFocused($focus, equals: .opener(.howYouAnswer))
  }

  /// Stop comes first for Switch Control while the app speaks.
  var stopPriority: Double { store.session.isVocalisSpeaking ? 1 : 0 }

  /// Waits one turn of the run loop, so the target is on screen.
  private func moveFocus(_ target: TalkFocusTarget?) {
    Task { @MainActor in
      await Task.yield()
      focus = target
    }
  }

  func panelTitle(_ title: String, of target: TalkPanel) -> some View {
    text(title, .headline)
      .accessibilityAddTraits(.isHeader)
      .accessibilityFocused($focus, equals: .title(target))
  }

  func toggle(_ target: TalkPanel) {
    panel = panel == target ? nil : target
  }

  /// A named button with its symbol.
  func button(
    _ title: String, _ symbol: String, kind: VocalisButton<TalkLabel>.Kind = .plain,
    size: VocalisButton<TalkLabel>.Size = .regular, id: String,
    action: @escaping @MainActor () -> Void
  ) -> some View {
    VocalisButton(kind, size: size, action: action) {
      TalkLabel(title: title, symbol: symbol)
    }
    .accessibilityIdentifier(id)
  }

  func text(
    _ value: String, _ font: VocalisTypography = .body, _ color: VocalisColor = .textPrimary
  ) -> some View {
    Text(verbatim: value)
      .vocalisFont(font)
      .foregroundStyle(color.color)
      .fixedSize(horizontal: false, vertical: true)
  }
}

/// Symbol and name; the symbol is decorative.
public struct TalkLabel: View {
  let title: String
  let symbol: String

  @Environment(\.stacksTalkLabels) private var isStacked

  public var body: some View {
    // One view in both shapes, so the Dynamic Type audit sees text that scales.
    let layout =
      isStacked
      ? AnyLayout(VStackLayout(spacing: VocalisSpacing.xxs))
      : AnyLayout(HStackLayout(spacing: VocalisSpacing.xs))
    layout {
      Image(systemName: symbol).accessibilityHidden(true)
      Text(verbatim: title)
        .multilineTextAlignment(isStacked ? .center : .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
  }
}
