import Foundation
import Testing

/// Static audit that `VocalisAI` has no network inference path.
@Suite("VocalisAI offline audit")
struct VocalisAINetworkAuditTests {
  /// One Swift file under `Sources/VocalisAI`.
  private struct SourceFile {
    let name: String
    let text: String
  }

  /// `Sources/VocalisAI`, derived from this test file's location.
  private static let sourceDirectory = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Sources/VocalisAI", directoryHint: .isDirectory)

  /// APIs that would open a network path in app code (NFR-020, NFR-030).
  private static let forbiddenTokens = [
    "URLSession",
    "URLRequest",
    "NSURLConnection",
    "NWConnection",
    "NWPathMonitor",
    "import Network",
    "CFNetwork",
    "WKWebView",
    "http://",
    "https://",
  ]

  /// Files that must stay runtime-neutral: the seam, the adapter and the
  /// in-process stub. A future real runtime lives in its own file.
  private static let runtimeNeutralFiles = [
    "DeterministicStubRuntime.swift",
    "LocalLLMService.swift",
    "LocalModelRuntime.swift",
  ]

  /// Concrete inference frameworks the seam and adapter must not import.
  private static let forbiddenRuntimeImports = [
    "import MLX",
    "import CoreML",
    "import CoreML_LLM",
  ]

  @Test func adapterAndSeamImportNoConcreteRuntime() throws {
    let files = try Self.swiftSources().filter {
      Self.runtimeNeutralFiles.contains($0.name)
    }
    #expect(files.count == Self.runtimeNeutralFiles.count)
    for file in files {
      for token in Self.forbiddenRuntimeImports {
        #expect(!file.text.contains(token), "\(file.name) contains \(token)")
      }
    }
  }

  @Test func aiSourcesUseNoNetworkAPIs() throws {
    let files = try Self.swiftSources()
    let names = Set(files.map(\.name))
    #expect(
      names.isSuperset(
        of: ["LocalLLMService.swift", "LocalModelRuntime.swift", "DeterministicStubRuntime.swift"]))

    for file in files {
      for token in Self.forbiddenTokens {
        #expect(!file.text.contains(token), "\(file.name) contains \(token)")
      }
    }
  }

  /// Every `.swift` file under `Sources/VocalisAI`, sorted by name.
  private static func swiftSources() throws -> [SourceFile] {
    let fileManager = FileManager.default
    guard
      let enumerator = fileManager.enumerator(
        at: sourceDirectory,
        includingPropertiesForKeys: [.isRegularFileKey]
      )
    else {
      return []
    }
    var files: [SourceFile] = []
    for case let url as URL in enumerator where url.pathExtension == "swift" {
      let values = try url.resourceValues(forKeys: [.isRegularFileKey])
      guard values.isRegularFile == true else {
        continue
      }
      files.append(
        SourceFile(
          name: url.lastPathComponent,
          text: try String(contentsOf: url, encoding: .utf8)
        ))
    }
    return files.sorted { $0.name < $1.name }
  }
}
