import Foundation

/// Keys of the `Settings` string table (Settings and first run).
public enum SettingsStringKey: String, Sendable, CaseIterable {
  case title = "settings.screen.title"
  case sectionConversation = "settings.section.conversation"
  case sectionVoice = "settings.section.voice"
  case sectionYou = "settings.section.you"
  case sectionHistory = "settings.section.history"
  case back = "settings.back"
  case errorRead = "settings.error.read"
  case retry = "settings.retry"
  case answerTitle = "settings.answer.title"
  case answerVocalis = "settings.answer.vocalisSpeaks"
  case answerVocalisDetail = "settings.answer.vocalisSpeaks.detail"
  case answerMe = "settings.answer.iSayIt"
  case answerMeDetail = "settings.answer.iSayIt.detail"
  case modeTitle = "settings.mode.title"
  case modeChoose = "settings.mode.choose"
  case modeChooseDetail = "settings.mode.choose.detail"
  case modeQuick = "settings.mode.quick"
  case modeQuickDetail = "settings.mode.quick.detail"
  case modeLive = "settings.mode.live"
  case modeLiveDetail = "settings.mode.live.detail"
  case modeConfirm = "settings.mode.confirm"
  case modeTurnOn = "settings.mode.turnOn"
  case modeCancel = "settings.mode.cancel"
  case delayTitle = "settings.delay.title"
  case unsureTitle = "settings.unsure.title"
  case unsureShow = "settings.unsure.showChoices"
  case unsureOwn = "settings.unsure.ownWords"
  case unsureCountdown = "settings.unsure.countdown"
  case countdownTitle = "settings.countdown.title"
  case languageTitle = "settings.language.title"
  case nameTitle = "settings.name.title"
  case styleTitle = "settings.style.title"
  case styleNote = "settings.style.note"
  case styleNone = "settings.style.none"
  case styleCasual = "settings.style.casual"
  case styleFormal = "settings.style.formal"
  case styleWarm = "settings.style.warm"
  case styleShort = "settings.style.concise"
  case stylePlayful = "settings.style.witty"
  case instructionsTitle = "settings.instructions.title"
  case instructionsNote = "settings.instructions.note"
  case instructionsCount = "settings.instructions.count"
  case instructionsReset = "settings.instructions.reset"
  case setupAgain = "settings.setup.again"
  case selected = "settings.selected"
  case progress = "settings.firstRun.progress"
  case skip = "settings.firstRun.skip"
  case proceed = "settings.firstRun.continue"
  case noticeTitle = "settings.firstRun.notice.title"
  case noticeAccount = "settings.firstRun.notice.account"
  case noticeAudio = "settings.firstRun.notice.audio"
  case noticeOthers = "settings.firstRun.notice.others"
  case noticeWrong = "settings.firstRun.notice.wrong"
  case answerNote = "settings.firstRun.answer.note"
}

/// Text of Settings and first run. A missing translation falls back to
/// English, then to the key.
public struct SettingsStrings: Sendable {
  public static let tableName = "Settings"

  private let primary: Bundle?
  private let english: Bundle?

  /// - Parameter localeIdentifier: `nil` follows the system language.
  public init(localeIdentifier: String? = nil) {
    let bundle = ShellStrings.resourceBundle
    english = Self.lproj("en", in: bundle)
    primary = localeIdentifier.map { Self.lproj($0, in: bundle) } ?? bundle
  }

  public func callAsFunction(_ key: SettingsStringKey) -> String {
    let marker = "\u{0}missing"
    for bundle in [primary, english].compactMap({ $0 }) {
      let text = bundle.localizedString(
        forKey: key.rawValue, value: marker, table: Self.tableName)
      if text != marker { return text }
    }
    return key.rawValue
  }

  /// A format string filled with `arguments`.
  public func format(_ key: SettingsStringKey, _ arguments: any CVarArg...) -> String {
    String(format: self(key), arguments: arguments)
  }

  /// `swift build` lowercases lproj names, so the match ignores case.
  private static func lproj(_ identifier: String, in bundle: Bundle) -> Bundle? {
    let wanted = identifier.replacingOccurrences(of: "_", with: "-").lowercased()
    let language = wanted.split(separator: "-").first.map(String.init) ?? wanted
    let names = bundle.localizations
    let name =
      names.first { $0.lowercased() == wanted }
      ?? names.first { $0.lowercased().split(separator: "-").first.map(String.init) == language }
    guard let name, let path = bundle.path(forResource: name, ofType: "lproj") else {
      return nil
    }
    return Bundle(path: path)
  }
}
