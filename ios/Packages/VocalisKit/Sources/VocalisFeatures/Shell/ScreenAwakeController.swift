#if canImport(UIKit)
  import UIKit
#endif

/// Keeps the screen on while a conversation listens and puts the system's
/// choice back afterwards.
@MainActor
public final class ScreenAwakeController {
  private let read: () -> Bool
  private let write: (Bool) -> Void
  private var valueToRestore: Bool?

  public init(read: @escaping () -> Bool, write: @escaping (Bool) -> Void) {
    self.read = read
    self.write = write
  }

  #if canImport(UIKit)
    /// The device's idle timer: the screen dims and locks when it is on.
    public static var system: ScreenAwakeController {
      ScreenAwakeController(
        read: { UIApplication.shared.isIdleTimerDisabled },
        write: { UIApplication.shared.isIdleTimerDisabled = $0 })
    }
  #endif

  public func keepAwake(_ awake: Bool) {
    if awake {
      guard valueToRestore == nil else { return }
      valueToRestore = read()
      write(true)
    } else if let previous = valueToRestore {
      valueToRestore = nil
      write(previous)
    }
  }
}
