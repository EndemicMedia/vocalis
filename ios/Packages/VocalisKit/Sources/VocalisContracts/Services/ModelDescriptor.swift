import Foundation

/// What a model does in the pipeline.
public enum ModelRole: String, Hashable, Sendable, Codable, CaseIterable {
  case llm
  case stt
  case tts
  case vad
}

/// Where the catalog ``ModelDescriptor/version`` of a model is in its
/// lifecycle.
///
/// It says nothing about an older installed version, which stays loadable and
/// is named by ``ModelDescriptor/installedVersion``.
public enum ModelInstallState: String, Hashable, Sendable, Codable, CaseIterable {
  /// Nothing of this version is on disk.
  case notInstalled
  /// Bytes are arriving.
  case downloading
  /// Partial data is kept and the download can resume.
  case paused
  /// The download stopped with an error and can be retried.
  case downloadFailed
  /// All bytes are staged and not yet installed.
  case downloaded
  /// Checksum and metadata are being checked.
  case verifying
  /// This version is the active one.
  case installed
  /// This version is installed but the runtime could not load it.
  case loadFailed
}

/// Outcome of the last integrity check (NFR-015).
public enum ModelVerificationState: String, Hashable, Sendable, Codable, CaseIterable {
  case unverified
  case verified
  /// Failed verification. The artifact must never be loaded.
  case quarantined
}

/// One catalog model and its local state.
///
/// Decodes from a catalog manifest entry, where the local-state keys are
/// absent and take their "nothing installed" defaults.
public struct ModelDescriptor: Identifiable, Hashable, Sendable, Codable {
  public var id: String
  public var displayName: String
  public var role: ModelRole
  /// Version the catalog offers.
  public var version: String
  /// Opaque runtime label such as `mlx-swift` or `coreml`.
  public var runtime: String
  /// Opaque artifact format label.
  public var format: String
  public var quantization: String?
  public var languages: [LanguageTag]
  /// Download size in bytes.
  public var sizeBytes: Int64
  public var estimatedMemoryBytes: Int64?
  /// Lowest supported OS version, for example `18.0`.
  public var minOS: String?
  /// Lowest supported device RAM class in gigabytes.
  public var minRAMClass: Int?
  /// Lowercase hex SHA-256, or `nil` while no approved value exists. A model
  /// without a checksum cannot be verified, so it cannot be installed.
  public var checksum: String?
  public var sourceURL: URL?
  public var license: String
  public var installState: ModelInstallState
  public var verificationState: ModelVerificationState
  /// Directory of the active version, relative to the models root.
  public var installPath: String?
  public var lastUsedAt: Date?
  /// Active (loadable) version, or `nil` when none is installed.
  public var installedVersion: String?
  /// Verified version that ``ModelManager/rollback(_:)`` restores.
  public var previousVersion: String?

  public init(
    id: String,
    displayName: String,
    role: ModelRole,
    version: String,
    runtime: String,
    format: String,
    quantization: String? = nil,
    languages: [LanguageTag],
    sizeBytes: Int64,
    estimatedMemoryBytes: Int64? = nil,
    minOS: String? = nil,
    minRAMClass: Int? = nil,
    checksum: String? = nil,
    sourceURL: URL? = nil,
    license: String,
    installState: ModelInstallState = .notInstalled,
    verificationState: ModelVerificationState = .unverified,
    installPath: String? = nil,
    lastUsedAt: Date? = nil,
    installedVersion: String? = nil,
    previousVersion: String? = nil
  ) {
    self.id = id
    self.displayName = displayName
    self.role = role
    self.version = version
    self.runtime = runtime
    self.format = format
    self.quantization = quantization
    self.languages = languages
    self.sizeBytes = sizeBytes
    self.estimatedMemoryBytes = estimatedMemoryBytes
    self.minOS = minOS
    self.minRAMClass = minRAMClass
    self.checksum = checksum
    self.sourceURL = sourceURL
    self.license = license
    self.installState = installState
    self.verificationState = verificationState
    self.installPath = installPath
    self.lastUsedAt = lastUsedAt
    self.installedVersion = installedVersion
    self.previousVersion = previousVersion
  }

  public init(from decoder: any Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      id: try values.decode(String.self, forKey: .id),
      displayName: try values.decode(String.self, forKey: .displayName),
      role: try values.decode(ModelRole.self, forKey: .role),
      version: try values.decode(String.self, forKey: .version),
      runtime: try values.decode(String.self, forKey: .runtime),
      format: try values.decode(String.self, forKey: .format),
      quantization: try values.decodeIfPresent(String.self, forKey: .quantization),
      languages: try values.decode([LanguageTag].self, forKey: .languages),
      sizeBytes: try values.decode(Int64.self, forKey: .sizeBytes),
      estimatedMemoryBytes: try values.decodeIfPresent(Int64.self, forKey: .estimatedMemoryBytes),
      minOS: try values.decodeIfPresent(String.self, forKey: .minOS),
      minRAMClass: try values.decodeIfPresent(Int.self, forKey: .minRAMClass),
      checksum: try values.decodeIfPresent(String.self, forKey: .checksum),
      sourceURL: try values.decodeIfPresent(URL.self, forKey: .sourceURL),
      license: try values.decode(String.self, forKey: .license),
      installState: try values.decodeIfPresent(ModelInstallState.self, forKey: .installState)
        ?? .notInstalled,
      verificationState: try values.decodeIfPresent(
        ModelVerificationState.self, forKey: .verificationState) ?? .unverified,
      installPath: try values.decodeIfPresent(String.self, forKey: .installPath),
      lastUsedAt: try values.decodeIfPresent(Date.self, forKey: .lastUsedAt),
      installedVersion: try values.decodeIfPresent(String.self, forKey: .installedVersion),
      previousVersion: try values.decodeIfPresent(String.self, forKey: .previousVersion)
    )
  }
}
