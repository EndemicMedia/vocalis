import Foundation
import VocalisContracts

/// Speech recognition permission, separate from the microphone's.
public protocol SpeechRecognitionAuthorizing: Sendable {
  /// Reading it never prompts.
  func permission() -> MicrophonePermission
  /// Prompts when undetermined.
  func requestPermission() async -> MicrophonePermission
}

/// Whether speech input can start (`20`, states `talk-permission-ask`,
/// `talk-permission-denied` and `talk-recognizer-missing`).
public enum SpeechReadiness: Hashable, Sendable {
  case ready
  /// Explain, then call ``SpeechAccess/request(for:)``.
  case needsPermission
  case microphoneDenied
  case recognitionDenied
  case languageUnsupported(LanguageTag)
  case recognizerUnavailable
}

/// The permission flow. Prompts happen only in ``request(for:)`` (FR-020).
public struct SpeechAccess: Sendable {
  private let capture: any AudioCaptureService
  private let authorizer: any SpeechRecognitionAuthorizing
  private let recognizer: any StreamingSpeechRecognizer

  public init(
    capture: any AudioCaptureService,
    authorizer: any SpeechRecognitionAuthorizing,
    recognizer: any StreamingSpeechRecognizer
  ) {
    self.capture = capture
    self.authorizer = authorizer
    self.recognizer = recognizer
  }

  /// Never prompts.
  public func readiness(for language: LanguageTag) async -> SpeechReadiness {
    Self.readiness(
      microphone: await capture.permission, recognition: authorizer.permission(),
      availability: recognizer.availability(for: language), language: language)
  }

  /// Microphone first; recognition is not asked for when that is refused.
  public func request(for language: LanguageTag) async -> SpeechReadiness {
    if await capture.requestPermission() == .granted {
      _ = await authorizer.requestPermission()
    }
    return await readiness(for: language)
  }

  static func readiness(
    microphone: MicrophonePermission, recognition: MicrophonePermission,
    availability: RecognizerAvailability, language: LanguageTag
  ) -> SpeechReadiness {
    if microphone == .denied { return .microphoneDenied }
    if recognition == .denied { return .recognitionDenied }
    if availability == .unsupported { return .languageUnsupported(language) }
    if microphone == .undetermined || recognition == .undetermined { return .needsPermission }
    return availability == .available ? .ready : .recognizerUnavailable
  }
}
