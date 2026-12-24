import Testing
import VocalisFeatures

@MainActor
@Suite("Screen awake controller")
struct ScreenAwakeControllerTests {
  private final class Flag {
    var value: Bool
    init(_ value: Bool) { self.value = value }
  }

  private func controller(_ flag: Flag) -> ScreenAwakeController {
    ScreenAwakeController(read: { flag.value }, write: { flag.value = $0 })
  }

  @Test func holdsTheScreenOnAndPutsTheSystemChoiceBack() {
    let flag = Flag(false)
    let awake = controller(flag)
    awake.keepAwake(true)
    #expect(flag.value)
    awake.keepAwake(false)
    #expect(!flag.value)
  }

  @Test func leavesItOnWhenSomethingElseHadItOn() {
    let flag = Flag(true)
    let awake = controller(flag)
    awake.keepAwake(true)
    awake.keepAwake(false)
    #expect(flag.value)
  }

  @Test func askingTwiceDoesNotLoseTheOriginalChoice() {
    let flag = Flag(false)
    let awake = controller(flag)
    awake.keepAwake(true)
    awake.keepAwake(true)
    awake.keepAwake(false)
    #expect(!flag.value)
  }

  @Test func releasingWithoutHoldingChangesNothing() {
    let flag = Flag(true)
    controller(flag).keepAwake(false)
    #expect(flag.value)
  }
}
