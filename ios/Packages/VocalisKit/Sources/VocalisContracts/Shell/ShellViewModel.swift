/// Navigation and status state of the app shell.
///
/// The shell root (`VocalisShellView`, V1-T03) drives tab and sidebar
/// selection from ``selectedDestination`` and shows the status banner from
/// ``statusPresenter``. Destination views and UI tests reach the shell only
/// through this protocol, never through a concrete type.
///
/// Conformers are main-actor classes. App and feature implementations should
/// be `@Observable`, so SwiftUI tracks reads made through `any ShellViewModel`.
/// Fakes live in `VocalisTestSupport` (`FakeShellViewModel`).
///
/// Default behavior from the protocol extension:
/// - ``destinations`` is `AppDestination.allCases`, in display order.
/// - ``select(_:)`` changes ``selectedDestination`` only to a destination in
///   ``destinations``, and ignores any other.
/// - ``goHome()`` selects ``AppDestination/home``.
@MainActor
public protocol ShellViewModel: AnyObject, Sendable {
  /// Destinations the shell offers, in display order. Must contain
  /// ``AppDestination/home``.
  var destinations: [AppDestination] { get }

  /// Destination on screen now. Starts at ``AppDestination/home``.
  ///
  /// Views change it through ``select(_:)``. A SwiftUI selection binding uses
  /// this getter and calls ``select(_:)`` as its setter.
  var selectedDestination: AppDestination { get set }

  /// Shell-level status and error display.
  var statusPresenter: any StatusPresenter { get }

  /// Shows `destination` when it is in ``destinations``; otherwise does
  /// nothing.
  func select(_ destination: AppDestination)
}

extension ShellViewModel {
  /// All destinations, in display order.
  public var destinations: [AppDestination] {
    AppDestination.allCases
  }

  /// Sets ``selectedDestination`` to `destination` when it is in
  /// ``destinations``.
  public func select(_ destination: AppDestination) {
    guard destinations.contains(destination) else {
      return
    }
    selectedDestination = destination
  }

  /// Whether `destination` is on screen now.
  public func isSelected(_ destination: AppDestination) -> Bool {
    selectedDestination == destination
  }

  /// Returns to ``AppDestination/home``.
  public func goHome() {
    select(.home)
  }
}
