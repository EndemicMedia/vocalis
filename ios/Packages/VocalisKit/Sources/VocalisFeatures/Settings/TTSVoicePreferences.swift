import Foundation
import VocalisContracts

/// Persisted voice, rate and pitch of the speech settings (V3-T06).
///
/// The frozen ``AppSettings`` contract has no TTS fields yet, so the speech
/// section cannot write them through ``SettingsRepository``. This value is
/// stored by a ``TTSVoicePreferencesStore`` instead; an A0 contract extension
/// for `AppSettings` is requested in the V3-T06 handoff for V5
/// personalization, after which the store can be backed by the settings
/// repository without changing the view model.
///
/// Values are always kept inside the frozen utterance bounds
/// (``TTSUtterance/minimumRate``...``TTSUtterance/maximumRate`` and
/// ``TTSUtterance/minimumPitch``...``TTSUtterance/maximumPitch``), so a
/// corrupted or hand-edited store can never produce an invalid utterance.
public struct TTSVoicePreferences: Hashable, Sendable, Codable {
  /// Identifier of the selected system voice, or `nil` for the best installed
  /// voice for the spoken language.
  public var voiceIdentifier: String?

  /// Speech rate from ``TTSUtterance/minimumRate`` to
  /// ``TTSUtterance/maximumRate``.
  public var rate: Double

  /// Pitch multiplier from ``TTSUtterance/minimumPitch`` to
  /// ``TTSUtterance/maximumPitch``.
  public var pitch: Double

  /// Fresh-install preferences: automatic voice, normal rate and pitch.
  public static let defaults = TTSVoicePreferences(
    voiceIdentifier: nil,
    rate: TTSUtterance.normalRate,
    pitch: TTSUtterance.normalPitch
  )

  /// Creates a preference snapshot.
  public init(
    voiceIdentifier: String? = nil,
    rate: Double = TTSUtterance.normalRate,
    pitch: Double = TTSUtterance.normalPitch
  ) {
    self.voiceIdentifier = voiceIdentifier
    self.rate = rate
    self.pitch = pitch
  }

  /// `true` when both numbers are finite and inside the frozen bounds.
  public var isValid: Bool {
    rate.isFinite && (TTSUtterance.minimumRate...TTSUtterance.maximumRate).contains(rate)
      && pitch.isFinite
      && (TTSUtterance.minimumPitch...TTSUtterance.maximumPitch).contains(pitch)
  }

  /// Builds an utterance with these rate and pitch and the given content.
  ///
  /// Lets a caller apply the stored preferences to the next playback without
  /// knowing where they were stored.
  public func utterance(
    text: String,
    language: LanguageTag,
    voice: TTSVoice?
  ) -> TTSUtterance {
    TTSUtterance(
      text: text, language: language, voice: voice, rate: rate, pitch: pitch)
  }

  /// A copy with non-finite values replaced by the normal defaults and other
  /// out-of-range values clamped to the nearest bound.
  public func clamped() -> TTSVoicePreferences {
    TTSVoicePreferences(
      voiceIdentifier: voiceIdentifier,
      rate: Self.clamped(
        rate, range: TTSUtterance.minimumRate...TTSUtterance.maximumRate,
        fallback: TTSUtterance.normalRate),
      pitch: Self.clamped(
        pitch, range: TTSUtterance.minimumPitch...TTSUtterance.maximumPitch,
        fallback: TTSUtterance.normalPitch)
    )
  }

  private static func clamped(
    _ value: Double, range: ClosedRange<Double>, fallback: Double
  ) -> Double {
    guard value.isFinite else {
      return fallback
    }
    return min(max(value, range.lowerBound), range.upperBound)
  }
}

/// Reads and writes the speech preferences of the settings section (V3-T06).
///
/// Implementations never throw and never fail the UI: unreadable or corrupt
/// stored data returns ``TTSVoicePreferences/defaults``, and values outside the
/// frozen bounds are clamped on load and save. The async requirement lets a
/// future adapter back the store with ``SettingsRepository`` or another actor
/// without changing callers.
///
/// Documented temporary gap: ``AppSettings`` has no TTS fields, so the shipped
/// adapter is ``UserDefaultsTTSVoicePreferencesStore``. Extending the frozen
/// settings contract is an A0 decision requested in the V3-T06 handoff.
public protocol TTSVoicePreferencesStore: Sendable {
  /// The stored preferences, clamped and with defaults for missing data.
  func load() async -> TTSVoicePreferences

  /// Stores `preferences` after clamping them. Best effort: a store that
  /// cannot write keeps the previous value and never surfaces an error.
  func save(_ preferences: TTSVoicePreferences) async
}

/// ``TTSVoicePreferencesStore`` backed by `UserDefaults` (V3-T06).
///
/// This is the documented temporary adapter for the missing TTS fields in
/// ``AppSettings``: the settings section writes here while
/// ``SettingsRepository`` stays the source of the primary language only. Data
/// is stored as one JSON blob under ``defaultKey``; a blob that cannot be
/// decoded is treated as absent, so a schema change or corruption falls back
/// to defaults instead of crashing.
///
/// `UserDefaults` is not `Sendable` in Swift 6, but it is documented as
/// thread-safe and this type adds no mutable state of its own, so the
/// unchecked conformance only covers the shared defaults reference.
public struct UserDefaultsTTSVoicePreferencesStore: TTSVoicePreferencesStore,
  @unchecked Sendable
{
  /// Key the preferences are stored under by default.
  public static let defaultKey = "vocalis.tts.voicePreferences"

  private let defaults: UserDefaults
  private let key: String

  /// Creates the store.
  ///
  /// - Parameters:
  ///   - defaults: Defaults database to read and write. Tests pass a suite.
  ///   - key: Storage key of the JSON blob.
  public init(
    defaults: UserDefaults = .standard,
    key: String = UserDefaultsTTSVoicePreferencesStore.defaultKey
  ) {
    self.defaults = defaults
    self.key = key
  }

  public func load() async -> TTSVoicePreferences {
    guard let data = defaults.data(forKey: key),
      let stored = try? JSONDecoder().decode(TTSVoicePreferences.self, from: data)
    else {
      return .defaults
    }
    return stored.clamped()
  }

  public func save(_ preferences: TTSVoicePreferences) async {
    guard let data = try? JSONEncoder().encode(preferences.clamped()) else {
      return
    }
    defaults.set(data, forKey: key)
  }
}
