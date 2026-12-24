import Foundation
import Testing
import VocalisDesignSystem

@Suite("SettingsStrings")
struct SettingsStringsTests {
  @Test(arguments: ["en", "pt-BR"])
  func everyKeyResolves(locale: String) {
    let strings = SettingsStrings(localeIdentifier: locale)
    for key in SettingsStringKey.allCases {
      #expect(strings(key) != key.rawValue, "\(locale) lacks \(key.rawValue)")
    }
  }

  @Test func portugueseIsNotTheEnglishFallback() {
    #expect(SettingsStrings(localeIdentifier: "pt-BR")(.title) == "Ajustes")
    #expect(SettingsStrings(localeIdentifier: "en")(.title) == "Settings")
  }
}
