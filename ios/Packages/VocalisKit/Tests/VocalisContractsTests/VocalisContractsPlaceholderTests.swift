import Testing
import VocalisContracts

@Suite("VocalisContracts placeholder")
struct VocalisContractsPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisContractsPlaceholder.moduleName == "VocalisContracts")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisContractsPlaceholder.dependencies.isEmpty)
  }
}
