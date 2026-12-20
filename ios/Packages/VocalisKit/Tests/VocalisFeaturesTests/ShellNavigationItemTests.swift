import SwiftUI
import Testing
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport

@Suite("ShellNavigationItem")
@MainActor
struct ShellNavigationItemTests {
  nonisolated static let locales = ["en", "pt-BR"]

  @Test func itemsFollowDestinationOrder() {
    let items = ShellNavigationItem.items(for: AppDestination.allCases)
    #expect(
      items.map(\.destination) == [.communicate, .phrases, .history, .personalize, .settings])
  }

  @Test func itemsKeepTheOrderOfTheShellDestinations() {
    let items = ShellNavigationItem.items(for: [.settings, .communicate])
    #expect(items.map(\.destination) == [.settings, .communicate])
  }

  @Test(arguments: AppDestination.allCases)
  func identifiersAreStableAndDocumented(destination: AppDestination) {
    let item = ShellNavigationItem(destination: destination)
    #expect(item.tabIdentifier == "tab-\(destination.rawValue)")
    #expect(item.screenIdentifier == "screen-\(destination.rawValue)")
    #expect(item.id == destination.rawValue)
  }

  @Test func documentedIdentifierValues() {
    let items = ShellNavigationItem.items(for: AppDestination.allCases)
    #expect(
      items.map(\.tabIdentifier) == [
        "tab-communicate", "tab-phrases", "tab-history", "tab-personalize", "tab-settings",
      ])
    #expect(
      items.map(\.screenIdentifier) == [
        "screen-communicate", "screen-phrases", "screen-history", "screen-personalize",
        "screen-settings",
      ])
  }

  @Test func identifiersAreUnique() {
    let items = ShellNavigationItem.items(for: AppDestination.allCases)
    let identifiers = items.flatMap { [$0.tabIdentifier, $0.screenIdentifier] }
    #expect(Set(identifiers).count == identifiers.count)
  }

  @Test(arguments: locales, AppDestination.allCases)
  func textComesFromShellStrings(locale: String, destination: AppDestination) {
    let strings = ShellStrings(localeIdentifier: locale)
    let item = ShellNavigationItem(destination: destination, strings: strings)
    #expect(item.title == strings.tabTitle(for: destination))
    #expect(item.hint == strings.tabHint(for: destination))
    #expect(item.screenTitle == strings.screenTitle(for: destination))
    #expect(!item.title.isEmpty)
    #expect(!item.hint.isEmpty)
    #expect(!item.title.hasPrefix("shell."), "missing translation: \(item.title)")
    #expect(!item.hint.hasPrefix("shell."), "missing translation: \(item.hint)")
  }

  @Test(arguments: locales)
  func everyItemHasDistinctTitleAndHint(locale: String) {
    let items = ShellNavigationItem.items(
      for: AppDestination.allCases, strings: ShellStrings(localeIdentifier: locale))
    #expect(Set(items.map(\.title)).count == items.count)
    #expect(Set(items.map(\.hint)).count == items.count)
  }

  @Test func everyDestinationHasAUniqueSymbol() {
    let symbols = AppDestination.allCases.map(ShellNavigationItem.systemImage(for:))
    #expect(symbols.allSatisfy { !$0.isEmpty })
    #expect(Set(symbols).count == symbols.count)
  }

  @Test func viewBuildsFromFakeShellAndEveryDestinationIsReachable() {
    let shell = FakeShellViewModel()
    let view = ShellNavigationView(shell: shell) { destination in
      Text(verbatim: destination.rawValue)
    }
    _ = view.body
    #expect(shell.selectedDestination == .home)
    for destination in shell.destinations {
      shell.select(destination)
      #expect(shell.selectedDestination == destination)
    }
    shell.goHome()
    #expect(shell.selectedDestination == .communicate)
  }
}
