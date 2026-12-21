/// Version of the local data schema (NFR-046).
///
/// The persistence target stamps the store with the version it writes and
/// migrates older stores forward one step at a time (V2-T03). Export bundles
/// record it in their manifest (V8). Versions start at 1 and only grow;
/// there is no unversioned store, so 0 and negative numbers are rejected.
///
/// The contract defines the type and ``initial`` only. The persistence target
/// owns the version it currently writes, so a schema bump needs no contract
/// change.
public struct DataSchemaVersion: RawRepresentable, Hashable, Comparable, Sendable, Codable,
  CustomStringConvertible
{
  /// Version number, 1 or greater.
  public let rawValue: Int

  /// Creates a version, or returns `nil` when `rawValue` is less than 1.
  /// Decoding a stored value below 1 fails the same way, which lets a store
  /// with a damaged version stamp be rejected as corrupt.
  public init?(rawValue: Int) {
    guard rawValue >= 1 else {
      return nil
    }
    self.rawValue = rawValue
  }

  private init(validated rawValue: Int) {
    self.rawValue = rawValue
  }

  /// Version 1, the first schema (V2).
  public static let initial = DataSchemaVersion(validated: 1)

  /// The version after this one. Migrations go forward one step at a time.
  public var next: DataSchemaVersion {
    DataSchemaVersion(validated: rawValue + 1)
  }

  /// `v<number>`, for example `v1`. Safe to log: carries no user content.
  public var description: String {
    "v\(rawValue)"
  }

  /// Older versions sort first.
  public static func < (lhs: DataSchemaVersion, rhs: DataSchemaVersion) -> Bool {
    lhs.rawValue < rhs.rawValue
  }
}
