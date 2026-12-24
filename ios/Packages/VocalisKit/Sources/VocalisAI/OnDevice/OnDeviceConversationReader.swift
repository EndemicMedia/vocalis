import VocalisContracts

/// ``ConversationReader``, ``PartnerSummarizing`` and availability over the
/// on-device model. Failures of any kind, guardrail refusals included, are
/// "unclear" or `nil`.
public struct OnDeviceConversationReader: ConversationReader, PartnerSummarizing,
  OnDeviceModelAvailabilityProviding
{
  public var origin: ServiceOrigin { .live }

  private let generator: any OnDeviceTextGenerating
  private let timeout: Duration

  public init(generator: any OnDeviceTextGenerating, timeout: Duration = .seconds(8)) {
    self.generator = generator
    self.timeout = timeout
  }

  public func availability(for language: LanguageTag) async -> OnDeviceModelAvailability {
    generator.availability(for: language)
  }

  public func read(lines: [String], language: LanguageTag) async -> ConversationReading {
    let window = OnDevicePrompts.window(lines)
    guard OnDevicePrompts.hasEnoughWords(window) else {
      return ConversationReading(hasEnoughWords: false)
    }
    let output = await ask(
      OnDevicePrompts.readingInstructions,
      OnDevicePrompts.languageLine(language) + "\n" + OnDevicePrompts.numbered(window),
      tokens: 80, language: language)
    return output.map { OnDevicePrompts.reading(from: $0, window: window) } ?? .unclear
  }

  public func impression(of reply: String, after lines: [String], language: LanguageTag) async
    -> ReplyImpression?
  {
    let replyWindow = OnDevicePrompts.window([reply])
    guard let text = replyWindow.first?.text else { return nil }
    let prompt = [
      OnDevicePrompts.languageLine(language),
      OnDevicePrompts.numbered(OnDevicePrompts.window(lines)),
      "REPLY",
      text,
    ].joined(separator: "\n")
    let output = await ask(
      OnDevicePrompts.impressionInstructions, prompt, tokens: 40, language: language)
    return output.flatMap(OnDevicePrompts.impression(from:))
  }

  public func summarize(newLines: [String], previous: String?, language: LanguageTag) async
    -> String?
  {
    // Every new line counts here, not only the last few: keep the most recent
    // that fit the model.
    var lines: [String] = []
    var room = 4_000
    for line in newLines.reversed() {
      let text = String(line.prefix(OnDevicePrompts.maximumLineCharacters))
      guard text.count <= room else { break }
      room -= text.count
      lines.insert(text, at: 0)
    }
    guard !lines.isEmpty else { return nil }
    var parts = [OnDevicePrompts.languageLine(language), "Write the summary in that language."]
    if let previous {
      parts += ["SUMMARY SO FAR", previous]
    }
    parts += ["NEW LINES"] + lines
    let output = await ask(
      OnDevicePrompts.summaryInstructions, parts.joined(separator: "\n"), tokens: 300,
      language: language)
    return output.flatMap(OnDevicePrompts.summary(from:))
  }

  private func ask(
    _ instructions: String, _ prompt: String, tokens: Int, language: LanguageTag
  ) async -> String? {
    guard generator.availability(for: language).isAvailable else { return nil }
    let request = OnDeviceTextRequest(
      instructions: instructions, prompt: prompt, maximumTokens: tokens, temperature: 0)
    return try? await generator.generate(request, timeout: timeout)
  }
}
