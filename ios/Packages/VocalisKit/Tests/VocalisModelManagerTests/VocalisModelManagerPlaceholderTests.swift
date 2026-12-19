import Testing
import VocalisModelManager

@Suite("VocalisModelManager placeholder")
struct VocalisModelManagerPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisModelManagerPlaceholder.moduleName == "VocalisModelManager")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisModelManagerPlaceholder.dependencies == ["VocalisContracts"])
  }
}
