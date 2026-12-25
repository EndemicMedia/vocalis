import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// The first-run stage: one question per step on a flat background, with
/// Urgent reachable when the host gives an action for it.
public struct FirstRunStage: View {
  private let viewModel: FirstRunViewModel
  private let strings: SettingsStrings
  private let setupStrings: SetupStrings
  private let onUrgent: (@MainActor () -> Void)?
  @AccessibilityFocusState private var focusedStep: FirstRunViewModel.Step?

  public init(
    viewModel: FirstRunViewModel,
    strings: SettingsStrings = SettingsStrings(),
    setupStrings: SetupStrings = SetupStrings(),
    onUrgent: (@MainActor () -> Void)? = nil
  ) {
    self.viewModel = viewModel
    self.strings = strings
    self.setupStrings = setupStrings
    self.onUrgent = onUrgent
  }

  public var body: some View {
    VStack(spacing: VocalisSpacing.m) {
      if let step = viewModel.step {
        header(step)
        scrolled { content(step) }
      } else if viewModel.phase == .example {
        scrolled {
          ExampleConversationView(strings: setupStrings) { viewModel.closeExample() }
        }
      }
      if let onUrgent {
        HStack {
          Spacer()
          UrgentButton(action: onUrgent)
        }
      }
    }
    .vocalisPadding(VocalisSpacing.l)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .vocalisBackground(.background)
  }

  private func scrolled(@ViewBuilder _ content: () -> some View) -> some View {
    ScrollView {
      content()
        .frame(maxWidth: VocalisContentWidth.readable)
        .frame(maxWidth: .infinity)
    }
  }

  private func header(_ step: FirstRunViewModel.Step) -> some View {
    HStack {
      if step != .welcome {
        VocalisButton(.plain, size: .small) {
          viewModel.back()
        } label: {
          Label(strings(.back), systemImage: "chevron.backward")
        }
        .accessibilityIdentifier(SettingsAccessibilityID.firstRunBack)
      }
      Spacer()
      Text(
        verbatim: strings.format(
          .progress, step.rawValue, FirstRunViewModel.Step.allCases.count)
      )
      .vocalisFont(.callout)
      .vocalisForeground(.textSecondary)
      Spacer()
      VocalisButton(.text, size: .small) {
        Task { await viewModel.skip() }
      } label: {
        Text(verbatim: strings(.skip))
      }
      .accessibilityIdentifier(SettingsAccessibilityID.firstRunSkip)
    }
  }

  private func content(_ step: FirstRunViewModel.Step) -> some View {
    VStack(spacing: VocalisSpacing.m) {
      Text(verbatim: title(step))
        .vocalisFont(.largeTitle)
        .vocalisForeground(.textPrimary)
        .multilineTextAlignment(.center)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier(SettingsAccessibilityID.firstRunStep(step.rawValue))
        .accessibilityFocused($focusedStep, equals: step)
        .onChange(of: step, initial: true) { focusedStep = step }
      switch step {
      case .welcome: welcome
      case .privacy: privacy
      case .language: languages
      case .answeringStyle: answers
      case .level: levels
      case .device: device
      }
    }
  }

  private func title(_ step: FirstRunViewModel.Step) -> String {
    switch step {
    case .welcome: setupStrings("Welcome to Vocalis", "Boas-vindas ao Vocalis")
    case .privacy: strings(.noticeTitle)
    case .language:
      setupStrings("Which language do you speak here?", "Que idioma você fala aqui?")
    case .answeringStyle: strings(.answerTitle)
    case .level: setupStrings("What should Vocalis show you?", "O que o Vocalis deve mostrar?")
    case .device: setupStrings("What works on this iPad", "O que funciona neste iPad")
    }
  }

  @ViewBuilder private var welcome: some View {
    paragraph(
      setupStrings(
        "Vocalis helps you say what you mean, in your own words. Set-up takes about two minutes.",
        "O Vocalis ajuda você a dizer o que quer, com as suas palavras. A preparação leva uns dois minutos."
      ))
    note(
      setupStrings(
        "Text size and other accessibility choices follow your iPad's settings.",
        "O tamanho do texto e outras opções de acessibilidade seguem os ajustes do iPad."))
    primary(setupStrings("Start", "Começar")) { viewModel.start() }
  }

  @ViewBuilder private var privacy: some View {
    ForEach(
      [SettingsStringKey.noticeAccount, .noticeAudio, .noticeOthers, .noticeWrong], id: \.self
    ) { key in
      paragraph(strings(key))
    }
    paragraph(setupStrings.microphoneNotice)
    primary(strings(.proceed)) { Task { await viewModel.acceptNotice() } }
  }

