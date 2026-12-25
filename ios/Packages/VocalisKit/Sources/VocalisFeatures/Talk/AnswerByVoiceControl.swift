import Foundation
import VocalisConversation

/// What the "Answer by voice" button does (`20` section 8). A long press only
/// starts; letting go then counts as the tap that ends.
enum AnswerByVoiceControl {
  static let holdDuration: TimeInterval = 0.4

  static func tap(isCapturing: Bool) -> SessionEvent {
    isCapturing ? .turnClosed : .answerByVoice
  }

  static func longPress(isCapturing: Bool) -> SessionEvent? {
    isCapturing ? nil : .answerByVoice
  }
}
