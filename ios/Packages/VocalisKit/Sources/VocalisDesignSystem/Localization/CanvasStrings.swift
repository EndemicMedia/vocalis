import Foundation
import VocalisContracts

/// Localized strings of the canvas components. Same table as ``ShellStrings``.
public struct CanvasStrings: Sendable {
  private let shell: ShellStrings

  public init(shell: ShellStrings = .current) {
    self.shell = shell
  }

  public init(localeIdentifier: String?) {
    self.shell = ShellStrings(localeIdentifier: localeIdentifier)
  }

  public func string(_ key: String) -> String {
    shell.string(key)
  }

  public func placeTitle(_ destination: AppDestination) -> String {
    string(CanvasStringKey.place(destination))
  }

  public func conversationRunningLabel(_ title: String) -> String {
    String(format: string(CanvasStringKey.conversationRunning), title)
  }

  public func hearingTitle(_ state: HearingState) -> String {
    string(CanvasStringKey.hearingTitle(state))
  }

  public func hearingNotice(_ state: HearingState) -> String {
    string(CanvasStringKey.hearingNotice(state))
  }

  /// "Tone", or "Tone, probably".
  public func readingLabel(_ reading: Reading) -> String {
    let kind = string(CanvasStringKey.readingKind(reading.kind))
    guard reading.isProbable else { return kind }
    return String(format: string(CanvasStringKey.probably), kind)
  }

  public func readingWord(_ value: ReadingValue) -> String {
    string(CanvasStringKey.readingValue(value))
  }

  /// What VoiceOver reads for the status. `readings` is nil when the frame
  /// shows none (Show less, or no conversation).
  public func statusSummary(hearing: HearingState, readings: [Reading]?) -> String {
    var parts: [String] = []
    if hearing != .notListening {
      parts.append(string(CanvasStringKey.statusTitle))
    }
    parts.append(hearingTitle(hearing))
    if let readings {
      if readings.isEmpty {
        parts.append(string(CanvasStringKey.notEnoughWords))
      }
      parts += readings.map { "\(readingLabel($0)): \(readingWord($0.value))" }
    } else {
      parts.append(hearingNotice(hearing))
    }
    return parts.map { $0.hasSuffix(".") ? String($0.dropLast()) : $0 }
      .joined(separator: ". ") + "."
  }

  public func sourceTitle(_ source: SentenceSource) -> String {
    string(CanvasStringKey.source(source))
  }

  public func speakInputLabel(isOwn: Bool) -> String {
    string(isOwn ? CanvasStringKey.speakMine : CanvasStringKey.speakOther)
  }

  public func copyInputLabel(isOwn: Bool) -> String {
    string(isOwn ? CanvasStringKey.copyMine : CanvasStringKey.copyOther)
  }

  public func moreInputLabel(isOwn: Bool) -> String {
    string(isOwn ? CanvasStringKey.moreMine : CanvasStringKey.moreOther)
  }
}

/// Keys of the canvas strings. ``ShellStringKey/all`` includes ``all``.
public enum CanvasStringKey {
  public static let placesLabel = "canvas.places.label"
  public static let conversationRunning = "canvas.place.conversationRunning"
  public static let urgent = "canvas.urgent"
  public static let urgentNotice = "canvas.urgent.notice"
  public static let urgentClose = "canvas.urgent.close"
  public static let urgentStop = "canvas.urgent.stop"
  public static let urgentEmpty = "canvas.urgent.empty"
  public static let urgentFailed = "canvas.urgent.failed"
  public static let menuGo = "canvas.menu.go"
  public static let statusTitle = "canvas.status.title"
  public static let statusSubtitle = "canvas.status.subtitle"
  public static let notEnoughWords = "canvas.status.notEnoughWords"
  public static let why = "canvas.status.why"
  public static let probably = "canvas.status.probably"
  public static let speak = "canvas.sentence.speak"
  public static let showLarge = "canvas.sentence.showLarge"
  public static let copy = "canvas.sentence.copy"
  public static let copied = "canvas.sentence.copied"
  public static let more = "canvas.sentence.more"
  public static let speakMine = "canvas.sentence.input.speak.mine"
  public static let speakOther = "canvas.sentence.input.speak.other"
  public static let copyMine = "canvas.sentence.input.copy.mine"
  public static let copyOther = "canvas.sentence.input.copy.other"
  public static let moreMine = "canvas.sentence.input.more.mine"
  public static let moreOther = "canvas.sentence.input.more.other"

  public static func place(_ destination: AppDestination) -> String {
    "canvas.place.\(destination.rawValue)"
  }

  public static func hearingTitle(_ state: HearingState) -> String {
    "canvas.hearing.\(state.rawValue).title"
  }

  public static func hearingNotice(_ state: HearingState) -> String {
    "canvas.hearing.\(state.rawValue).notice"
  }

  public static func readingKind(_ kind: ReadingKind) -> String {
    "canvas.reading.kind.\(kind.rawValue)"
  }

  public static func readingValue(_ value: ReadingValue) -> String {
    "canvas.reading.value.\(value.rawValue)"
  }

  public static func source(_ source: SentenceSource) -> String {
    "canvas.sentence.source.\(source.rawValue)"
  }

  public static var all: [String] {
    var keys: [String] = [
      placesLabel, conversationRunning, urgent, statusTitle, statusSubtitle, notEnoughWords, why,
      probably, speak, showLarge, copy, copied, more, speakMine, speakOther, copyMine, copyOther,
      moreMine, moreOther, urgentNotice, urgentClose, urgentStop, urgentEmpty, urgentFailed, menuGo,
    ]
    keys += PlaceItem.destinations.map(place)
    keys += HearingState.allCases.map(hearingTitle)
    keys += HearingState.allCases.map(hearingNotice)
    keys += ReadingKind.allCases.map(readingKind)
    keys += ReadingValue.allCases.map(readingValue)
    keys += SentenceSource.allCases.map(source)
    return keys
  }
}
