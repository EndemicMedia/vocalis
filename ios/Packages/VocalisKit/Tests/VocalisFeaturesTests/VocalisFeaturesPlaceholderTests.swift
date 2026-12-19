import Testing
import VocalisFeatures

@Suite("VocalisFeatures placeholder")
struct VocalisFeaturesPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisFeaturesPlaceholder.moduleName == "VocalisFeatures")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(
      VocalisFeaturesPlaceholder.dependencies == [
        "VocalisContracts",
        "VocalisDesignSystem",
      ]
    )
  }
}
