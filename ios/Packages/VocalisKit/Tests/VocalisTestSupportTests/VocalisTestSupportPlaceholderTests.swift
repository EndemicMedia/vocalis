import Testing
import VocalisTestSupport

@Suite("VocalisTestSupport placeholder")
struct VocalisTestSupportPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisTestSupportPlaceholder.moduleName == "VocalisTestSupport")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisTestSupportPlaceholder.dependencies == ["VocalisContracts"])
  }
}
