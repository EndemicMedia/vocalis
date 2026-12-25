import Foundation
import Observation
import VocalisContracts

/// State of the conversation and "you" sections of Settings.
///
/// A change applies on screen at once and is written in the order it was made;
/// there is no Save button. ``flush()`` waits for the writes.
@MainActor
@Observable
public final class SettingsViewModel {
  public let settingsRepository: any SettingsRepository

  /// Modes this build offers. Give ``ConversationSession`` the same set.
  public let availableModes: Set<ConversationMode>

  public private(set) var conversation = ConversationSettings()
  public private(set) var personalization = PersonalizationBasics()
  public private(set) var profile = ProfileBasics(primaryLanguage: .english)
  public private(set) var hasLoaded = false
  /// Last read or write failure, content-free.
  public private(set) var error: RepositoryError?
  /// An automatic mode that was picked and waits for "Turn on".
  public private(set) var modeAwaitingConfirmation: ConversationMode?
  /// `nil` while unknown, or when nothing can tell.
  public private(set) var modelAvailability: OnDeviceModelAvailability?

  private let onChange: (@MainActor (ConversationSettings) -> Void)?
  private var lastWrite: Task<Void, Never>?

  /// - Parameter onChange: Called with the new conversation settings after
  ///   each change, for a running conversation.
  public init(
    settingsRepository: any SettingsRepository,
    availableModes: Set<ConversationMode>,
    onChange: (@MainActor (ConversationSettings) -> Void)? = nil
  ) {
    self.settingsRepository = settingsRepository
    self.availableModes = availableModes.union([.choose])
    self.onChange = onChange
  }

  /// Offered modes in their fixed order.
  public var modes: [ConversationMode] {
    ConversationMode.allCases.filter { availableModes.contains($0) }
  }

  /// The mode in force: an unavailable or unconfirmed one reads as Choose.
  public var mode: ConversationMode {
    let wanted = conversation.mode
    guard wanted != .choose, availableModes.contains(wanted),
      conversation.confirmedModes.contains(wanted)
    else { return .choose }
    return wanted
  }

  public func load() async {
    await flush()
    do {
      conversation = try await settingsRepository.conversationSettings()
      personalization = try await settingsRepository.personalizationBasics()
      profile = try await settingsRepository.profileBasics()
      error = nil
      hasLoaded = true
    } catch let repositoryError {
      error = repositoryError
    }
  }

  public func flush() async {
    await lastWrite?.value
  }

  // MARK: Conversation

  public func setAnsweringStyle(_ style: AnsweringStyle) {
    changeConversation { $0.answeringStyle = style }
  }

  /// An automatic mode that was never turned on only asks for confirmation.
  public func selectMode(_ newMode: ConversationMode) {
    guard availableModes.contains(newMode) else { return }
    guard newMode == .choose || conversation.confirmedModes.contains(newMode) else {
      modeAwaitingConfirmation = newMode
      return
    }
    modeAwaitingConfirmation = nil
    changeConversation { $0.mode = newMode }
  }

  public func confirmMode() {
    guard let pending = modeAwaitingConfirmation else { return }
    modeAwaitingConfirmation = nil
    changeConversation {
      $0.confirmedModes.insert(pending)
      $0.mode = pending
    }
  }

  public func cancelModeConfirmation() {
    modeAwaitingConfirmation = nil
  }

  public func setUnsureBehaviour(_ behaviour: UnsureBehaviour, for mode: ConversationMode) {
    var value = behaviour
    if case .showChoicesThenSpeak(let seconds) = behaviour {
      value = .showChoicesThenSpeak(after: Self.clampedCountdown(seconds))
    }
    changeConversation {
      if mode == .live { $0.liveUnsure = value } else { $0.quickUnsure = value }
    }
  }

  public func setDelay(_ seconds: TimeInterval, for mode: ConversationMode) {
    let range = ConversationSettings.delayRange
    let value = min(max(seconds, range.lowerBound), range.upperBound)
    changeConversation {
      if mode == .live { $0.liveDelay = value } else { $0.quickDelay = value }
    }
  }

  static func clampedCountdown(_ seconds: TimeInterval) -> TimeInterval {
    let range = UnsureBehaviour.countdownRange
    guard seconds.isFinite else { return UnsureBehaviour.defaultCountdown }
    return min(max(seconds, range.lowerBound), range.upperBound)
  }

  // MARK: What I show you

  public func setReadingLevel(_ level: ReadingLevel) {
    changeConversation { $0.readingLevel = level }
  }

  public func setShows(_ kind: ReadingOption, _ isShown: Bool) {
    changeConversation {
      if isShown { $0.hiddenReadings.remove(kind) } else { $0.hiddenReadings.insert(kind) }
    }
  }

  // MARK: Accessibility

  public func setVoiceInputGesture(_ gesture: VoiceInputGesture) {
    changeConversation { $0.voiceInputGesture = gesture }
  }

  public func setPlaysSounds(_ plays: Bool) {
    changeConversation { $0.playsSounds = plays }
  }

  // MARK: AI on this iPad

  public func checkModel(with provider: (any OnDeviceModelAvailabilityProviding)?) async {
    modelAvailability = await provider?.availability(for: profile.primaryLanguage)
  }

  // MARK: You

  public func setStyle(_ style: StyleKind?) {
    changePersonalization { $0.style = style }
  }

  /// Text above the limit is cut to it, so typing never loses the rest.
  public func setInstructions(_ text: String) {
    changePersonalization {
      $0.instructions = String(text.prefix(StyleContent.maximumInstructionsLength))
    }
  }

  public func setLanguage(_ language: LanguageTag) {
    var updated = profile
    updated.primaryLanguage = language
    changeProfile(updated)
  }

  /// An empty name removes it.
  public func setDisplayName(_ name: String) {
    var updated = profile
    let limited = String(name.prefix(ContentLimits.maximumDisplayNameLength))
    updated.displayName =
      limited.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : limited
    changeProfile(updated)
  }

  // MARK: Writing

  private func changeConversation(_ change: (inout ConversationSettings) -> Void) {
    // Never write defaults over choices that could not be read.
    guard hasLoaded else { return }
    var updated = conversation
    change(&updated)
    guard updated != conversation else { return }
    conversation = updated
    onChange?(updated)
    enqueue { [updated] repository throws(RepositoryError) in
      try await repository.setConversationSettings(updated)
    }
  }

  private func changePersonalization(_ change: (inout PersonalizationBasics) -> Void) {
    guard hasLoaded else { return }
    var updated = personalization
    change(&updated)
    guard updated != personalization else { return }
    personalization = updated
    enqueue { [updated] repository throws(RepositoryError) in
      try await repository.setPersonalizationBasics(updated)
    }
  }

  private func changeProfile(_ updated: ProfileBasics) {
    guard hasLoaded, updated != profile else { return }
    profile = updated
    enqueue { [updated] repository throws(RepositoryError) in
      _ = try await repository.setProfileBasics(updated)
    }
  }

  private func enqueue(
    _ write: @escaping @Sendable (any SettingsRepository) async throws(RepositoryError) -> Void
  ) {
    let previous = lastWrite
    let repository = settingsRepository
    lastWrite = Task {
      await previous?.value
      do throws(RepositoryError) {
        try await write(repository)
        error = nil
      } catch {
        self.error = error
      }
    }
  }
}
