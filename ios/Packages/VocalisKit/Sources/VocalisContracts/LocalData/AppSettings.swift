/// Basic profile fields stored with the settings in V2.
///
/// V5 freezes the full `ProfileRepository` (styles, vocabulary, context). It
/// reuses these fields rather than redefining them.
public struct ProfileBasics: Hashable, Sendable, Codable {
  /// Name the user wants shown, or `nil` when unset. Stored exactly as
  /// given (FR-099). To remove a name, set `nil`; a whitespace-only name is
  /// rejected.
  public var displayName: String?

  /// Language the app uses by default for new phrases, history and output.
  public var primaryLanguage: LanguageTag

  /// Creates profile basics.
  public init(displayName: String? = nil, primaryLanguage: LanguageTag) {
    self.displayName = displayName
    self.primaryLanguage = primaryLanguage
  }

  /// Checks the shared input rule for ``displayName``.
  ///
  /// - Throws: ``RepositoryError/emptyText`` for a name that is empty or only
  ///   whitespace; ``RepositoryError/textTooLong(limit:)`` above
  ///   ``ContentLimits/maximumDisplayNameLength``.
  public func validate() throws(RepositoryError) {
    guard let displayName else {
      return
    }
    try ContentLimits.validate(displayName, maximumLength: ContentLimits.maximumDisplayNameLength)
  }
}

/// App settings persisted in the local store.
///
/// An immutable snapshot: change it through ``SettingsRepository``, which
/// returns the new snapshot.
public struct AppSettings: Hashable, Sendable, Codable {
  /// Whether utterances are recorded in history (FR-066). On by default
  /// (`05-data-privacy-security.md`, section 2). When off,
  /// ``HistoryRepository`` stores no utterance text at all.
  public let isHistoryEnabled: Bool

  /// Basic profile fields.
  public let profile: ProfileBasics

  /// Creates a snapshot.
  public init(isHistoryEnabled: Bool, profile: ProfileBasics) {
    self.isHistoryEnabled = isHistoryEnabled
    self.profile = profile
  }

  /// Settings of a fresh install: history on, no display name, and
  /// `primaryLanguage`. The persistence target picks `primaryLanguage` from
  /// the device's preferred languages among ``LanguageTag/mvpLanguages``,
  /// falling back to ``LanguageTag/english``.
  public static func defaults(primaryLanguage: LanguageTag) -> AppSettings {
    AppSettings(
      isHistoryEnabled: true,
      profile: ProfileBasics(displayName: nil, primaryLanguage: primaryLanguage)
    )
  }
}
