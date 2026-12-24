import VocalisContracts

#if canImport(FoundationModels)
  import Foundation
  import FoundationModels

  /// Apple's on-device system model. The only file that imports the framework.
  ///
  /// Guardrails are `permissiveContentTransformations`: the app rewrites and
  /// labels what people actually said, which can be tense or blunt, and that
  /// setting applies to plain text answers only. The model may still refuse in
  /// prose, which the strict parsers above discard.
  ///
  /// Errors are matched as `LanguageModelSession.GenerationError` (iOS 26).
  /// Anything else, including newer error types, is a plain failure.
  @available(iOS 26.0, macOS 26.0, *)
  struct FoundationModelsTextGenerator: OnDeviceTextGenerating {
    private var model: SystemLanguageModel {
      SystemLanguageModel(guardrails: .permissiveContentTransformations)
    }

    func availability(for language: LanguageTag?) -> OnDeviceModelAvailability {
      let model = model
      switch model.availability {
      case .available:
        if let language, !model.supportsLocale(Locale(identifier: language.rawValue)) {
          return .unavailable(.unsupportedLanguage)
        }
        return .available
      case .unavailable(let reason):
        switch reason {
        case .deviceNotEligible: return .unavailable(.deviceNotEligible)
        case .appleIntelligenceNotEnabled: return .unavailable(.appleIntelligenceOff)
        case .modelNotReady: return .unavailable(.modelNotReady)
        @unknown default: return .unavailable(.other)
        }
      }
    }

    func generate(_ request: OnDeviceTextRequest) async throws -> String {
      // A new session per call: nothing is carried from one request to the
      // next, and two calls never share a session.
      let session = LanguageModelSession(model: model, instructions: request.instructions)
      let options = GenerationOptions(
        temperature: request.temperature, maximumResponseTokens: request.maximumTokens)
      do {
        return try await session.respond(to: request.prompt, options: options).content
      } catch let error as LanguageModelSession.GenerationError {
        switch error {
        case .guardrailViolation, .refusal:
          throw OnDeviceTextError.refused
        case .assetsUnavailable:
          throw OnDeviceTextError.unavailable(.modelNotReady)
        case .unsupportedLanguageOrLocale:
          throw OnDeviceTextError.unavailable(.unsupportedLanguage)
        case .exceededContextWindowSize:
          throw OnDeviceTextError.tooLong
        default:
          throw OnDeviceTextError.failed
        }
      } catch is CancellationError {
        throw CancellationError()
      } catch {
        throw OnDeviceTextError.failed
      }
    }
  }
#endif
