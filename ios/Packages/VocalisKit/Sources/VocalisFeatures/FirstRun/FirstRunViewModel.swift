import Foundation
import Observation
import VocalisContracts

/// State of first run: the notice, then "How do you want to answer?".
///
/// It never blocks the app: when progress cannot be read, first run is not
/// shown; when a write fails, the user still moves on.
@MainActor
@Observable
public final class FirstRunViewModel {
  public enum Step: Int, Sendable, CaseIterable {
    case notice = 1
    case answeringStyle = 2
  }

  public enum Phase: Sendable, Equatable {
    case loading
    case step(Step)
    case done
  }

  public let settingsRepository: any SettingsRepository
  public private(set) var phase = Phase.loading
  public private(set) var error: RepositoryError?

  private let onAnswer: (@MainActor (ConversationSettings) -> Void)?

  /// - Parameter onAnswer: Called with the new conversation settings once the
  ///   user picks how to answer.
  public init(
    settingsRepository: any SettingsRepository,
    onAnswer: (@MainActor (ConversationSettings) -> Void)? = nil
  ) {
    self.settingsRepository = settingsRepository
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
        phase = .step(progress.noticeAccepted ? .answeringStyle : .notice)
      }
    } catch let repositoryError {
      error = repositoryError
      phase = .done
    }
  }

  public func acceptNotice() async {
    guard step == .notice else { return }
    phase = .step(.answeringStyle)
    await save(FirstRunProgress(noticeAccepted: true))
  }

  public func back() {
    if step == .answeringStyle { phase = .step(.notice) }
  }

  public func choose(_ style: AnsweringStyle) async {
    guard step == .answeringStyle else { return }
    phase = .done
    do {
      var settings = try await settingsRepository.conversationSettings()
      settings.answeringStyle = style
      try await settingsRepository.setConversationSettings(settings)
      onAnswer?(settings)
    } catch let repositoryError {
      // Not completed: the question comes back at the next launch.
      error = repositoryError
      return
    }
    await save(.finished)
  }

  /// Leaves the answering style unasked; Settings can set it.
  public func skip() async {
    guard step != nil else { return }
    phase = .done
    await save(.finished)
  }

  /// "Run set-up again" in Settings.
  public func restart() async {
    phase = .step(.notice)
    await save(FirstRunProgress())
  }

  private func save(_ progress: FirstRunProgress) async {
    do {
      try await settingsRepository.setFirstRunProgress(progress)
    } catch let repositoryError {
      error = repositoryError
    }
  }
}
