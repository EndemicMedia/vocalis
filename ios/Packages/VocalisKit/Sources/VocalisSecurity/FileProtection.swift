import Foundation

/// iOS data-protection class the app may assign to files it writes
/// (NFR-021).
///
/// Maps one-to-one to Foundation's `FileProtectionType` so callers never
/// handle raw string values.
public enum FileProtectionClass: String, CaseIterable, Sendable {
  /// Files stay readable after the first unlock, even when the device locks
  /// again. Required for stores that may be written while locked (SQLite
  /// checkpoints on suspend) and for background work.
  case completeUntilFirstUserAuthentication

  /// Files become unreadable as soon as the device locks. Strongest class;
  /// only for files that are never touched while locked.
  case complete

  /// Foundation type for this class.
  public var fileProtectionType: FileProtectionType {
    switch self {
    case .completeUntilFirstUserAuthentication:
      return .completeUntilFirstUserAuthentication
    case .complete:
      return .complete
    }
  }

  /// The class for `type`, or `nil` for a type this app does not use
  /// (`.none`, `.completeUnlessOpen`, `.completeWhenUserInactive`).
  public init?(_ type: FileProtectionType) {
    if type == .complete {
      self = .complete
    } else if type == .completeUntilFirstUserAuthentication {
      self = .completeUntilFirstUserAuthentication
    } else {
      return nil
    }
  }
}

/// Small facade over iOS file protection, used by `VocalisPersistence` for
/// the store and its side files (V2-T07, NFR-021).
///
/// Usage:
/// - ``appData`` is the class for app data files: protected at rest, still
///   writable after the device locks once, so SQLite and background-safe
///   writes do not fail.
/// - ``apply(_:to:)`` sets the class on an existing file or directory.
/// - ``createDirectory(at:protection:)`` and ``write(_:to:protection:)`` set
///   the class as the item is created, so no unprotected window exists.
/// - ``protection(of:)`` reads it back for tests and diagnostics.
///
/// # Keychain and Secure Enclave limitations
///
/// File protection and Keychain protection are separate mechanisms:
///
/// - Files use `NSFileProtectionKey` (this facade). Keychain items use
///   `kSecAttrAccessible` (for example
///   `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`); Keychain classes
///   must be chosen per item when keys are introduced, not inherited from a
///   file's class.
/// - The Secure Enclave holds only P-256 private keys and can sign or
///   decrypt for them. It cannot hold symmetric keys or arbitrary blobs, so
///   database or export encryption keys need a Keychain item; only a
///   wrapping key can be Secure Enclave-backed.
/// - Secure Enclave and Keychain protection are not available in the
///   simulator, and protection attributes are not enforced on macOS, where
///   package tests run. Tests can verify the attribute is stored, not that
//   the device enforces it; that check belongs to the A4 device audit.
/// - File protection protects data at rest when the device is off, locked
///   or lost. It does not protect against a compromised unlocked device, a
///   debugger attached to a running app, or an app-layer bug that logs or
///   exports content. Content-free logging and app-layer encryption remain
///   separate requirements.
/// - Backups copy protected files to the computer or iCloud; the backup
///   excludes or encryption decision is tracked with the V8 backup review
///   (OQ-009).
public enum FileProtection {
  /// Class for app data files: the store, its SQLite sidecars and the seed
  /// state file. Matches `LocalDataFiles.protection` in
  /// `VocalisPersistence`; the two targets cannot share the constant until
  /// the package dependency is approved (see the V2-T07 handoff).
  public static let appData: FileProtectionClass = .completeUntilFirstUserAuthentication

  /// Sets `protection` on the existing item at `url`.
  public static func apply(
    _ protection: FileProtectionClass,
    to url: URL,
    fileManager: FileManager = .default
  ) throws {
    try fileManager.setAttributes(
      [.protectionKey: protection.fileProtectionType],
      ofItemAtPath: url.path
    )
  }

  /// Creates `url` as a directory, with `protection` set at creation.
  ///
  /// Intermediate directories are created too. On iOS files created inside
  /// inherit the directory's class.
  public static func createDirectory(
    at url: URL,
    protection: FileProtectionClass = appData,
    fileManager: FileManager = .default
  ) throws {
    try fileManager.createDirectory(
      at: url,
      withIntermediateDirectories: true,
      attributes: [.protectionKey: protection.fileProtectionType]
    )
    try apply(protection, to: url, fileManager: fileManager)
  }

  /// Writes `data` to `url` atomically, with `protection` set at creation.
  public static func write(
    _ data: Data,
    to url: URL,
    protection: FileProtectionClass = appData,
    fileManager: FileManager = .default
  ) throws {
    let protectionOption: Data.WritingOptions
    switch protection {
    case .completeUntilFirstUserAuthentication:
      protectionOption = .completeFileProtectionUntilFirstUserAuthentication
    case .complete:
      protectionOption = .completeFileProtection
    }
    try data.write(to: url, options: [.atomic, protectionOption])
    try apply(protection, to: url, fileManager: fileManager)
  }

  /// The class on the item at `url`, or `nil` when it carries none.
  public static func protection(
    of url: URL,
    fileManager: FileManager = .default
  ) throws -> FileProtectionClass? {
    let attributes = try fileManager.attributesOfItem(atPath: url.path)
    guard let type = attributes[.protectionKey] as? FileProtectionType else {
      return nil
    }
    return FileProtectionClass(type)
  }
}
