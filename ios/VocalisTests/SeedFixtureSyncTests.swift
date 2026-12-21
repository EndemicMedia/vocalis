import VocalisContracts
import VocalisPersistence
import VocalisTestSupport
import XCTest

/// Drift guard between the A4 seed fixtures and the production starter bank.
///
/// `VocalisTestSupport` cannot import `VocalisPersistence` (the package
/// dependency goes the other way), so its copy of the catalog is compared
/// here, in the hosted test bundle that links both targets. Counts are also
/// tied together through `TestFixtures/seed/expected-seed-counts.json`,
/// which `SeedInstallerTests` and `VocalisTestSupportTests` each read.
final class SeedFixtureSyncTests: XCTestCase {
  func testSeedPhraseSpecsMirrorTheProductionCatalog() {
    let catalog = SeedCatalog.current
    let specs = LocalDataFixtures.seedPhraseSpecs

    XCTAssertEqual(specs.count, catalog.phrases.count)
    for (spec, seed) in zip(specs, catalog.phrases) {
      XCTAssertEqual(spec.text, seed.text)
      XCTAssertEqual(spec.language, seed.language)
      XCTAssertEqual(spec.tags, seed.tags)
      XCTAssertEqual(spec.isFavorite, seed.isFavorite)
    }
  }

  func testSeedFixtureCountsMatchTheCatalog() {
    let catalog = SeedCatalog.current
    for language in LanguageTag.mvpLanguages {
      XCTAssertEqual(
        LocalDataFixtures.seedSpecCountPerLanguage[language],
        catalog.phrases(for: language).count)
      XCTAssertEqual(
        LocalDataFixtures.seedPhraseSpecs.filter { $0.isFavorite && $0.language == language }
          .count,
        catalog.favorites.filter { $0.language == language }.count)
    }
    XCTAssertEqual(
      LocalDataFixtures.seedPhraseSpecs.filter(\.isFavorite).count, catalog.favorites.count)
  }
}
