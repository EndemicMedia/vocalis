import VocalisContracts

/// Visual tokens for a status severity: color plus icon. Views must show the
/// icon and a text message along with the color, never the color alone
/// (NFR-036, FR-096).
public struct VocalisStatusStyle: Sendable, Equatable {
  /// Color role for the icon and text.
  public let color: VocalisColor

  /// SF Symbol name for the icon. Decorative when text is shown next to it.
  public let symbolName: String

  /// Style for a severity.
  public static func style(for severity: StatusSeverity) -> VocalisStatusStyle {
    switch severity {
    case .info:
      VocalisStatusStyle(color: .statusInfo, symbolName: "info.circle.fill")
    case .success:
      VocalisStatusStyle(color: .statusSuccess, symbolName: "checkmark.circle.fill")
    case .warning:
      VocalisStatusStyle(color: .statusWarning, symbolName: "exclamationmark.triangle.fill")
    case .error:
      VocalisStatusStyle(color: .statusError, symbolName: "xmark.octagon.fill")
    }
  }
}
