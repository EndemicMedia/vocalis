import VocalisContracts

/// Shared values for the `VocalisAITests` suites.
enum LLMTestFixtures {
  /// Metadata of the stub model.
  static let metadata = LLMModelMetadata(
    id: "qwen3-1.7b-4bit",
    displayName: "Qwen3 1.7B 4-bit",
    version: "2026.06",
    quantization: "4-bit",
    runtimeIdentifier: "deterministic-stub",
    contextWindowTokens: 4_096
  )

  /// Descriptor of the stub model.
  static let descriptor = LLMModelDescriptor(
    metadata: metadata,
    languages: [.english, .brazilianPortuguese],
    estimatedMemoryBytes: 1_200_000_000
  )
}
