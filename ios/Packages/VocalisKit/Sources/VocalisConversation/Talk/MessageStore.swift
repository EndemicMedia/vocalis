import Foundation
import Observation
import VocalisContracts

/// One sentence the user can copy, share or speak in Message mode.
public struct MessageWording: Identifiable, Hashable, Sendable {
  public enum Author: Sendable { case you, vocalis }

  public static let ownID = "own"

  public let id: String
  public let author: Author
  public let text: String
  /// How it may sound to the sender. Arrives later, and may never.
  public var impression: ReplyImpression?
}

/// Message mode (`18` section 5.5, `20` section 6.2.10): a message pasted from
/// a chat app, how it sounds, what was asked, and wordings for a reply.
///
/// Nothing here is kept: ``close()`` clears the message, the readings and the
/// reply. The microphone is never used.
@MainActor
@Observable
public final class MessageStore {
  public private(set) var isOpen = false
  public private(set) var received: String?
  public private(set) var sentences: [String] = []
  /// Tone and style of the message, or `nil` while none could be read.
  public private(set) var reading: ConversationReading?
  /// The sentence that led to the tone, for "Why?".
  public private(set) var toneReason: String?
  /// Empty until "Show other ways"; then the user's own words come first.
  public private(set) var wordings: [MessageWording] = []
  public private(set) var isWorking = false
  /// No other wording could be made; the user's own words are still offered.
  public private(set) var noOtherWays = false
  public private(set) var copiedID: String?
  public private(set) var isSpeaking = false
  /// What the user is writing.
  public var draft = ""

  public var language: LanguageTag
  /// Stands in for the system Paste button in UI tests.
  public var pasteStandIn: String?
  /// Readings of the message the user switched off.
  public private(set) var hiddenReadings: Set<ReadingOption> = []
  /// Set from the user's reading choice. Off: the reader is not asked.
  var readsTone = false {
    didSet {
      guard !readsTone else { return }
      reading = nil
      toneReason = nil
    }
  }
  var readsImpressions = false {
    didSet {
      guard !readsImpressions else { return }
      for index in wordings.indices { wordings[index].impression = nil }
    }
  }

  @ObservationIgnored private let rephraser: any TalkRephrasing
  @ObservationIgnored private let reader: (any ConversationReader)?
  @ObservationIgnored private let tts: any TTSService
  @ObservationIgnored private var tasks: [Task<Void, Never>] = []
  /// Changes with every message and every close, so late answers are dropped.
  @ObservationIgnored private var generation = 0
  /// Changes whenever the reply is cleared, for the same reason.
  @ObservationIgnored private var replyGeneration = 0
  /// Changes with every Speak and every Stop, so only the newest Speak may say
  /// that speech is over; an older one that was stopped must not.
  @ObservationIgnored private var speechID = 0
  /// The newest Stop, which the next Speak waits for.
  @ObservationIgnored private var pendingStop: Task<Void, Never>?

  public init(
    language: LanguageTag,
    rephraser: any TalkRephrasing,
    reader: (any ConversationReader)?,
    tts: any TTSService
  ) {
    self.language = language
    self.rephraser = rephraser
    self.reader = reader
    self.tts = tts
  }

  func honor(_ settings: ConversationSettings) {
    hiddenReadings = settings.hiddenReadings
    readsTone = settings.shows(.tone) || settings.shows(.style)
    readsImpressions = settings.shows(.impression)
  }

  // MARK: Derived

  /// What they asked: sentences ending in a question mark, plus the one the
  /// reader found.
  public var questions: [String] {
    var indices = Set(sentences.indices.filter { sentences[$0].hasSuffix("?") })
    if let asked = reading?.askedIndex, sentences.indices.contains(asked) { indices.insert(asked) }
    return indices.sorted().map { sentences[$0] }
  }

  public var hasMessage: Bool { received != nil }

  public var canShowOtherWays: Bool { !trimmedDraft.isEmpty && !isWorking && wordings.isEmpty }

  private var trimmedDraft: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

  // MARK: Intents

  public func open() {
    isOpen = true
  }

  /// "Close message": nothing stays in memory.
  public func close() {
    generation += 1
    cancelWork()
    isOpen = false
    received = nil
    sentences = []
    reading = nil
    toneReason = nil
    clearReply()
  }

