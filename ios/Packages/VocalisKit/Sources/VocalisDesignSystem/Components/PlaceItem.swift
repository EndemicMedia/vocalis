import VocalisContracts

/// How the place switcher is laid out (section 4.2).
public enum SwitcherStyle: Sendable, CaseIterable {
  /// Regular width: a vertical capsule on the leading edge.
  case rail
  /// Compact width: a capsule along the bottom.
  case capsule
  /// Accessibility text sizes, tall window: two by two.
  case grid
  /// Accessibility text sizes, short window: a column on the leading edge.
  case side
}

/// One place of the canvas as the switcher draws it.
public struct PlaceItem: Sendable, Equatable, Identifiable {
  public let destination: AppDestination
  public let title: String
  /// SF Symbol, always shown beside the title.
  public let symbolName: String

  public var id: AppDestination { destination }

  public init(destination: AppDestination, title: String, symbolName: String) {
    self.destination = destination
    self.title = title
    self.symbolName = symbolName
  }

  /// The four places, in order. ``AppDestination/personalize`` is not one of
  /// them; it moves into Settings (UI0-4).
  public static let destinations: [AppDestination] = [
    .communicate, .phrases, .history, .settings,
  ]

  /// The four places with their names and symbols.
  public static func standard(strings: CanvasStrings = CanvasStrings()) -> [PlaceItem] {
    destinations.map { destination in
      PlaceItem(
        destination: destination,
        title: strings.placeTitle(destination),
        symbolName: symbolName(for: destination))
    }
  }

  static func symbolName(for destination: AppDestination) -> String {
    switch destination {
    case .communicate: "bubble.left"
    case .phrases: "square.grid.2x2"
    case .history: "clock"
    case .personalize, .settings: "slider.horizontal.3"
    }
  }
}
