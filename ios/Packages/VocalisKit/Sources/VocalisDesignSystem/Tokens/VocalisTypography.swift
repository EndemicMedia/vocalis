import SwiftUI

/// Type scale. Every token maps to a SwiftUI text style, so text follows
/// Dynamic Type through the accessibility sizes (NFR-030, NFR-032).
///
/// Never replace these with fixed point sizes and never cap the scaling.
public enum VocalisTypography: String, Sendable, CaseIterable {
  /// Large screen titles.
  case largeTitle

  /// Screen and section titles.
  case title

  /// Card and group headings.
  case headline

  /// Default reading text.
  case body

  /// Emphasized body text, such as button labels.
  case bodyEmphasized

  /// Secondary text and short helper lines.
  case callout

  /// Footnotes and metadata. Smallest supported size.
  case footnote

  /// Text that the user composes or that is spoken aloud. Larger than body.
  case communication

  /// The word of a reading, "Negative" or "Formal". Rounded design.
  case reading

  /// What was said, and messages.
  case caption

  /// Show large. ``largeTitle`` scaled 2.5 times; use `vocalisFont(_:)` to get
  /// the scaled size, ``font`` alone is the unscaled fallback.
  case display

  /// The SwiftUI text style that drives scaling.
  public var textStyle: Font.TextStyle {
    switch self {
    case .largeTitle, .display: .largeTitle
    case .title: .title
    case .reading: .title2
    case .caption: .title3
    case .headline: .headline
    case .body, .bodyEmphasized: .body
    case .callout: .callout
    case .footnote: .footnote
    case .communication: .title2
    }
  }

  /// Font weight.
  public var weight: Font.Weight {
    switch self {
    case .largeTitle, .title, .reading, .display: .bold
    case .headline, .bodyEmphasized: .semibold
    case .body, .callout, .footnote, .communication, .caption: .regular
    }
  }

  /// Point size at the default Dynamic Type setting (Large) on iPadOS. Used
  /// for documentation and the minimum-size test; the rendered size scales.
  public var basePointSize: Double {
    switch self {
    case .largeTitle: 34
    case .title: 28
    case .headline, .body, .bodyEmphasized: 17
    case .callout: 16
    case .footnote: 13
    case .communication, .reading: 22
    case .caption: 20
    case .display: 86
    }
  }

  /// Font design. Only ``reading`` is rounded.
  public var design: Font.Design {
    self == .reading ? .rounded : .default
  }

  /// Dynamic Type font for this token.
  public var font: Font {
    Font.system(textStyle, design: design, weight: weight)
  }
}
