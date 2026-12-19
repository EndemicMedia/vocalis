import Testing
import VocalisPersistence

@Suite("VocalisPersistence placeholder")
struct VocalisPersistencePlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisPersistencePlaceholder.moduleName == "VocalisPersistence")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisPersistencePlaceholder.dependencies == ["VocalisContracts"])
  }
}
