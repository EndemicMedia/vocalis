import Testing
import VocalisDesignSystem

@Suite("VocalisDesignSystem placeholder")
struct VocalisDesignSystemPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisDesignSystemPlaceholder.moduleName == "VocalisDesignSystem")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisDesignSystemPlaceholder.dependencies == ["VocalisContracts"])
  }
}
