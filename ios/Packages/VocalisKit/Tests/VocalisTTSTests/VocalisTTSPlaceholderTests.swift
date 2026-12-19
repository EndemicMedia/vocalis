import Testing
import VocalisTTS

@Suite("VocalisTTS placeholder")
struct VocalisTTSPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisTTSPlaceholder.moduleName == "VocalisTTS")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisTTSPlaceholder.dependencies == ["VocalisContracts"])
  }
}
