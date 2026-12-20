import VocalisContracts
import VocalisDesignSystem

/// Text, symbol and identifiers of the placeholder screen of one destination.
///
/// Built from the shell string table, so the views hold no literal text and
/// the mapping is testable without SwiftUI. Replaced destination by
/// destination as the real screens land (V2 and later).
public struct PlaceholderContent: Equatable, Sendable {
  /// Destination the placeholder stands in for.
  public let destination: AppDestination

  /// Screen title, shown as the navigation title.
  public let title: String

  /// Short description of what the destination will offer.
  public let body: String

  /// Shared "coming in a future version" line.
  public let comingSoon: String

  /// SF Symbol that illustrates the destination. Decorative.
  public let systemImage: String

  /// Accessibility identifier of the body text.
  public let bodyIdentifier: String

  /// Accessibility identifier of the "coming soon" line.
  public let comingSoonIdentifier: String

  /// Creates the content of `destination` with strings from `strings`.
  public init(destination: AppDestination, strings: ShellStrings = .current) {
    self.destination = destination
    self.title = strings.screenTitle(for: destination)
    self.body = strings.placeholderBody(for: destination)
    self.comingSoon = strings.string(ShellStringKey.comingSoon)
    self.systemImage = ShellNavigationItem.systemImage(for: destination)
    self.bodyIdentifier = ShellAccessibilityID.placeholderBody(destination)
    self.comingSoonIdentifier = ShellAccessibilityID.placeholderComingSoon
  }
}
