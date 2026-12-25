import SwiftUI

/// The status frame, "How it is going" (section 6.2.2): one static element and
/// one button. Readings take no closure, so they cannot be made tappable.
public struct ConversationStatus: View {
  private let hearing: HearingState
  private let readings: [Reading]
  private let showsReadings: Bool
  private let level: Double
  private let isCompact: Bool
  private let strings: CanvasStrings
  private let onWhy: @MainActor () -> Void

  @Environment(\.vocalisAccessibility) private var accessibility
  @Environment(\.dynamicTypeSize) private var typeSize

  /// Fixed columns side by side, so a longer word moves nothing.
  @ScaledMetric(relativeTo: .title3) private var hearingWidth: CGFloat = 240
  @ScaledMetric(relativeTo: .title2) private var readingWidth: CGFloat = 144
  @State private var width = CGFloat.zero

  /// - Parameters:
  ///   - showsReadings: false in Show less.
  ///   - level: sound level from 0 to 1, drawn while listening.
  ///   - isCompact: one line, with the tone as the only reading (Focus).
  public init(
    hearing: HearingState,
    readings: [Reading] = [],
    showsReadings: Bool = true,
    level: Double = 0,
    isCompact: Bool = false,
    strings: CanvasStrings = CanvasStrings(),
    onWhy: @escaping @MainActor () -> Void
  ) {
    self.hearing = hearing
    self.readings = readings
    self.showsReadings = showsReadings
    self.level = level
    self.isCompact = isCompact
    self.strings = strings
    self.onWhy = onWhy
  }

  /// No conversation: the frame has no title and no readings.
  private var hasConversation: Bool { hearing != .notListening }

  private var readingsVisible: Bool { hasConversation && showsReadings }

