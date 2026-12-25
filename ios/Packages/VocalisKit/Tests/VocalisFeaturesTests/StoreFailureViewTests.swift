import Testing
import VocalisContracts

@testable import VocalisFeatures

@MainActor
@Suite("Store failure screen")
struct StoreFailureViewTests {
  @Test func resetIsNotOfferedForDataOfANewerVersion() throws {
    let newer = try #require(DataSchemaVersion(rawValue: 9))
    #expect(!StoreFailureView.offersReset(for: .schemaTooNew(stored: newer, supported: .initial)))
    #expect(StoreFailureView.offersReset(for: .storeCorrupted))
  }
}
