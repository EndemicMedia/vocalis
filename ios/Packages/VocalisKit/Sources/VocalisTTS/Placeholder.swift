import VocalisContracts

/// Placeholder for `VocalisTTS`: text-to-speech adapter (A2).
///
/// Keeps the target buildable until its owner adds real code. Delete this file
/// once the target has real sources.
public enum VocalisTTSPlaceholder {
  /// Module name, asserted by the placeholder test.
  public static let moduleName = "VocalisTTS"

  /// Package-internal modules this target imports. Referencing them proves the
  /// dependency edges declared in `Package.swift` compile.
  public static let dependencies = [VocalisContractsPlaceholder.moduleName]
}
