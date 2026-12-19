import Testing
import VocalisAI

@Suite("VocalisAI placeholder")
struct VocalisAIPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisAIPlaceholder.moduleName == "VocalisAI")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisAIPlaceholder.dependencies == ["VocalisContracts"])
  }
}
