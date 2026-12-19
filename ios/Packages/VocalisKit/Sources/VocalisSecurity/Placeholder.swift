import VocalisContracts

/// Placeholder for `VocalisSecurity`: lock, protection, diagnostics (A3).
///
/// Keeps the target buildable until its owner adds real code. Delete this file
/// once the target has real sources.
public enum VocalisSecurityPlaceholder {
  /// Module name, asserted by the placeholder test.
  public static let moduleName = "VocalisSecurity"

  /// Package-internal modules this target imports. Referencing them proves the
  /// dependency edges declared in `Package.swift` compile.
  public static let dependencies = [VocalisContractsPlaceholder.moduleName]
}
