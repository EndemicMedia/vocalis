import SwiftUI
import Testing
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures

@Suite("Placeholder screens")
@MainActor
struct PlaceholderScreenTests {
  nonisolated static let locales = ["en", "pt-BR"]

  nonisolated static let combinations: [(String, AppDestination)] = locales.flatMap { locale in
    AppDestination.allCases.map { (locale, $0) }
  }

  @Test(arguments: combinations)
  func contentComesFromShellStrings(locale: String, destination: AppDestination) {
    let strings = ShellStrings(localeIdentifier: locale)
    let content = PlaceholderContent(destination: destination, strings: strings)
    #expect(content.destination == destination)
    #expect(content.title == strings.screenTitle(for: destination))
    #expect(content.body == strings.placeholderBody(for: destination))
    #expect(content.comingSoon == strings.string(ShellStringKey.comingSoon))
  }

  @Test(arguments: combinations)
  func textIsNeverEmptyOrARawKey(locale: String, destination: AppDestination) {
    let content = PlaceholderContent(
      destination: destination, strings: ShellStrings(localeIdentifier: locale))
    for text in [content.title, content.body, content.comingSoon] {
      #expect(!text.isEmpty)
      #expect(!text.hasPrefix("shell."))
    }
  }

  @Test(arguments: locales)
  func everyDestinationIsDistinct(locale: String) {
    let strings = ShellStrings(localeIdentifier: locale)
    let contents = AppDestination.allCases.map {
      PlaceholderContent(destination: $0, strings: strings)
    }
    #expect(Set(contents.map(\.title)).count == contents.count)
    #expect(Set(contents.map(\.body)).count == contents.count)
    #expect(Set(contents.map(\.systemImage)).count == contents.count)
    #expect(Set(contents.map(\.bodyIdentifier)).count == contents.count)
  }

  @Test func portugueseDiffersFromEnglish() {
    for destination in AppDestination.allCases {
      let english = PlaceholderContent(
        destination: destination, strings: ShellStrings(localeIdentifier: "en"))
      let portuguese = PlaceholderContent(
        destination: destination, strings: ShellStrings(localeIdentifier: "pt-BR"))
      #expect(english.body != portuguese.body)
      #expect(english.comingSoon != portuguese.comingSoon)
    }
  }

  @Test func titleMatchesTheTabNavigationItem() {
    for destination in AppDestination.allCases {
      let item = ShellNavigationItem(destination: destination)
      let content = PlaceholderContent(destination: destination)
      #expect(content.title == item.screenTitle)
      #expect(content.systemImage == item.systemImage)
    }
  }

  @Test func contentIdentifiersAreStable() {
    #expect(
      AppDestination.allCases.map { PlaceholderContent(destination: $0).bodyIdentifier } == [
        "placeholder-communicate-body", "placeholder-phrases-body", "placeholder-history-body",
        "placeholder-personalize-body", "placeholder-settings-body",
      ])
    #expect(
      PlaceholderContent(destination: .communicate).comingSoonIdentifier
        == "placeholder-coming-soon")
  }

  @Test func contentIdentifiersDoNotCollideWithShellIdentifiers() {
    let shell = AppDestination.allCases.flatMap {
      [ShellAccessibilityID.tab($0), ShellAccessibilityID.screen($0)]
    }
    let content =
      AppDestination.allCases.map { PlaceholderContent(destination: $0).bodyIdentifier }
      + [ShellAccessibilityID.placeholderComingSoon]
    #expect(Set(shell).isDisjoint(with: content))
  }

  @Test(arguments: AppDestination.allCases)
  func rootViewBuildsAndRendersVisibleContent(destination: AppDestination) {
    let view = NavigationStack { DestinationRootView(destination: destination) }
      .frame(width: 600, height: 800)
    let renderer = ImageRenderer(content: view)
    #expect(renderer.cgImage != nil)
  }

  @Test(arguments: AppDestination.allCases)
  func accessoryAndIdentifierVariantsBuild(destination: AppDestination) {
    _ = DestinationRootView(
      destination: destination, screenIdentifier: ShellAccessibilityID.screen(destination)
    ) {
      Text(verbatim: "extra")
    }
    _ = DestinationRootView(
      destination: destination, strings: ShellStrings(localeIdentifier: "pt-BR"))
  }

  @Test func featureViewsBuild() {
    _ = CommunicatePlaceholderView()
    _ = PhrasesPlaceholderView()
    _ = HistoryPlaceholderView()
    _ = PersonalizePlaceholderView()
    _ = SettingsPlaceholderView()
  }
}
