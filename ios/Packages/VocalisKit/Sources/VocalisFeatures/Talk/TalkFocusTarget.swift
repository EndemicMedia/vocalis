/// Where assistive technology focus goes (`20` section 9.1): to the title of
/// what opens, and back to the button that opened it.
enum TalkFocusTarget: Hashable {
  case title(TalkPanel)
  case opener(TalkPanel)
  case large
  case endAsk

  static func after(_ old: TalkPanel?, _ new: TalkPanel?) -> TalkFocusTarget? {
    if let new { return .title(new) }
    return old.map(TalkFocusTarget.opener)
  }
}
