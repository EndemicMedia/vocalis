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

      try FileProtection.apply(protectionClass, to: url)

      #expect(try FileProtection.protection(of: url) == protectionClass)
    }
  }

  @Test func writingDataSetsProtectionAsItCreatesTheFile() throws {
    let directory = try makeTemporaryDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appending(path: "SeedState.json", directoryHint: .notDirectory)

    try FileProtection.write(Data("{}".utf8), to: url, protection: .complete)

    #expect(try FileProtection.protection(of: url) == .complete)
    #expect(try String(contentsOf: url, encoding: .utf8) == "{}")
  }

  @Test func creatingDirectorySetsProtection() throws {
    let parent = try makeTemporaryDirectory()
    defer { try? FileManager.default.removeItem(at: parent) }
    let directory = parent.appending(path: "Protected", directoryHint: .isDirectory)

    try FileProtection.createDirectory(at: directory, protection: .complete)

    #expect(try FileProtection.protection(of: directory) == .complete)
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
