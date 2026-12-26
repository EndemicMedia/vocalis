import VocalisContracts
import XCTest

@testable import Vocalis

/// P2-9: the store opens in a second phase, and both phases are measured.
@MainActor
final class LaunchHostedTests: XCTestCase {
  func testLaunchMetricRecordsBothPhasesAroundTheStoreOpening() async {
    var events: [String] = []
    var times: [Int64] = []
    var clock = LaunchClock()
    clock.log = { event, milliseconds in
      events.append(event)
      times.append(milliseconds)
    }

    await clock.measureStoreOpening { events.append("open") }

    XCTAssertEqual(events, ["launch.firstFrame", "open", "launch.storeReady"])
    XCTAssertEqual(times, times.sorted())
  }

  func testPreparedStoreIsOpen() async {
    await LiveLocalData.prepare()

    XCTAssertNil(LiveLocalData.openFailure)
    XCTAssertNotNil(LiveLocalData.repository)
  }
}
