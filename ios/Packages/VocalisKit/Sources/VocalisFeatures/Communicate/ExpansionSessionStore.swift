import VocalisContracts

/// Keeps the Communicate view model alive while its view is not.
///
/// The shell rebuilds a destination's view when the user switches places or a
/// window changes size class. Without an owner outside the view, typed text and
/// suggestions would be lost. There is one view model per speech service, which
/// is one per app process in the live composition.
@MainActor
public final class ExpansionSessionStore {
  /// Store the app's destination views use.
  public static let shared = ExpansionSessionStore()

  private struct Session {
    /// Held so that its identity, the key, cannot be reused.
    let ttsService: any TTSService
    let viewModel: ExpansionViewModel
  }

  private var sessions: [ObjectIdentifier: Session] = [:]

  public init() {}

  /// The view model that belongs to `ttsService`, created on first use.
  /// A speech service without reference identity gets a new one every time.
  public func viewModel(
    expansionService: any ExpansionService,
    candidateSaving: any CandidateSaving,
    ttsService: any TTSService
  ) -> ExpansionViewModel {
    let isReference = type(of: ttsService) is AnyClass
    let key = ObjectIdentifier(ttsService as AnyObject)
    if isReference, let session = sessions[key] {
      return session.viewModel
    }
    let viewModel = ExpansionViewModel(
      expansionService: expansionService,
      candidateSaving: candidateSaving,
      ttsService: ttsService
    )
    if isReference {
      sessions[key] = Session(ttsService: ttsService, viewModel: viewModel)
    }
    return viewModel
  }
}
