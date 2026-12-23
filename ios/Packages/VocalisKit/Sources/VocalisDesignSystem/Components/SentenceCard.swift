import SwiftUI

/// An extra action of a card's More menu.
public struct SentenceAction: Identifiable {
  public let id: String
  public let title: String
  public let symbolName: String
  public let action: @MainActor () -> Void

  public init(
    id: String, title: String, symbolName: String, action: @escaping @MainActor () -> Void
  ) {
    self.id = id
    self.title = title
    self.symbolName = symbolName
    self.action = action
  }
}

/// A sentence with Speak (or Show large), Copy and More (section 6.2.7).
///
/// Speak is enabled as soon as the card exists; a note may arrive later. Copy
/// never speaks: the caller copies and then sets `isCopied`.
public struct SentenceCard: View {
  private let model: SentenceCardModel
  private let primary: SentencePrimary
  private let strings: CanvasStrings
  private let onSpeak: @MainActor () -> Void
  private let onCopy: @MainActor () -> Void
  private let more: [SentenceAction]

  /// - Parameter onSpeak: Speaks, or opens Show large when `primary` says so.
  public init(
    model: SentenceCardModel,
    primary: SentencePrimary = .speak,
    strings: CanvasStrings = CanvasStrings(),
    more: [SentenceAction] = [],
    onSpeak: @escaping @MainActor () -> Void,
    onCopy: @escaping @MainActor () -> Void
  ) {
    self.model = model
    self.primary = primary
    self.strings = strings
    self.more = more
    self.onSpeak = onSpeak
    self.onCopy = onCopy
  }

  public var body: some View {
    let shape = RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous)
    VStack(alignment: .leading, spacing: VocalisSpacing.s) {
      words
      ViewThatFits(in: .horizontal) {
        HStack(spacing: VocalisSpacing.xs) { buttons }
        VStack(alignment: .leading, spacing: VocalisSpacing.xs) { buttons }
      }
    }
    .vocalisPadding(VocalisSpacing.m)
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisSurface(.card, in: shape)
    .overlay {
      if model.isPicked {
        shape
          .strokeBorder(VocalisColor.primary.color, lineWidth: 2.5)
          .allowsHitTesting(false)
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(model.isPicked ? .isSelected : [])
    .accessibilityIdentifier(CanvasAccessibilityID.sentence(model.id))
    .onChange(of: model.isCopied) { _, copied in
      if copied {
        AccessibilityNotification.Announcement(strings.string(CanvasStringKey.copied)).post()
      }
    }
  }

  private var words: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .firstTextBaseline) {
          sourceText
          Spacer(minLength: VocalisSpacing.m)
          noteText
        }
        VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
          sourceText
          noteText
        }
      }
      Text(model.text)
        .vocalisFont(.communication)
        .foregroundStyle(VocalisColor.textPrimary.color)
        .fixedSize(horizontal: false, vertical: true)
    }
    .accessibilityElement(children: .combine)
    .accessibilityAction { onSpeak() }
    .accessibilityAction(named: Text(strings.string(CanvasStringKey.copy))) { onCopy() }
  }

  private var sourceText: some View {
    Text(strings.sourceTitle(model.source))
      .vocalisFont(.headline)
      .foregroundStyle(VocalisColor.textSecondary.color)
  }

  @ViewBuilder
  private var noteText: some View {
    if let note = model.note {
      Text(note)
        .vocalisFont(.callout)
        .foregroundStyle(VocalisColor.textSecondary.color)
    }
  }

  @ViewBuilder
  private var buttons: some View {
    let isOwn = model.source == .yourWords
    VocalisButton(model.isFilled ? .filled : .plain, action: onSpeak) {
      label(
        strings.string(primary == .speak ? CanvasStringKey.speak : CanvasStringKey.showLarge),
        primary == .speak ? "speaker.wave.2" : "arrow.up.left.and.arrow.down.right")
    }
    .accessibilityInputLabels(
      primary == .speak
        ? [strings.speakInputLabel(isOwn: isOwn), strings.string(CanvasStringKey.speak)]
        : [strings.string(CanvasStringKey.showLarge)]
    )
    .accessibilityIdentifier(CanvasAccessibilityID.sentenceSpeak(model.id))

    VocalisButton(.plain, action: onCopy) {
      label(
        strings.string(model.isCopied ? CanvasStringKey.copied : CanvasStringKey.copy),
        model.isCopied ? "checkmark" : "doc.on.doc")
    }
    .accessibilityInputLabels([
      strings.copyInputLabel(isOwn: isOwn), strings.string(CanvasStringKey.copy),
    ])
    .accessibilityIdentifier(CanvasAccessibilityID.sentenceCopy(model.id))

    if !more.isEmpty {
      Menu {
        ForEach(more) { item in
          Button(action: item.action) {
            Label(item.title, systemImage: item.symbolName)
          }
        }
      } label: {
        label(strings.string(CanvasStringKey.more), "ellipsis")
          .vocalisFont(.bodyEmphasized)
          .frame(
            minWidth: VocalisTouchTarget.minimum, minHeight: VocalisTouchTarget.primary
          )
          .contentShape(Rectangle())
      }
      .accessibilityInputLabels([
        strings.moreInputLabel(isOwn: isOwn), strings.string(CanvasStringKey.more),
      ])
      .accessibilityIdentifier(CanvasAccessibilityID.sentenceMore(model.id))
    }
  }

  private func label(_ title: String, _ symbolName: String) -> some View {
    HStack(spacing: VocalisSpacing.xs) {
      Image(systemName: symbolName).accessibilityHidden(true)
      Text(title).fixedSize(horizontal: false, vertical: true)
    }
  }
}
