import Testing
import VocalisSecurity

@Suite("VocalisSecurity placeholder")
struct VocalisSecurityPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisSecurityPlaceholder.moduleName == "VocalisSecurity")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisSecurityPlaceholder.dependencies == ["VocalisContracts"])
  }
}
