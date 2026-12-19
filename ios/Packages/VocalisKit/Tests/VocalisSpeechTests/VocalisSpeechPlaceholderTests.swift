import Testing
import VocalisSpeech

@Suite("VocalisSpeech placeholder")
struct VocalisSpeechPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisSpeechPlaceholder.moduleName == "VocalisSpeech")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisSpeechPlaceholder.dependencies == ["VocalisContracts"])
  }
}
