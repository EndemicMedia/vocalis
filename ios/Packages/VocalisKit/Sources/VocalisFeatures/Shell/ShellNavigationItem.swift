import VocalisContracts
import VocalisDesignSystem

/// Presentation data of one tab or sidebar item.
///
/// Built from an ``AppDestination`` and the shell string table, so the view
/// holds no literal text and the mapping is testable without SwiftUI.
public struct ShellNavigationItem: Equatable, Identifiable, Sendable {
  /// Destination this item opens.
  public let destination: AppDestination

  /// Visible and spoken title.
  public let title: String

  /// Accessibility hint that says what activating the item does.
  public let hint: String

  /// Title of the destination's root screen.
  public let screenTitle: String

  /// SF Symbol name. Decorative: the title is always shown with it.
  public let systemImage: String

  /// Accessibility identifier of the item (`tab-<destination>`).
  public let tabIdentifier: String

  /// Accessibility identifier of the destination's root screen
  /// (`screen-<destination>`).
  public let screenIdentifier: String

  public var id: String {
    destination.id
  }

  /// Creates the item for `destination` with strings from `strings`.
  public init(destination: AppDestination, strings: ShellStrings = .current) {
    self.destination = destination
    self.title = strings.tabTitle(for: destination)
    self.hint = strings.tabHint(for: destination)
    self.screenTitle = strings.screenTitle(for: destination)
    self.systemImage = Self.systemImage(for: destination)
    self.tabIdentifier = ShellAccessibilityID.tab(destination)
    self.screenIdentifier = ShellAccessibilityID.screen(destination)
  }

  /// Items for `destinations`, in the given order.
  public static func items(
    for destinations: [AppDestination], strings: ShellStrings = .current
  ) -> [ShellNavigationItem] {
    destinations.map { ShellNavigationItem(destination: $0, strings: strings) }
  }

  /// SF Symbol of `destination`.
  public static func systemImage(for destination: AppDestination) -> String {
    switch destination {
    case .communicate: "text.bubble"
    case .phrases: "text.quote"
    case .history: "clock.arrow.circlepath"
    case .personalize: "slider.horizontal.3"
    case .settings: "gearshape"
    }
  }
}
