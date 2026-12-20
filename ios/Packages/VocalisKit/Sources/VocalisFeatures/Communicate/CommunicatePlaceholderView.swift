import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Placeholder root screen of the Communicate destination, until the real screen
/// lands. See ``DestinationPlaceholderView`` for layout and identifiers.
public struct CommunicatePlaceholderView<Accessory: View>: View {
  private let strings: ShellStrings
  private let screenIdentifier: String?
  private let accessory: Accessory

  /// Creates the screen.
  ///
  /// - Parameters:
  ///   - strings: String source. Defaults to the system language.
  ///   - screenIdentifier: Identifier for the whole screen, or `nil` when the
  ///     host already sets `screen-communicate`.
  ///   - accessory: Extra content below the text.
  public init(
    strings: ShellStrings = .current,
    screenIdentifier: String? = nil,
    @ViewBuilder accessory: () -> Accessory
  ) {
    self.strings = strings
    self.screenIdentifier = screenIdentifier
    self.accessory = accessory()
  }

  public var body: some View {
    DestinationPlaceholderView(
      content: PlaceholderContent(destination: .communicate, strings: strings),
      screenIdentifier: screenIdentifier
    ) {
      accessory
    }
  }
}

extension CommunicatePlaceholderView where Accessory == EmptyView {
  /// Creates the screen without extra content.
  public init(strings: ShellStrings = .current, screenIdentifier: String? = nil) {
    self.init(strings: strings, screenIdentifier: screenIdentifier) { EmptyView() }
  }
}
