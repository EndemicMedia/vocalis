import Testing
import VocalisContracts
import VocalisDesignSystem

@Suite("ShellAccessibilityID")
struct ShellAccessibilityIDTests {
  @Test(arguments: AppDestination.allCases)
  func identifiersUseFrozenRawValues(destination: AppDestination) {
    #expect(ShellAccessibilityID.tab(destination) == "tab-\(destination.rawValue)")
    #expect(ShellAccessibilityID.screen(destination) == "screen-\(destination.rawValue)")
  }

  @Test func prefixesAreStable() {
    #expect(ShellAccessibilityID.tabPrefix == "tab-")
    #expect(ShellAccessibilityID.screenPrefix == "screen-")
  }

  @Test func identifiersAreUniqueAcrossTabsAndScreens() {
    let all = AppDestination.allCases.flatMap {
      [ShellAccessibilityID.tab($0), ShellAccessibilityID.screen($0)]
    }
    #expect(Set(all).count == all.count)
  }
}

@Suite("Sidebar width token")
struct SidebarWidthTokenTests {
  @Test func widthsAreOrderedAndLeaveRoomForContent() {
    #expect(VocalisSidebarWidth.minimum <= VocalisSidebarWidth.ideal)
    #expect(VocalisSidebarWidth.ideal <= VocalisSidebarWidth.maximum)
    #expect(VocalisSidebarWidth.maximum <= 520)
  }
}
