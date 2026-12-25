#if DEBUG
  import Foundation
  import VocalisContracts

  /// Launch-environment hooks that script the deterministic expansion fakes
  /// (V4-T12).
  ///
  /// This mirrors ``UITestTTSConfiguration``: the app's test composition builds
  /// `FakeExpansionService` from this configuration so UI tests can script
  /// candidate, partial, empty, timeout, unavailable, malformed and hanging
  /// responses per launch. No production code reads these keys.
  ///
  /// Keys:
  /// - `VOCALIS_UITEST_EXPANSION_SCRIPT`: comma-separated script steps consumed
  ///   FIFO by the fake service. A step is either an ``ExpansionFixtures``
  ///   fragment id (`en-everyday-water`, `pt-partial-mixed`, ...) or one of the
  ///   scenario tokens `empty`, `timeout`, `unavailable`, `malformed`,
  ///   `generation-failure` or `hang`. Unknown tokens are ignored.
  /// - `VOCALIS_UITEST_EXPANSION_MODEL`: `none` makes results carry no model
  ///   metadata; every other value (the default) attaches
  ///   ``ExpansionFixtures/modelMetadata``.
  ///
  /// With no environment set the script is empty, so the fake returns an empty
  /// candidate list, exactly like its own default.
  public struct UITestExpansionConfiguration: Sendable {
    /// One scripted expansion outcome.
    public enum Step: Hashable, Sendable {
      /// Return the candidates of the named fragment fixture.
      case fragment(String)

      /// Return no candidate.
      case empty

      /// Throw ``ExpansionError/timedOut``.
      case timeout

      /// Throw ``ExpansionError/modelUnavailable``.
      case unavailable

      /// Throw ``ExpansionError/malformedOutput``.
      case malformed

      /// Throw ``ExpansionError/generationFailed``.
      case generationFailure

      /// Hang until the request is cancelled.
      case hang

      /// Raw token that selects this step in the launch environment.
      public var token: String {
        switch self {
        case .fragment(let id):
          return id
        case .empty:
          return "empty"
        case .timeout:
          return "timeout"
        case .unavailable:
          return "unavailable"
        case .malformed:
          return "malformed"
        case .generationFailure:
          return "generation-failure"
        case .hang:
          return "hang"
        }
      }

      /// Step for a scenario token, or `nil` when `token` is not one.
      public init?(scenarioToken token: String) {
        switch token {
        case "empty": self = .empty
        case "timeout": self = .timeout
        case "unavailable": self = .unavailable
        case "malformed": self = .malformed
        case "generation-failure": self = .generationFailure
        case "hang": self = .hang
        default: return nil
        }
      }
    }

    /// Script key.
    public static let scriptKey = "VOCALIS_UITEST_EXPANSION_SCRIPT"

    /// Model metadata key.
    public static let modelKey = "VOCALIS_UITEST_EXPANSION_MODEL"

    /// Value of ``modelKey`` that suppresses model metadata.
    public static let noModelValue = "none"

    private let environment: [String: String]

    /// Creates a configuration.
    ///
    /// - Parameter environment: Launch environment to read. Defaults to the
    ///   process environment; tests pass explicit dictionaries.
    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
      self.environment = environment
    }

    /// Configuration of the running process.
    public static var current: UITestExpansionConfiguration {
      UITestExpansionConfiguration()
    }

    /// Parsed script steps, in consumption order.
    public var steps: [Step] {
      guard let raw = environment[Self.scriptKey] else { return [] }
      return raw.split(separator: ",").compactMap { part in
        let token = part.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else { return nil }
        if let scenario = Step(scenarioToken: token) {
          return scenario
        }
        if ExpansionFixtures.fragment(id: token) != nil {
          return .fragment(token)
        }
        return nil
      }
    }

    /// `true` unless ``modelKey`` explicitly selects ``noModelValue``.
    public var includesModelMetadata: Bool {
      let raw = environment[Self.modelKey]?.trimmingCharacters(in: .whitespacesAndNewlines)
      return raw?.lowercased() != Self.noModelValue
    }

    /// Model metadata attached to successful results, or `nil`.
    public var modelMetadata: LLMModelMetadata? {
      includesModelMetadata ? ExpansionFixtures.modelMetadata : nil
    }

    /// Responses to queue on the fake service, in order.
    public var scriptedResponses: [FakeExpansionResponse] {
      steps.map { step in
        switch step {
        case .fragment(let id):
          guard let fixture = ExpansionFixtures.fragment(id: id) else {
            return .candidates([])
          }
          return ExpansionFixtures.expansionResponse(for: fixture)
        case .empty:
          return .candidates([])
        case .timeout:
          return .failure(.timedOut)
        case .unavailable:
          return .failure(.modelUnavailable)
        case .malformed:
          return .failure(.malformedOutput)
        case .generationFailure:
          return .failure(.generationFailed)
        case .hang:
          return .hang
        }
      }
    }

    /// Creates the scripted fake expansion service for this launch.
    public func makeExpansionService() -> FakeExpansionService {
      FakeExpansionService(modelMetadata: modelMetadata, responses: scriptedResponses)
    }
  }
#endif