  /// The other person's words go; what the user wrote stays. For a locked
  /// device (`18` section 7.3).
  public func forgetTheirMessage() {
    generation += 1
    received = nil
    sentences = []
    reading = nil
    toneReason = nil
  }

  /// A message from the Paste button. It replaces the last one and its reply.
  public func receive(_ message: String) {
    let text = message.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return }
    generation += 1
    cancelWork()
    isOpen = true
    received = text
    sentences = MessageSentences.split(text)
    reading = nil
    toneReason = nil
    clearReply()
    readTone()
  }

  /// "Show other ways" for what the user wrote.
  public func showOtherWays() {
    guard canShowOtherWays else { return }
    let own = trimmedDraft
    wordings = [MessageWording(id: MessageWording.ownID, author: .you, text: own)]
    noOtherWays = false
    isWorking = true
    let generation = replyGeneration
    run { [weak self, rephraser, language] in
      let rewrites = try? await rephraser.rephrase(own, language: language)
      guard let self, self.replyGeneration == generation else { return }
      self.isWorking = false
      self.addWordings(rewrites ?? [])
    }
  }

  /// "Change your words": the wordings close and the draft is open again.
  public func changeWords() {
    if let own = wordings.first(where: { $0.author == .you }) { draft = own.text }
    clearReply(keepingDraft: true)
  }

  public func markCopied(_ id: String) {
    copiedID = id
  }

  public func speak(_ wording: MessageWording) {
    guard !isSpeaking else { return }
    isSpeaking = true
    speechID += 1
    let id = speechID
    let utterance = TTSUtterance(text: wording.text, language: language)
    let stopping = pendingStop
    run { [weak self, tts] in
      await stopping?.value
      // Closed or replaced while waiting: nothing may start now.
      guard !Task.isCancelled else { return }
      try? await tts.speak(utterance)
      guard let self, self.speechID == id else { return }
      self.isSpeaking = false
    }
  }

  public func stopVoice() {
    speechID += 1
    isSpeaking = false
    let previous = pendingStop
    pendingStop = run { [tts] in
      await previous?.value
      await tts.stop()
    }
  }

  /// Waits for what is running; for tests.
  public func settle() async {
    var finished = 0
    while finished < tasks.count {
      await tasks[finished].value
      finished += 1
    }
  }

  // MARK: Work

  private func cancelWork() {
    for task in tasks { task.cancel() }
    tasks = []
  }

  private func clearReply(keepingDraft: Bool = false) {
    if isSpeaking { stopVoice() }
    replyGeneration += 1
    wordings = []
    isWorking = false
    noOtherWays = false
    copiedID = nil
    if !keepingDraft { draft = "" }
  }

  private func addWordings(_ rewrites: [TalkRewrite]) {
    guard !rewrites.isEmpty else {
      noOtherWays = true
      return
    }
    let others = rewrites.enumerated().map { index, rewrite in
      MessageWording(id: "wording-\(index)", author: .vocalis, text: rewrite.candidate.text)
    }
    wordings += others
    readImpressions(of: others)
  }

  private func readTone() {
    guard readsTone, let reader else { return }
    let lines = sentences
    let generation = generation
    run { [weak self, language] in
      let result = await reader.read(lines: lines, language: language)
      guard let self, self.generation == generation, self.readsTone else { return }
      guard result.hasEnoughWords, result != .unclear else { return }
      self.reading = result
      self.toneReason = result.toneLineIndex.flatMap {
        lines.indices.contains($0) ? lines[$0] : nil
      }
    }
  }

  private func readImpressions(of others: [MessageWording]) {
    guard readsImpressions, let reader else { return }
    let lines = sentences
    let generation = replyGeneration
    run { [weak self, language] in
      for wording in others {
        let impression = await reader.impression(of: wording.text, after: lines, language: language)
        guard let self, self.replyGeneration == generation, self.readsImpressions else { return }
        if let index = self.wordings.firstIndex(where: { $0.id == wording.id }) {
          self.wordings[index].impression = impression
        }
      }
    }
  }

  @discardableResult
  private func run(_ work: @escaping @MainActor () async -> Void) -> Task<Void, Never> {
    let task = Task { await work() }
    tasks.append(task)
    return task
  }
}
