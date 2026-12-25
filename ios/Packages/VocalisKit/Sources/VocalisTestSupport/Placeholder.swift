#if DEBUG
  import VocalisContracts

  /// Placeholder for `VocalisTestSupport`: fakes and fixture loaders (A4).
  ///
  /// Keeps the target buildable until its owner adds real code. Delete this file
  /// once the target has real sources.
  public enum VocalisTestSupportPlaceholder {
    /// Module name, asserted by the placeholder test.
    public static let moduleName = "VocalisTestSupport"

    /// Package-internal modules this target imports. Referencing them proves the
    /// dependency edges declared in `Package.swift` compile.
    public static let dependencies = [VocalisContractsPlaceholder.moduleName]
  }
#endif
