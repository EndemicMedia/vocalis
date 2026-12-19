import Testing
import VocalisExportImport

@Suite("VocalisExportImport placeholder")
struct VocalisExportImportPlaceholderTests {
  @Test func moduleNameMatchesTarget() {
    #expect(VocalisExportImportPlaceholder.moduleName == "VocalisExportImport")
  }

  @Test func dependenciesMatchPackageManifest() {
    #expect(VocalisExportImportPlaceholder.dependencies == ["VocalisContracts"])
  }
}
