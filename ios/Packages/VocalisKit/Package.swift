// swift-tools-version: 6.0
import PackageDescription

/// Library targets and their package-internal dependencies.
///
/// Source of truth: `docs/vocalis-ipad/13-repo-and-toolchain.md`, section 3.
/// Only A0 edits this file. Agents request a new target or dependency with a
/// one-line note in their handoff.
let libraries: [(name: String, dependencies: [String])] = [
  ("VocalisContracts", []),
  ("VocalisDesignSystem", ["VocalisContracts"]),
  (
    "VocalisFeatures", ["VocalisContracts", "VocalisDesignSystem", "VocalisConversation"]
  ),
  ("VocalisPersistence", ["VocalisContracts"]),
  ("VocalisModelManager", ["VocalisContracts"]),
  ("VocalisSecurity", ["VocalisContracts"]),
  ("VocalisExportImport", ["VocalisContracts"]),
  ("VocalisAI", ["VocalisContracts"]),
  ("VocalisSpeech", ["VocalisContracts"]),
  ("VocalisTTS", ["VocalisContracts"]),
  ("VocalisConversation", ["VocalisContracts"]),
  ("VocalisTestSupport", ["VocalisContracts"]),
]

/// Every `<Target>Tests` target links its target plus the shared fakes.
let testSupport = "VocalisTestSupport"

let package = Package(
  name: "VocalisKit",
  defaultLocalization: "en",
  platforms: [
    .iOS(.v18),
    .macOS(.v15),
  ],
  products: libraries.map { library in
    .library(name: library.name, targets: [library.name])
  },
  targets: libraries.flatMap { library -> [Target] in
    let testDependencies = Array(Set([library.name, testSupport])).sorted()
    return [
      .target(
        name: library.name,
        dependencies: library.dependencies.map { .target(name: $0) }
      ),
      .testTarget(
        name: "\(library.name)Tests",
        dependencies: testDependencies.map { .target(name: $0) }
      ),
    ]
  },
  swiftLanguageModes: [.v6]
)
