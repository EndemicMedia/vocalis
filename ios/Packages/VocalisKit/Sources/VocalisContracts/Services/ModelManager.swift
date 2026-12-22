import Foundation

/// Local model catalog, download, verification, install, removal, storage and
/// offline readiness (V7-T01; FR-003, FR-070).
///
/// UI and runtime adapters depend only on this protocol and its value types
/// (NFR-043, NFR-044). Rules every conformer follows:
/// - A call that throws changes nothing, except that a failed verification
///   quarantines the artifact.
/// - Only a verified artifact becomes active. A quarantined or unfinished new
///   version never replaces the installed one (NFR-015).
/// - Model operations never delete user data (FR-074, NFR-025).
/// - Only ``download(_:)``, ``resume(_:)`` and ``retry(_:)`` may use the
///   network. Nothing downloads without one of these calls (FR-078).
public protocol ModelManager: AppService {
  /// Every catalog model with its current local state, in catalog order.
  func models() async -> [ModelDescriptor]

  /// Changes from this call on. Each caller gets its own stream.
  func events() async -> AsyncStream<ModelEvent>

  /// Starts downloading a model that is ``ModelInstallState/notInstalled``, or
  /// a newer catalog version of an installed one. Returns once started. When
  /// all bytes are staged the state is ``ModelInstallState/downloaded``.
  ///
  /// - Throws: ``ModelManagerError/insufficientSpace(requiredBytes:availableBytes:)``
  ///   before any byte is fetched (FR-073).
  func download(_ id: String) async throws(ModelManagerError)

  /// Pauses an active download, keeping partial data.
  func pause(_ id: String) async throws(ModelManagerError)

  /// Continues a paused download.
  func resume(_ id: String) async throws(ModelManagerError)

  /// Abandons a download and removes its partial or staged data.
  func cancel(_ id: String) async throws(ModelManagerError)

  /// Restarts a failed or quarantined download.
  func retry(_ id: String) async throws(ModelManagerError)

  /// Checks the staged artifact, or the installed one when nothing is staged.
  ///
  /// - Returns: ``ModelVerificationState/verified`` or
  ///   ``ModelVerificationState/quarantined``.
  func verify(_ id: String) async throws(ModelManagerError) -> ModelVerificationState

  /// Checks the active (installed) version, whatever an update is doing.
  /// Callers that load a model call this first (NFR-015).
  ///
  /// A failure quarantines the active version, so
  /// ``ModelDescriptor/installedVersion`` becomes `nil`. A staged or unfinished
  /// update is not touched.
  ///
  /// - Throws: ``ModelManagerError/invalidState(id:)`` when no version is
  ///   installed.
  func verifyInstalled(_ id: String) async throws(ModelManagerError) -> ModelVerificationState

  /// Records that a runtime could not load the active version. A model whose
  /// catalog version is the active one becomes
  /// ``ModelInstallState/loadFailed``. An update in progress keeps its state.
  ///
  /// - Throws: ``ModelManagerError/invalidState(id:)`` when no version is
  ///   installed.
  func reportLoadFailure(_ id: String) async throws(ModelManagerError)

  /// Atomically makes the verified staged artifact active and keeps the
  /// replaced version for rollback.
  func install(_ id: String) async throws(ModelManagerError)

  /// Restores ``ModelDescriptor/previousVersion``.
  func rollback(_ id: String) async throws(ModelManagerError)

  /// Removes every version and partial download of a model.
  func delete(_ id: String) async throws(ModelManagerError)

  /// Actual on-disk footprint and free space.
  func storageUsage() async throws(ModelManagerError) -> ModelStorageUsage

  /// Whether everything needed to work offline in `language` is present and
  /// verified (FR-004, FR-072).
  func readiness(for language: LanguageTag) async -> OfflineReadiness

  /// The selected speed and quality trade-off.
  func modelMode() async -> ModelMode

  /// Persists `mode`; it applies at the next model load.
  func setModelMode(_ mode: ModelMode) async throws(ModelManagerError)
}

/// What ``ModelManager/events()`` delivers.
public enum ModelEvent: Hashable, Sendable {
  /// A model's descriptor changed, including install, rollback and delete.
  case updated(ModelDescriptor)
  case progress(id: String, ModelDownloadProgress)
  case modeChanged(ModelMode)
}

/// Bytes received of one download.
public struct ModelDownloadProgress: Hashable, Sendable {
  public var receivedBytes: Int64
  public var totalBytes: Int64

  public init(receivedBytes: Int64, totalBytes: Int64) {
    self.receivedBytes = receivedBytes
    self.totalBytes = totalBytes
  }

  /// Completed share from 0 to 1; 0 when the total is unknown.
  public var fraction: Double {
    guard totalBytes > 0 else {
      return 0
    }
    return min(max(Double(receivedBytes) / Double(totalBytes), 0), 1)
  }
}

public struct ModelStorageUsage: Hashable, Sendable {
  /// Footprint per model ID, all versions and partial data included.
  public var bytesByModelID: [String: Int64]
  public var appDataBytes: Int64
  public var freeBytes: Int64

  public init(bytesByModelID: [String: Int64], appDataBytes: Int64, freeBytes: Int64) {
    self.bytesByModelID = bytesByModelID
    self.appDataBytes = appDataBytes
    self.freeBytes = freeBytes
  }

  public var totalModelBytes: Int64 {
    bytesByModelID.values.reduce(0, +)
  }
}

/// Something offline use depends on.
public enum ReadinessComponent: String, Hashable, Sendable, CaseIterable {
  case llm
  case stt
  case tts
  case phraseData
}

/// Why a ``ReadinessComponent`` is not usable.
public enum ReadinessIssue: String, Hashable, Sendable, CaseIterable {
  case missing
  case unverified
  case quarantined
  case loadFailed
}

/// Offline readiness for one language.
public struct OfflineReadiness: Hashable, Sendable {
  public var language: LanguageTag
  /// Components that are not usable. Empty means ready.
  public var issues: [ReadinessComponent: ReadinessIssue]

  public init(language: LanguageTag, issues: [ReadinessComponent: ReadinessIssue] = [:]) {
    self.language = language
    self.issues = issues
  }

  public var isReady: Bool {
    issues.isEmpty
  }
}

/// Speed and quality trade-off (FR-025).
public enum ModelMode: String, Hashable, Sendable, Codable, CaseIterable {
  case fast
  case balanced
  case accurate
}

/// Every failure a ``ModelManager`` reports. Carries model IDs and sizes only,
/// never paths, URLs or user content (NFR-023).
public enum ModelManagerError: Error, Hashable, Sendable {
  case unknownModel(id: String)
  /// The operation does not apply to the model's current state.
  case invalidState(id: String)
  case insufficientSpace(requiredBytes: Int64, availableBytes: Int64)
  /// The source is missing, not HTTPS or not approved.
  case sourceNotAllowed(id: String)
  case downloadFailed(id: String)
  case noPreviousVersion(id: String)
  case unsupportedDevice(id: String)
  case storageFailure

  public var code: String {
    switch self {
    case .unknownModel: "unknown-model"
    case .invalidState: "invalid-state"
    case .insufficientSpace: "insufficient-space"
    case .sourceNotAllowed: "source-not-allowed"
    case .downloadFailed: "download-failed"
    case .noPreviousVersion: "no-previous-version"
    case .unsupportedDevice: "unsupported-device"
    case .storageFailure: "storage-failure"
    }
  }
}
