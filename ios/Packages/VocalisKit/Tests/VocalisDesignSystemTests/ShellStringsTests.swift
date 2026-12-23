import Foundation
import Testing
import VocalisContracts
import VocalisDesignSystem

@Suite("ShellStrings")
struct ShellStringsTests {
  static let requiredLocales = ["en", "pt-BR"]

  static let shippedLocales: [String] = ShellStrings.resourceBundle.localizations
    .filter { $0 != "Base" }
    .sorted()

  private func table(for locale: String) throws -> [String: String] {
    let path = try #require(
      ShellStrings.resourceBundle.path(
        forResource: ShellStrings.tableName, ofType: "strings", inDirectory: nil,
        forLocalization: locale))
    let dictionary = try #require(NSDictionary(contentsOfFile: path) as? [String: String])
    return dictionary
  }

  @Test func bundleDeclaresShippedLocales() {
    // Language tags are case-insensitive (BCP 47), and `swift build` writes
    // `pt-br.lproj` into the resource bundle where Xcode keeps `pt-BR.lproj`.
    let localizations = Set(Self.shippedLocales.map { $0.lowercased() })
    for locale in Self.requiredLocales {
      #expect(localizations.contains(locale.lowercased()), "missing locale \(locale)")
    }
  }

  @Test(arguments: shippedLocales)
  func everyShellKeyResolvesInLocale(locale: String) throws {
    let strings = ShellStrings(localeIdentifier: locale)
    let values = try table(for: locale)
    for key in ShellStringKey.all {
      let text = try #require(values[key], "\(locale) lacks \(key)")
      #expect(!text.isEmpty, "\(locale) has empty \(key)")
      #expect(strings.hasTranslation(for: key), "\(locale) does not resolve \(key)")
      #expect(strings.string(key) == text)
    }
  }

  @Test func shellKeysAreUnique() {
    #expect(Set(ShellStringKey.all).count == ShellStringKey.all.count)
  }

  @Test(arguments: shippedLocales)
  func localeTablesHaveNoUnusedKeys(locale: String) throws {
    let values = try table(for: locale)
    #expect(Set(values.keys) == Set(ShellStringKey.all))
  }

  @Test func localesDefineTheSameKeys() throws {
    let english = try table(for: "en")
    let portuguese = try table(for: "pt-BR")
    #expect(Set(english.keys) == Set(portuguese.keys))
  }

  @Test func portugueseDiffersFromEnglishForTitles() {
    let english = ShellStrings(localeIdentifier: "en")
    let portuguese = ShellStrings(localeIdentifier: "pt-BR")
    #expect(english.tabTitle(for: .communicate) == "Communicate")
    #expect(portuguese.tabTitle(for: .communicate) == "Comunicar")
    #expect(portuguese.tabTitle(for: .history) == "Histórico")
    #expect(portuguese.severityLabel(for: .error) == "Erro")
  }

  @Test func underscoreAndCaseVariantsFindPortuguese() {
    #expect(ShellStrings(localeIdentifier: "pt_BR").tabTitle(for: .settings) == "Ajustes")
    #expect(ShellStrings(localeIdentifier: "pt-br").tabTitle(for: .settings) == "Ajustes")
    #expect(ShellStrings(localeIdentifier: "pt").tabTitle(for: .settings) == "Ajustes")
  }

  @Test func unsupportedLocaleFallsBackToEnglish() {
    let unsupported = "qaa"
    #expect(!Self.shippedLocales.contains(unsupported))
    let strings = ShellStrings(localeIdentifier: unsupported)
    #expect(strings.tabTitle(for: .communicate) == "Communicate")
    #expect(!strings.hasTranslation(for: ShellStringKey.tabTitle(.communicate)))
  }

  @Test func missingKeyReturnsKeyWithoutCrashing() {
    for locale in Self.shippedLocales {
      let strings = ShellStrings(localeIdentifier: locale)
      #expect(strings.string("shell.does.not.exist") == "shell.does.not.exist")
      #expect(!strings.hasTranslation(for: "shell.does.not.exist"))
    }
  }

  @Test func emptyBundleFallsBackToKey() {
    let strings = ShellStrings(bundle: Bundle(for: BundleToken.self), localeIdentifier: "pt-BR")
    #expect(strings.string(ShellStringKey.comingSoon) == ShellStringKey.comingSoon)
  }

  @Test func everyDestinationHasDistinctTitleAndPlaceholder() {
    for locale in Self.shippedLocales {
      let strings = ShellStrings(localeIdentifier: locale)
      let titles = AppDestination.allCases.map { strings.tabTitle(for: $0) }
      let bodies = AppDestination.allCases.map { strings.placeholderBody(for: $0) }
      #expect(Set(titles).count == AppDestination.allCases.count)
      #expect(Set(bodies).count == AppDestination.allCases.count)
      for destination in AppDestination.allCases {
        #expect(strings.screenTitle(for: destination) == strings.tabTitle(for: destination))
      }
    }
  }

  @Test(arguments: shippedLocales)
  func everySeverityHasLabelAndGenericMessage(locale: String) {
    let strings = ShellStrings(localeIdentifier: locale)
    for severity in StatusSeverity.allCases {
      #expect(strings.severityLabel(for: severity) != ShellStringKey.severityLabel(severity))
      let message = StatusMessage(
        severity: severity, messageKey: ShellStringKey.genericMessage(severity))
      #expect(strings.message(for: message) != message.messageKey)
    }
  }

  @Test func unknownStatusKeyFallsBackToGenericMessageOfSameSeverity() {
    let strings = ShellStrings(localeIdentifier: "pt-BR")
    let unknown = StatusMessage(severity: .error, messageKey: "status.tts.voiceMissing")
    let generic = StatusMessage(severity: .error, messageKey: ShellStringKey.genericMessage(.error))
    #expect(strings.message(for: unknown) == strings.message(for: generic))
  }

  @Test func currentStringsResolveShellKeys() {
    for key in ShellStringKey.all {
      #expect(ShellStrings.current.string(key) != key, "system locale lacks \(key)")
    }
  }
}

private final class BundleToken {}