  public var body: some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.status, style: .continuous)
    content
      .vocalisPadding(isCompact ? VocalisSpacing.s : VocalisSpacing.m)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(VocalisColor.statusFill.color, in: shape)
      .overlay {
        shape
          .strokeBorder(
            (accessibility.increaseContrast ? VocalisColor.border : .statusFrame).color,
            lineWidth: VocalisBorderWidth.strong
          )
          .allowsHitTesting(false)
      }
      .accessibilityElement(children: .contain)
  }

  @ViewBuilder
  private var content: some View {
    if isCompact {
      // One view at every text size: `ViewThatFits` would swap in another one,
      // which the Dynamic Type audit reports as text that does not scale.
      let horizontal = !typeSize.isAccessibilitySize
      let layout =
        horizontal
        ? AnyLayout(HStackLayout(spacing: VocalisSpacing.m))
        : AnyLayout(VStackLayout(alignment: .leading, spacing: VocalisSpacing.s))
      layout {
        summary(horizontal: horizontal)
        why
      }
    } else {
      // As above: the width picks the layout, so the views stay the same ones.
      let horizontal = !typeSize.isAccessibilitySize && width >= rowWidth
      let layout =
        horizontal
        ? AnyLayout(HStackLayout(spacing: VocalisSpacing.m))
        : AnyLayout(VStackLayout(alignment: .leading, spacing: VocalisSpacing.s))
      layout {
        summary(horizontal: horizontal)
        why.fixedSize(horizontal: horizontal, vertical: false)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
    }
  }

  /// What the state, two readings and "Why?" need to stand side by side, with
  /// the state wrapped to three quarters of its usual width.
  private var rowWidth: CGFloat { hearingWidth * 0.75 + readingWidth * 2 + 130 }

  /// Everything that is information: one element, static text, no button.
  private func summary(horizontal: Bool) -> some View {
    Group {
      if isCompact {
        line(horizontal: horizontal)
      } else {
        fullSummary(horizontal: horizontal)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      strings.statusSummary(
        hearing: hearing, readings: readingsVisible ? readings : nil)
    )
    .accessibilityAddTraits(.isStaticText)
    .accessibilityIdentifier(CanvasAccessibilityID.status)
  }

  private func line(horizontal: Bool) -> some View {
    let layout =
      horizontal
      ? AnyLayout(HStackLayout(spacing: VocalisSpacing.s))
      : AnyLayout(VStackLayout(alignment: .leading, spacing: VocalisSpacing.xxs))
    return layout {
      HStack(spacing: VocalisSpacing.xs) {
        hearingMark
        text(
          "\(strings.hearingTitle(hearing)). \(strings.hearingNotice(hearing))", .callout,
          .textPrimary)
      }
      if readingsVisible, let tone = readings.first(where: { $0.kind == .tone }) {
        text(
          "\(strings.readingLabel(tone)): \(strings.readingWord(tone.value))", .callout,
          .textPrimary)
      }
    }
  }

  private func fullSummary(horizontal: Bool) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xs) {
      if hasConversation {
        header
      }
      let layout =
        horizontal
        ? AnyLayout(HStackLayout(alignment: .top, spacing: VocalisSpacing.l))
        : AnyLayout(VStackLayout(alignment: .leading, spacing: VocalisSpacing.s))
      layout {
        hearingItem
          .frame(maxWidth: horizontal ? hearingWidth : nil, alignment: .leading)
        if readingsVisible {
          if readings.isEmpty {
            text(strings.string(CanvasStringKey.notEnoughWords), .callout, .textPrimary)
              .frame(width: horizontal ? readingWidth * 2 : nil, alignment: .leading)
          } else {
            ForEach(readings) { reading in
              readingItem(reading)
                .frame(width: horizontal ? readingWidth : nil, alignment: .leading)
            }
          }
        }
      }
    }
  }

  private var header: some View {
    VStack(alignment: .leading, spacing: 0) {
      text(strings.string(CanvasStringKey.statusTitle), .headline, .textPrimary)
      if readingsVisible {
        text(strings.string(CanvasStringKey.statusSubtitle), .callout, .textSecondary)
      }
    }
  }

  private var hearingItem: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
      HStack(spacing: VocalisSpacing.xs) {
        hearingMark
        text(strings.hearingTitle(hearing), .caption, .textPrimary).bold()
      }
      // The notice another person can read. Never shortened.
      text(strings.hearingNotice(hearing), .callout, .textPrimary)
    }
  }

  @ViewBuilder
  private var hearingMark: some View {
    switch hearing {
    case .listening, .listeningToYou, .live:
      LevelMark(level: level)
    case .speaking:
      Image(systemName: "speaker.wave.2").accessibilityHidden(true)
    case .paused:
      Image(systemName: "pause.fill").accessibilityHidden(true)
    case .notListening:
      Image(systemName: "mic").accessibilityHidden(true)
    }
  }

  private func readingItem(_ reading: Reading) -> some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
      text(strings.readingLabel(reading), .callout, .textSecondary)
      HStack(spacing: VocalisSpacing.xs) {
        ReadingGlyph(value: reading.value)
        text(strings.readingWord(reading.value), .reading, .textPrimary)
      }
    }
    .vocalisAnimation(.calm, value: reading.value)
  }

  @ViewBuilder
  private var why: some View {
    if readingsVisible && !readings.isEmpty {
      VocalisButton(.outline, size: .regular, action: onWhy) {
        Text(strings.string(CanvasStringKey.why))
      }
      .accessibilityIdentifier(CanvasAccessibilityID.statusWhy)
    }
  }

  private func text(
    _ value: String, _ font: VocalisTypography, _ color: VocalisColor
  ) -> some View {
    Text(value)
      .vocalisFont(font)
      .foregroundStyle(color.color)
      .fixedSize(horizontal: false, vertical: true)
  }
}

/// Five bars following the sound level. Still under Reduce Motion and Dim
/// Flashing Lights. The word beside it carries the state.
public struct LevelMark: View {
  @Environment(\.vocalisAccessibility) private var accessibility
  @ScaledMetric(relativeTo: .title3) private var height: CGFloat = 22

  private let level: Double

  public init(level: Double) {
    self.level = level
  }

  private var isStill: Bool {
    accessibility.reduceMotion || accessibility.dimFlashingLights
  }

  /// Small steps, so the mark changes little and seldom.
  private var step: Double {
    isStill ? 0.75 : (min(max(level, 0), 1) * 4).rounded() / 4
  }

  public var body: some View {
    let shape: [Double] = [0.4, 0.8, 0.55, 1, 0.45]
    HStack(alignment: .center, spacing: 3) {
      ForEach(shape.indices, id: \.self) { index in
        Capsule()
          .fill(VocalisColor.textPrimary.color)
          .frame(width: 3, height: height * (0.25 + 0.75 * shape[index] * step))
      }
    }
    .frame(height: height)
    .accessibilityHidden(true)
  }
}