  @ViewBuilder private var languages: some View {
    ForEach(LanguageTag.mvpLanguages, id: \.self) { language in
      SettingsChoiceRow(
        title: languageName(language),
        isSelected: viewModel.language == language,
        identifier: "firstrun-language-\(language.rawValue)"
      ) {
        viewModel.selectLanguage(language)
      }
    }
    primary(strings(.proceed)) { Task { await viewModel.confirmLanguage() } }
  }

  @ViewBuilder private var answers: some View {
    note(strings(.answerNote))
    ForEach(AnsweringStyle.allCases, id: \.self) { style in
      SettingsChoiceRow(
        title: strings(style == .vocalisSpeaks ? .answerVocalis : .answerMe),
        detail: strings(style == .vocalisSpeaks ? .answerVocalisDetail : .answerMeDetail),
        isSelected: false,
        identifier: SettingsAccessibilityID.firstRunAnswer(style.rawValue),
        minimumHeight: 120
      ) {
        Task { await viewModel.choose(style) }
      }
    }
  }

  @ViewBuilder private var levels: some View {
    ForEach(ReadingLevel.allCases, id: \.self) { level in
      SettingsChoiceRow(
        title: setupStrings.title(of: level),
        detail: setupStrings.detail(of: level),
        isSelected: viewModel.level == level,
        identifier: "firstrun-level-\(level.rawValue)",
        minimumHeight: 120
      ) {
        viewModel.selectLevel(level)
      }
    }
    note(setupStrings.readingDisclaimer)
    if viewModel.level == nil {
      note(setupStrings("Pick one to go on", "Escolha uma opção para continuar"))
    }
    primary(strings(.proceed)) { Task { await viewModel.confirmLevel() } }
      .disabled(viewModel.level == nil)
  }

  @ViewBuilder private var device: some View {
    paragraph(setupStrings.modelStatus(viewModel.modelAvailability))
    note(setupStrings.worksWithoutModel)
    primary(setupStrings("Go to Talk", "Ir para Conversar")) {
      Task { await viewModel.finish() }
    }
    VocalisButton(.outline) {
      Task { await viewModel.finish(showingExample: true) }
    } label: {
      Text(verbatim: setupStrings("See an example", "Ver um exemplo"))
    }
    .accessibilityIdentifier("firstrun-see-example")
  }

  private func paragraph(_ text: String) -> some View {
    Text(verbatim: text)
      .vocalisFont(.communication)
      .vocalisForeground(.textPrimary)
      .multilineTextAlignment(.center)
      .fixedSize(horizontal: false, vertical: true)
  }

  private func note(_ text: String) -> some View {
    Text(verbatim: text)
      .vocalisFont(.body)
      .vocalisForeground(.textSecondary)
      .multilineTextAlignment(.center)
      .fixedSize(horizontal: false, vertical: true)
  }

  private func primary(_ title: String, action: @escaping @MainActor () -> Void) -> some View {
    VocalisButton(.filled, size: .large, action: action) {
      Text(verbatim: title)
    }
    .accessibilityIdentifier(SettingsAccessibilityID.firstRunContinue)
  }

  /// Each language is named in itself.
  private func languageName(_ language: LanguageTag) -> String {
    let locale = Locale(identifier: language.rawValue)
    return locale.localizedString(forIdentifier: language.rawValue)?.capitalized(with: locale)
      ?? language.rawValue
  }
}

extension View {
  /// Puts the first-run stage over this view until it is finished. The view
  /// underneath is hidden from touch and assistive technology meanwhile.
  public func firstRun(
    _ viewModel: FirstRunViewModel,
    strings: SettingsStrings = SettingsStrings(),
    onUrgent: (@MainActor () -> Void)? = nil
  ) -> some View {
    modifier(FirstRunGate(viewModel: viewModel, strings: strings, onUrgent: onUrgent))
  }
}

private struct FirstRunGate: ViewModifier {
  let viewModel: FirstRunViewModel
  let strings: SettingsStrings
  let onUrgent: (@MainActor () -> Void)?

  func body(content: Content) -> some View {
    let isCovering = viewModel.phase != .done
    content
      .accessibilityHidden(isCovering)
      .allowsHitTesting(!isCovering)
      .overlay {
        if isCovering {
          FirstRunStage(viewModel: viewModel, strings: strings, onUrgent: onUrgent)
            .accessibilityAddTraits(.isModal)
        }
      }
      .task { await viewModel.load() }
  }
}
