import Foundation

/// One repository text file loaded for a static audit.
struct AuditedSource {
  /// Repository-relative path, with `/` separators.
  let path: String

  /// Full file content.
  let text: String
}

/// One `Log.<category>.<level>("...")` call found in source.
struct LogCall {
  let category: String
  let level: String
  let text: String
}

/// Static source scanner shared by the V2-T07 privacy guardrail tests.
///
/// It reads the repository from this test file's location, so it works from
/// any checkout and never needs a bundled fixture. It skips test code: only
/// `ios/Vocalis` and `VocalisKit/Sources` are audited.
enum SourceAudit {
  /// Repository root, six directories above this file.
  static let repositoryRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()  // VocalisSecurityTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // VocalisKit
    .deletingLastPathComponent()  // Packages
    .deletingLastPathComponent()  // ios
    .deletingLastPathComponent()  // repo root

  /// Calls that bypass or duplicate the content-free `Log` facade.
  static let forbiddenLoggingCalls = ["print", "debugPrint", "dump", "NSLog", "os_log"]

  /// Network APIs no app or package source may use in V2 (NFR-020, NFR-030).
  static let forbiddenNetworkTokens = [
    "URLSession",
    "URLRequest",
    "NSURLConnection",
    "NWConnection",
    "NWPathMonitor",
    "import Network",
    "CFNetwork",
    "WKWebView",
  ]

  /// Info.plist keys that would weaken or imply network access.
  static let forbiddenInfoPlistTokens = [
    "NSAppTransportSecurity",
    "NSAllowsArbitraryLoads",
    "NSLocalNetworkUsageDescription",
    "NSBonjourServices",
  ]

  /// Entitlement keys that would allow outbound traffic or push.
  static let forbiddenEntitlementTokens = [
    "com.apple.developer.networking",
    "com.apple.security.network",
    "aps-environment",
  ]

  /// Substrings that suggest user content in a log interpolation.
  static let forbiddenContentTokens = [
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
  ]

  /// Swift files under the repository-relative `relativeDirectories`,
  /// sorted by path.
  static func swiftSources(in relativeDirectories: [String]) throws -> [AuditedSource] {
    try textFiles(withExtension: "swift", in: relativeDirectories)
  }

  /// Text files with `pathExtension` under `relativeDirectories`, sorted by
  /// path.
  static func textFiles(
    withExtension pathExtension: String,
    in relativeDirectories: [String]
  ) throws -> [AuditedSource] {
    let fileManager = FileManager.default
    var sources: [AuditedSource] = []
    for relativeDirectory in relativeDirectories {
      let directory = repositoryRoot.appending(
        path: relativeDirectory,
        directoryHint: .isDirectory
      )
      guard
        let enumerator = fileManager.enumerator(
          at: directory,
          includingPropertiesForKeys: [.isRegularFileKey]
        )
      else {
        continue
      }
      for case let url as URL in enumerator where url.pathExtension == pathExtension {
        let values = try url.resourceValues(forKeys: [.isRegularFileKey])
        guard values.isRegularFile == true else {
          continue
        }
        let relativePath = url.path.replacingOccurrences(
          of: repositoryRoot.path + "/",
          with: ""
        )
        sources.append(
          AuditedSource(
            path: relativePath,
            text: try String(contentsOf: url, encoding: .utf8)
          )
        )
      }
    }
    return sources.sorted { $0.path < $1.path }
  }

  /// Whether `text` calls `name(...)`, ignoring matches inside a longer
  /// identifier (so `print` does not match `debugPrint` twice).
  static func containsCall(_ name: String, in text: String) -> Bool {
    let characters = Array(text)
    let needle = Array(name)
    guard !needle.isEmpty, characters.count >= needle.count else {
      return false
    }
    for start in 0...(characters.count - needle.count) {
      guard Array(characters[start..<(start + needle.count)]) == needle else {
        continue
      }
      if start > 0 && isIdentifierCharacter(characters[start - 1]) {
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

  /// Every `Log.<category>.<level>(...)` call in `text`.
  static func logCalls(in text: String) -> [LogCall] {
    let characters = Array(text)
    var calls: [LogCall] = []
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
      if index > 0 && isIdentifierCharacter(characters[index - 1]) {
        index += 1
        continue
      }
      var cursor = index + 4
      let category = identifier(in: characters, from: cursor)
      cursor = category.end
      guard
        !category.value.isEmpty,
        cursor < characters.count,
        characters[cursor] == "."
      else {
        index += 1
        continue
      }
      cursor += 1
      let level = identifier(in: characters, from: cursor)
      cursor = level.end
      while cursor < characters.count && characters[cursor].isWhitespace {
        cursor += 1
      }
      guard
        !level.value.isEmpty,
        cursor < characters.count,
        characters[cursor] == "(",
        let end = matchingParen(in: characters, from: cursor)
      else {
        index += 1
        continue
      }
      calls.append(
        LogCall(
          category: category.value,
          level: level.value,
          text: String(characters[index...end])
        )
      )
      index = end + 1
    }
    return calls
  }

  /// Every string interpolation `\(...)` in `text`, with its source content.
  static func interpolations(in text: String) -> [String] {
    let characters = Array(text)
    var results: [String] = []
    var index = 0
    var inString = false
    var escaped = false
    while index < characters.count {
      let character = characters[index]
      if inString {
        if escaped {
          if character == "(",
            let end = matchingInterpolationParen(in: characters, from: index)
          {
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

  /// Whether a `Log` call's argument is exactly one string literal (with
  /// optional interpolations), never a variable, concatenation or other
  /// expression that could carry content unchecked.
  static func isSingleStringLiteralArgument(_ call: String) -> Bool {
    let characters = Array(call)
    guard let open = characters.firstIndex(of: "(") else {
      return false
    }
    var index = open + 1
    while index < characters.count && characters[index].isWhitespace {
      index += 1
    }
    guard index < characters.count, characters[index] == "\"" else {
      return false
    }
    var inString = true
    var escaped = false
    index += 1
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
      } else if character == ")" {
        return characters[(index + 1)...].allSatisfy(\.isWhitespace)
      } else if !character.isWhitespace {
        return false
      }
      index += 1
    }
    return false
  }

  /// Names of `static let <name> = logger(...)` declarations.
  static func declaredLogCategories(in text: String) -> Set<String> {
    var names: Set<String> = []
    for line in text.split(separator: "\n") {
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      guard trimmed.hasPrefix("static let "), trimmed.contains("= logger(.") else {
        continue
      }
      let name = trimmed.dropFirst("static let ".count).prefix { $0 != " " }
      names.insert(String(name))
    }
    return names
  }

  // MARK: - Character scanning

  private static func isIdentifierCharacter(_ character: Character) -> Bool {
    character.isLetter || character.isNumber || character == "_"
  }

  private static func identifier(
    in characters: [Character],
    from start: Int
  ) -> (value: String, end: Int) {
    var end = start
    while end < characters.count && isIdentifierCharacter(characters[end]) {
      end += 1
    }
    return (String(characters[start..<end]), end)
  }

  /// Index of the `)` matching the `(` at `openIndex`, skipping string
  /// literals.
  private static func matchingParen(
    in characters: [Character],
    from openIndex: Int
  ) -> Int? {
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

  /// Index of the `)` matching an interpolation's `(` at `openIndex`.
  private static func matchingInterpolationParen(
    in characters: [Character],
    from openIndex: Int
  ) -> Int? {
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
}
