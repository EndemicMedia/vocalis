import Foundation
import Observation
import VocalisContracts

/// State of first run, the six steps of `20` section 6.1, and the example.
///
/// It never blocks the app: when progress cannot be read, first run is not
/// shown; when a write fails, the user still moves on.
@MainActor
@Observable
public final class FirstRunViewModel {
  public enum Step: Int, Sendable, CaseIterable {
    case welcome = 1
    case privacy = 2
    case language = 3
    case answeringStyle = 4
    case level = 5
    case device = 6
  }

  public enum Phase: Sendable, Equatable {
    case loading
    case step(Step)
    /// The scripted example, after set-up is finished.
    case example
    case done
  }

  public let settingsRepository: any SettingsRepository
  public private(set) var phase = Phase.loading
  public private(set) var error: RepositoryError?
  public private(set) var language = LanguageTag.english
  /// Nothing is chosen in advance: picking Standard is the consent.
  public private(set) var level: ReadingLevel?
  /// `nil` while unknown, or when nothing can tell.
  public private(set) var modelAvailability: OnDeviceModelAvailability?

  private let modelProvider: (any OnDeviceModelAvailabilityProviding)?
  private let onAnswer: (@MainActor (ConversationSettings) -> Void)?

  /// - Parameters:
  ///   - modelProvider: Says what works on this iPad, for the last step.
  ///   - onAnswer: Called with the new conversation settings after each choice.
  public init(
    settingsRepository: any SettingsRepository,
    modelProvider: (any OnDeviceModelAvailabilityProviding)? = nil,
    onAnswer: (@MainActor (ConversationSettings) -> Void)? = nil
  ) {
    self.settingsRepository = settingsRepository
    self.modelProvider = modelProvider
    self.onAnswer = onAnswer
  }

  public var step: Step? {
    if case .step(let step) = phase { return step }
    return nil
  }

  public func load() async {
    guard phase == .loading else { return }
    do {
      let progress = try await settingsRepository.firstRunProgress()
      if progress.isCompleted {
        phase = .done
      } else {
        await loadChoices()
        phase = .step(progress.noticeAccepted ? .language : .welcome)
      }
    } catch let repositoryError {
      error = repositoryError
      phase = .done
    }
  }

  private func loadChoices() async {
    language = (try? await settingsRepository.profileBasics())?.primaryLanguage ?? language
    level = (try? await settingsRepository.conversationSettings())?.readingLevel
  }

  public func start() {
    if step == .welcome { phase = .step(.privacy) }
  }

  public func acceptNotice() async {
    guard step == .privacy else { return }
    phase = .step(.language)
    await save(FirstRunProgress(noticeAccepted: true))
  }

  public func back() {
    guard let step, let previous = Step(rawValue: step.rawValue - 1) else { return }
    phase = .step(previous)
  }

  public func selectLanguage(_ new: LanguageTag) {
    language = new
  }

  public func confirmLanguage() async {
    guard step == .language else { return }
    phase = .step(.answeringStyle)
    do {
      var profile = try await settingsRepository.profileBasics()
      profile.primaryLanguage = language
      try await settingsRepository.setProfileBasics(profile)
    } catch let repositoryError {
      error = repositoryError
    }
  }

  public func choose(_ style: AnsweringStyle) async {
    guard step == .answeringStyle else { return }
    phase = .step(.level)
    await change { $0.answeringStyle = style }
  }

  public func selectLevel(_ new: ReadingLevel) {
    level = new
  }

  public func confirmLevel() async {
    guard step == .level, let level else { return }
    phase = .step(.device)
    await change { $0.readingLevel = level }
    modelAvailability = await modelProvider?.availability(for: language)
  }

  /// Ends set-up from the last step.
  public func finish(showingExample: Bool = false) async {
    guard step == .device else { return }
    phase = showingExample ? .example : .done
    await save(.finished)
  }

  public func closeExample() {
    if phase == .example { phase = .done }
  }

  /// Leaves what was not asked unset; Settings can set it.
  public func skip() async {
    guard step != nil else { return }
    phase = .done
    await save(.finished)
  }

  /// "Run set-up again" in Settings.
  public func restart() async {
    await loadChoices()
    phase = .step(.welcome)
    await save(FirstRunProgress())
  }

  private func change(_ edit: (inout ConversationSettings) -> Void) async {
    do {
      var settings = try await settingsRepository.conversationSettings()
      edit(&settings)
      try await settingsRepository.setConversationSettings(settings)
      onAnswer?(settings)
    } catch let repositoryError {
      error = repositoryError
    }
  }

  private func save(_ progress: FirstRunProgress) async {
    do {
      try await settingsRepository.setFirstRunProgress(progress)
    } catch let repositoryError {
      error = repositoryError
    }
  }
}
