import Foundation
import Testing
import VocalisSecurity

@Suite("File protection")
struct FileProtectionTests {
  @Test func protectionClassesMapToFoundationTypes() {
    #expect(FileProtectionClass.complete.fileProtectionType == .complete)
    #expect(
      FileProtectionClass.completeUntilFirstUserAuthentication.fileProtectionType
        == .completeUntilFirstUserAuthentication
    )
    #expect(FileProtectionClass(.complete) == .complete)
    #expect(
      FileProtectionClass(.completeUntilFirstUserAuthentication)
        == .completeUntilFirstUserAuthentication
    )
    #expect(FileProtectionClass(.none) == nil)
    #expect(FileProtectionClass.allCases.count == 2)
    #expect(FileProtection.appData == .completeUntilFirstUserAuthentication)
  }

  @Test func applyingProtectionSetsTheAttribute() throws {
    for protectionClass in FileProtectionClass.allCases {
      let url = try makeTemporaryFile()
      defer { try? FileManager.default.removeItem(at: url) }

      let fileManager = fileManager(for: protectionClass)
      try FileProtection.apply(protectionClass, to: url, fileManager: fileManager)

      #expect(
        try FileProtection.protection(of: url, fileManager: fileManager) == protectionClass)
    }
  }

  @Test func writingDataSetsProtectionAsItCreatesTheFile() throws {
    let directory = try makeTemporaryDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appending(path: "SeedState.json", directoryHint: .notDirectory)

    let fileManager = fileManager(for: .complete)
    try FileProtection.write(
      Data("{}".utf8), to: url, protection: .complete, fileManager: fileManager)

    #expect(try FileProtection.protection(of: url, fileManager: fileManager) == .complete)
    #expect(try String(contentsOf: url, encoding: .utf8) == "{}")
  }

  @Test func creatingDirectorySetsProtection() throws {
    let parent = try makeTemporaryDirectory()
    defer { try? FileManager.default.removeItem(at: parent) }
    let directory = parent.appending(path: "Protected", directoryHint: .isDirectory)

    let fileManager = fileManager(for: .complete)
    try FileProtection.createDirectory(
      at: directory, protection: .complete, fileManager: fileManager)

    #expect(try FileProtection.protection(of: directory, fileManager: fileManager) == .complete)
    var isDirectory: ObjCBool = false
    #expect(FileManager.default.fileExists(atPath: directory.path, isDirectory: &isDirectory))
    #expect(isDirectory.boolValue)
  }

  @Test func applyingProtectionToAMissingItemThrows() {
    let url = FileManager.default.temporaryDirectory
      .appending(path: "missing-\(UUID().uuidString)", directoryHint: .notDirectory)

    #expect(throws: (any Error).self) {
      try FileProtection.apply(.complete, to: url)
    }
  }

  /// The real file system, except for `.complete` on macOS: the hosted CI
  /// runner rejects setting that class with `EINVAL`, while it stores
  /// `.completeUntilFirstUserAuthentication`, the class the app uses. There the
  /// test checks which class the facade asks the file system for.
  private func fileManager(for protectionClass: FileProtectionClass) -> FileManager {
    #if os(macOS)
      if protectionClass == .complete {
        return AttributeRecordingFileManager()
      }
    #endif
    return .default
  }

  private func makeTemporaryFile() throws -> URL {
    let url = FileManager.default.temporaryDirectory
      .appending(path: "vocalis-security-\(UUID().uuidString)", directoryHint: .notDirectory)
    try Data("x".utf8).write(to: url)
    return url
  }

  private func makeTemporaryDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory
      .appending(path: "vocalis-security-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
  }
}

/// Creates items for real and keeps the requested protection class in memory.
private final class AttributeRecordingFileManager: FileManager, @unchecked Sendable {
  private var protectionByPath: [String: FileProtectionType] = [:]

  override func setAttributes(
    _ attributes: [FileAttributeKey: Any], ofItemAtPath path: String
  ) throws {
    guard fileExists(atPath: path) else {
      throw CocoaError(.fileNoSuchFile)
    }
    protectionByPath[path] = attributes[.protectionKey] as? FileProtectionType
  }

  override func attributesOfItem(atPath path: String) throws -> [FileAttributeKey: Any] {
    var attributes = try super.attributesOfItem(atPath: path)
    attributes[.protectionKey] = protectionByPath[path]
    return attributes
  }

  override func createDirectory(
    at url: URL,
    withIntermediateDirectories createIntermediates: Bool,
    attributes: [FileAttributeKey: Any]? = nil
  ) throws {
    try super.createDirectory(
      at: url, withIntermediateDirectories: createIntermediates, attributes: nil)
    protectionByPath[url.path] = attributes?[.protectionKey] as? FileProtectionType
  }
}
