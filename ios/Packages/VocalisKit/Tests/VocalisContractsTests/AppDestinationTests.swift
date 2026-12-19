import Testing
import VocalisContracts

@Suite("AppDestination")
struct AppDestinationTests {
  @Test func casesAreFrozenInDisplayOrder() {
    #expect(
      AppDestination.allCases == [.communicate, .phrases, .history, .personalize, .settings]
    )
  }

  @Test func rawValuesAreStable() {
    #expect(
      AppDestination.allCases.map(\.rawValue) == [
        "communicate", "phrases", "history", "personalize", "settings",
      ]
    )
  }

  @Test(arguments: AppDestination.allCases)
  func rawValueRoundTrips(destination: AppDestination) {
    #expect(AppDestination(rawValue: destination.rawValue) == destination)
  }

  @Test(arguments: AppDestination.allCases)
  func idIsRawValue(destination: AppDestination) {
    #expect(destination.id == destination.rawValue)
  }

  @Test func idsAreUnique() {
    let ids = AppDestination.allCases.map(\.id)
    #expect(Set(ids).count == ids.count)
  }

  @Test(arguments: ["Communicate", "home", "phrase", "settings ", ""])
  func unknownRawValuesAreRejected(rawValue: String) {
    #expect(AppDestination(rawValue: rawValue) == nil)
  }

  @Test func homeIsCommunicate() {
    #expect(AppDestination.home == .communicate)
  }
}
