import Foundation
import Testing
import VocalisContracts
import VocalisTestSupport

/// Shared fixtures for the V4 contract tests.
enum V4Fixtures {
  static let modelMetadata = LLMModelMetadata(
    id: "qwen3-1.7b-4bit",
    displayName: "Qwen3 1.7B",
    version: "2026-01",
    quantization: "4-bit",
    runtimeIdentifier: "mlx-swift",
    contextWindowTokens: 4_096
  )

  static let modelDescriptor = LLMModelDescriptor(
    metadata: modelMetadata,
    languages: [.english, .brazilianPortuguese],
    estimatedMemoryBytes: 1_200_000_000
  )

  static let referenceDate = Date(timeIntervalSince1970: 1_700_000_000)

  static func candidate(
    text: String = "Could you say that again?",
    isEdited: Bool = false,
    isUserAuthored: Bool = false
  ) -> Candidate {
    Candidate(
      id: UUID(uuidString: "00000000-0000-0000-0000-0000000000A0")
        ?? UUID(),
      text: text,
      modelMetadata: modelMetadata,
      isEdited: isEdited,
      isUserAuthored: isUserAuthored
    )
  }
}

@Suite("V4 contract freeze compile checks")
struct V4ContractCompileTests {
  @Test func fakesSatisfyFrozenProtocols() async {
    let llm: any LLMService = FakeLLMService()
    let expansionFake = FakeExpansionService()
    let expansion: any ExpansionService = expansionFake
    let guardrail: any GuardrailPolicy = FakeGuardrailPolicy()
    let saving: any CandidateSaving = FakeCandidateSaving()

    #expect(llm.origin == .fake)
    #expect(expansion.origin == .fake)
    #expect(guardrail.origin == .fake)
    #expect(saving.origin == .fake)
    #expect(await llm.modelMetadata == nil)
    #expect(await expansionFake.requests.isEmpty)
  }

  @Test func environmentWiresV4Services() {
    let environment = AppEnvironment(
      runMode: .test,
      llmService: FakeLLMService(),
      expansionService: FakeExpansionService(),
      guardrailPolicy: FakeGuardrailPolicy(),
      candidateSaving: FakeCandidateSaving()
    )
    #expect(environment.llmService != nil)
    #expect(environment.expansionService != nil)
    #expect(environment.guardrailPolicy != nil)
    #expect(environment.candidateSaving != nil)
    #expect(environment.services.count == 4)
    #expect(environment.wiresOnlyAllowedServices)
  }

  @Test func contractsSourceImportsNoConcreteRuntimeOrUIFramework() throws {
    let packageRoot = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
    let contractsRoot = packageRoot.appendingPathComponent("Sources/VocalisContracts")
    let fileManager = FileManager.default
    let relativePaths = try fileManager.subpathsOfDirectory(atPath: contractsRoot.path)
    let swiftFiles = relativePaths.filter { $0.hasSuffix(".swift") }
    #expect(!swiftFiles.isEmpty)

    let forbiddenImports = [
      "import MLX",
      "import CoreML",
      "import AVFoundation",
      "import AVFAudio",
      "import SwiftData",
      "import SwiftUI",
      "import UIKit",
    ]
    for file in swiftFiles {
      let contents = try String(
        contentsOf: contractsRoot.appendingPathComponent(file), encoding: .utf8)
      for forbidden in forbiddenImports {
        #expect(!contents.contains(forbidden), "\(file) must not contain \(forbidden)")
      }
    }
  }
}
