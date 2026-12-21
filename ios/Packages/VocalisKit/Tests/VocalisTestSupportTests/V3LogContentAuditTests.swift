import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

@Suite("V3 log-content audit (V3-T11)")
struct V3LogContentAuditTests {
  static let repositoryRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()  // VocalisTestSupportTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // VocalisKit
    .deletingLastPathComponent()  // Packages
    .deletingLastPathComponent()  // ios
    .deletingLastPathComponent()  // repo root

  private static let v3SupportSources = [
    "ios/Packages/VocalisKit/Sources/VocalisTestSupport/V3TTSFlowHarness.swift",
    "ios/Packages/VocalisKit/Sources/VocalisTestSupport/UITestTTSConfiguration.swift",
  ]

  private static let forbiddenLoggingCalls = ["print", "debugPrint", "dump", "NSLog", "os_log"]

  @Test func v3SupportFlowSourcesNeverLogUtteranceContent() throws {
    let root = Self.repositoryRoot
    for path in Self.v3SupportSources {
      let url = root.appending(path: path)
      let text = try String(contentsOf: url, encoding: .utf8)
      for call in Self.forbiddenLoggingCalls {
        #expect(!containsLogCall(call, in: text), "\(path) calls \(call)")
      }
      #expect(!text.contains("Logger("), "\(path) constructs a Logger")
      #expect(!text.contains("Log."), "\(path) writes to the app log")
      for marker in [
        TTSFixtures.englishPhrase,
        TTSFixtures.portuguesePhrase,
      ] {
        #expect(!text.contains(marker), "\(path) embeds utterance fixture text")
      }
    }
  }

  @Test func ttsErrorsAreContentFreeAcrossAllCases() {
    let errors: [TTSError] = [
      .emptyText,
      .textTooLong(limit: ContentLimits.maximumTextLength),
      .invalidRate,
      .invalidPitch,
      .nothingToReplay,
      .voiceUnavailable,
      .synthesisFailed,
      .audioUnavailable,
    ]
    let expectedCodes = [
      "empty-text",
      "text-too-long",
      "invalid-rate",
      "invalid-pitch",
      "nothing-to-replay",
      "voice-unavailable",
      "synthesis-failed",
      "audio-unavailable",
    ]
    #expect(errors.map(\.code) == expectedCodes)
    for error in errors {
      let description = String(describing: error)
      let reflection = String(reflecting: error)
      for marker in [
        TTSFixtures.englishPhrase,
        TTSFixtures.portuguesePhrase,
        "Hello",
        "Olá",
      ] {
        #expect(!description.contains(marker), "\(error) leaks \(marker)")
        #expect(!reflection.contains(marker), "\(error) leaks \(marker)")
      }
      #expect(!error.code.contains(" "))
      #expect(!error.code.contains(TTSFixtures.englishPhrase))
    }
  }

  @Test func flowFailureOutcomeDoesNotCarryUtteranceText() async {
    let stack = V3FlowStack()
    await stack.service.enqueueSpeakFailure(.audioUnavailable)

    let outcome = await stack.harness.speakPhrase(
      text: TTSFixtures.portuguesePhrase,
      language: .brazilianPortuguese
    )

    let description = String(describing: outcome)
    #expect(!description.contains(TTSFixtures.portuguesePhrase))
    #expect(!description.contains("Olá"))
    #expect(await stack.harness.displayedText == TTSFixtures.portuguesePhrase)
    #expect(await stack.harness.failure == .audioUnavailable)
  }

  @Test func productionSourcesKeepLogCallsFreeOfContentInterpolations() throws {
    let root = Self.repositoryRoot
    let directories = ["ios/Vocalis", "ios/Packages/VocalisKit/Sources"]
    var callCount = 0
    for directory in directories {
      let url = root.appending(path: directory, directoryHint: .isDirectory)
      guard
        let enumerator = FileManager.default.enumerator(
          at: url,
          includingPropertiesForKeys: [.isRegularFileKey]
        )
      else {
        continue
      }
      while let file = enumerator.nextObject() as? URL {
        guard file.pathExtension == "swift" else {
          continue
        }
        guard
          let values = try? file.resourceValues(forKeys: [.isRegularFileKey]),
          values.isRegularFile == true
        else {
          continue
        }
        let text = try String(contentsOf: file, encoding: .utf8)
        for call in logCalls(in: text) {
          callCount += 1
          for interpolation in interpolations(in: call) {
            let expression =
              interpolation.split(separator: ",").first.map(String.init) ?? interpolation
            for token in forbiddenContentTokens {
              #expect(
                !expression.lowercased().contains(token),
                "\(file.path) logs possible content '\(token)': \(interpolation)"
              )
            }
          }
        }
      }
    }
    #expect(callCount > 0)
  }
}

