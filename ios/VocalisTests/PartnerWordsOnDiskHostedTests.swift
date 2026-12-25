import VocalisContracts
import VocalisConversation
import VocalisPersistence
import VocalisTestSupport
import XCTest

/// P4-2: after a conversation over the real store, no file of the app holds a
/// word the other people said.
@MainActor
final class PartnerWordsOnDiskHostedTests: XCTestCase {
  private static let partnerLines = [
    "Zebra-marker one.", "Walrus-marker two.", "Lemur-marker three.", "Otter-marker four?",
  ]
  private static let markers = ["Zebra-marker", "Walrus-marker", "Lemur-marker", "Otter-marker"]
  private static let ownSentence = "Heron-marker is my answer."

  private var directory = URL.temporaryDirectory

  override func setUp() async throws {
    directory = URL.temporaryDirectory.appending(
      path: "vocalis-partner-\(UUID().uuidString)", directoryHint: .isDirectory)
  }

  override func tearDown() async throws {
    try? FileManager.default.removeItem(at: directory)
  }

  func testNoPartnerWordReachesDisk() async throws {
    let repository = SwiftDataRepository(
      container: try PersistenceStoreFactory.makeContainer(
        storeURL: LocalDataFiles.storeURL(in: directory)))
    let store = makeStore(over: repository)

    store.activate()
    store.start()
    try await waitUntilHeard(store)
    store.quickReply(Self.ownSentence, kind: .aside)
    await store.settle()
    store.send(.askEnd)
    store.confirmEnd()
    await store.settle()

    // The store was written, so a partner word would have had its chance.
    let conversations = try await repository.conversations()
    XCTAssertEqual(conversations.count, 1)
    XCTAssertNotNil(conversations.first?.summary, "End stores a summary")
    XCTAssertFalse(try filesContaining("Heron-marker").isEmpty, "The scan finds stored text")
    for marker in Self.markers {
      XCTAssertEqual(try filesContaining(marker), [], "\(marker) is on disk")
    }
  }

  private func makeStore(over repository: SwiftDataRepository) -> TalkStore {
    TalkStore(
      settings: ConversationSettings(answeringStyle: .vocalisSpeaks, readingLevel: .standard),
      dependencies: TalkDependencies(
        rephraser: FixedTalkRephraser(),
        tts: FakeTTSService(),
        speechInput: FakeSpeechInput(heardWhenListeningStarts: Self.partnerLines),
        reader: FakeConversationReader(),
        summarizer: FakePartnerSummarizer(),
        saving: repository,
        conversations: repository))
  }

  private func waitUntilHeard(_ store: TalkStore) async throws {
    for _ in 0..<500 where heardCount(store) < Self.partnerLines.count {
      try await Task.sleep(for: .milliseconds(10))
    }
    XCTAssertEqual(heardCount(store), Self.partnerLines.count, "The partner was not heard")
    await store.settle()
  }

  private func heardCount(_ store: TalkStore) -> Int {
    store.lines.filter { $0.speaker == .them }.count
  }

  /// Every file of the app's container, which includes the store's directory.
  private func filesContaining(_ text: String) throws -> [String] {
    let home = URL(filePath: NSHomeDirectory(), directoryHint: .isDirectory)
    let needle = Data(text.utf8)
    let files = FileManager.default.enumerator(
      at: home, includingPropertiesForKeys: [.isRegularFileKey])
    var found: [String] = []
    while let url = files?.nextObject() as? URL {
      guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true,
        let data = try? Data(contentsOf: url), data.range(of: needle) != nil
      else { continue }
      found.append(url.lastPathComponent)
    }
    return found
  }
}
