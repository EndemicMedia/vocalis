/// Stable accessibility identifiers of the output card (V3-T04).
///
/// UI tests (E2E-03) find the card and its controls through these values, so
/// they never change after the V3 freeze of this screen. The spoken text is
/// always present as text, also while speaking and after a failure
/// (NFR-034).
public enum OutputCardAccessibilityID {
  /// Card container.
  public static let card = "output-card"

  /// Visible status text and icon ("Speaking", "Paused", "Could not speak").
  public static let status = "output-status"

  /// Spoken text, or the empty-state prompt before the first utterance.
  public static let text = "output-text"

  /// Inline error text shown after a failure.
  public static let error = "output-error"

  /// Stop control.
  public static let stop = "output-stop"

  /// Replay control; also retries after a failure.
  public static let replay = "output-replay"
}