private let forbiddenContentTokens = [
  "text",
  "phrase",
  "transcript",
  "content",
  "profile",
  "displayname",
  "query",
  "utterance",
  "draft",
  "error",
  "description",
  "audio",
  "candidate",
  "vocabulary",
  "context",
  "filename",
  "selected",
]

private func logCalls(in text: String) -> [String] {
  let characters = Array(text)
  var calls: [String] = []
  var index = 0
  while index + 4 <= characters.count {
    guard
      characters[index] == "L",
      characters[index + 1] == "o",
      characters[index + 2] == "g",
      characters[index + 3] == "."
    else {
      index += 1
      continue
    }
    if index > 0 && isLogIdentifierCharacter(characters[index - 1]) {
      index += 1
      continue
    }
    var cursor = index + 4
    while cursor < characters.count && isLogIdentifierCharacter(characters[cursor]) {
      cursor += 1
    }
    let hasCategory = cursor > index + 4
    guard hasCategory, cursor < characters.count, characters[cursor] == "." else {
      index += 1
      continue
    }
    cursor += 1
    let levelStart = cursor
    while cursor < characters.count && isLogIdentifierCharacter(characters[cursor]) {
      cursor += 1
    }
    guard cursor > levelStart else {
      index += 1
      continue
    }
    while cursor < characters.count && characters[cursor].isWhitespace {
      cursor += 1
    }
    guard cursor < characters.count, characters[cursor] == "(",
      let end = matchingLogParen(in: characters, from: cursor)
    else {
      index += 1
      continue
    }
    calls.append(String(characters[index...end]))
    index = end + 1
  }
  return calls
}

private func interpolations(in call: String) -> [String] {
  let characters = Array(call)
  var results: [String] = []
  var index = 0
  var inString = false
  var escaped = false
  while index < characters.count {
    let character = characters[index]
    if inString {
      if escaped {
        if character == "(", let end = matchingLogParen(in: characters, from: index) {
          results.append(String(characters[(index + 1)..<end]))
          index = end
        }
        escaped = false
      } else if character == "\\" {
        escaped = true
      } else if character == "\"" {
        inString = false
      }
    } else if character == "\"" {
      inString = true
    }
    index += 1
  }
  return results
}

private func matchingLogParen(in characters: [Character], from openIndex: Int) -> Int? {
  var depth = 0
  var index = openIndex
  var inString = false
  var escaped = false
  while index < characters.count {
    let character = characters[index]
    if inString {
      if escaped {
        escaped = false
      } else if character == "\\" {
        escaped = true
      } else if character == "\"" {
        inString = false
      }
    } else if character == "\"" {
      inString = true
    } else if character == "(" {
      depth += 1
    } else if character == ")" {
      depth -= 1
      if depth == 0 {
        return index
      }
    }
    index += 1
  }
  return nil
}

private func containsLogCall(_ name: String, in text: String) -> Bool {
  let characters = Array(text)
  let needle = Array(name)
  guard !needle.isEmpty, characters.count >= needle.count else {
    return false
  }
  for start in 0...(characters.count - needle.count) {
    guard Array(characters[start..<(start + needle.count)]) == needle else {
      continue
    }
    if start > 0 && isLogIdentifierCharacter(characters[start - 1]) {
      continue
    }
    var cursor = start + needle.count
    while cursor < characters.count && characters[cursor].isWhitespace {
      cursor += 1
    }
    if cursor < characters.count && characters[cursor] == "(" {
      return true
    }
  }
  return false
}

private func isLogIdentifierCharacter(_ character: Character) -> Bool {
  character.isLetter || character.isNumber || character == "_"
}
