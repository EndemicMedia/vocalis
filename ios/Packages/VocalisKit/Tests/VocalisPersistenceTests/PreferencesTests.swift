import Foundation
import Testing
import VocalisContracts

@testable import VocalisPersistence

@Suite("Preferences storage")
struct PreferencesTests {
  private func temporaryURL() -> URL {
    FileManager.default.temporaryDirectory
      .appending(path: "preferences-\(UUID().uuidString).json")
  }

  @Test func missingFileReadsAsDefaults() throws {
    #expect(try PreferencesFile(url: temporaryURL()).load() == StoredPreferences())
  }

  @Test func roundTrips() throws {
    let file = PreferencesFile(url: temporaryURL())
    defer { try? FileManager.default.removeItem(at: file.url) }
    var preferences = StoredPreferences()
    preferences.conversation.answeringStyle = .iSayIt
    preferences.firstRun = .finished
    try file.save(preferences)
    #expect(try file.load() == preferences)
  }

  @Test func damagedFileThrowsAndIsKept() throws {
    let file = PreferencesFile(url: temporaryURL())
    defer { try? FileManager.default.removeItem(at: file.url) }
    try Data("not json".utf8).write(to: file.url)
    #expect(throws: RepositoryError.storeCorrupted) { try file.load() }
    #expect(try Data(contentsOf: file.url) == Data("not json".utf8))
  }
}
