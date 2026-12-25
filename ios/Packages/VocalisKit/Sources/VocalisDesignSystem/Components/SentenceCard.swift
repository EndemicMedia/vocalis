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

/// Identifiers of a card that keeps the names an earlier screen pinned.
public struct SentenceCardIdentifiers: Sendable {
  public var container: String
  public var source: String?
  public var text: String
  public var speak: String
  public var copy: String
  public var more: String

  public init(
    container: String, source: String? = nil, text: String, speak: String, copy: String,
    more: String
  ) {
    self.container = container
    self.source = source
    self.text = text
    self.speak = speak
    self.copy = copy
    self.more = more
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
  private let identifiers: SentenceCardIdentifiers?
  private let isLarge: Bool

  /// - Parameters:
  ///   - isLarge: the one sentence of Focus: very large, its source under it.
  ///   - onSpeak: Speaks, or opens Show large when `primary` says so.
  public init(
    model: SentenceCardModel,
    primary: SentencePrimary = .speak,
    strings: CanvasStrings = CanvasStrings(),
    more: [SentenceAction] = [],
    identifiers: SentenceCardIdentifiers? = nil,
    isLarge: Bool = false,
    onSpeak: @escaping @MainActor () -> Void,
    onCopy: @escaping @MainActor () -> Void
  ) {
    self.model = model
    self.primary = primary
    self.strings = strings
    self.more = more
    self.identifiers = identifiers
    self.isLarge = isLarge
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
    .accessibilityIdentifier(identifiers?.container ?? CanvasAccessibilityID.sentence(model.id))
    .onChange(of: model.isCopied) { _, copied in
      if copied {
        AccessibilityNotification.Announcement(strings.string(CanvasStringKey.copied)).post()
      }
    }
  }

  /// With pinned identifiers the source and the sentence stay two elements, so
  /// each can be found by its own name.
  @ViewBuilder
  private var words: some View {
    if let identifiers {
      VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
        ordered(
          header:
            header
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(identifiers.source ?? "\(identifiers.container)-source"),
          sentence: sentenceText.accessibilityIdentifier(identifiers.text))
      }
    } else {
      VStack(alignment: .leading, spacing: VocalisSpacing.xxs) {
        ordered(header: header, sentence: sentenceText)
      }
      .accessibilityElement(children: .combine)
      .accessibilityAction { onSpeak() }
      .accessibilityAction(named: Text(strings.string(CanvasStringKey.copy))) { onCopy() }
    }
  }

  @ViewBuilder
  private func ordered(header: some View, sentence: some View) -> some View {
    if isLarge {
      sentence
      header
    } else {
      header
      sentence
    }
  }

  private var header: some View {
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
  }

  @ViewBuilder
  private var sentenceText: some View {
    if isLarge {
      LargeSentence(model.text)
    } else {
      Text(model.text)
        .vocalisFont(.communication)
        .foregroundStyle(VocalisColor.textPrimary.color)
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  private var sourceText: some View {
    Text(strings.sourceTitle(model.source))
      .vocalisFont(isLarge ? .callout : .headline)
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
    .accessibilityIdentifier(
      identifiers?.speak ?? CanvasAccessibilityID.sentenceSpeak(model.id))

    VocalisButton(.plain, action: onCopy) {
      label(
        strings.string(model.isCopied ? CanvasStringKey.copied : CanvasStringKey.copy),
        model.isCopied ? "checkmark" : "doc.on.doc")
    }
    .accessibilityInputLabels([
      strings.copyInputLabel(isOwn: isOwn), strings.string(CanvasStringKey.copy),
    ])
    .accessibilityIdentifier(
      identifiers?.copy ?? CanvasAccessibilityID.sentenceCopy(model.id))

    if !more.isEmpty {
      Menu {
        ForEach(more) { item in
          Button(action: item.action) {
            Label(item.title, systemImage: item.symbolName)
          }
          .accessibilityIdentifier(item.id)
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
      .accessibilityIdentifier(
        identifiers?.more ?? CanvasAccessibilityID.sentenceMore(model.id))
    }
  }

  private func label(_ title: String, _ symbolName: String) -> some View {
    HStack(spacing: VocalisSpacing.xs) {
      Image(systemName: symbolName).accessibilityHidden(true)
      Text(title).fixedSize(horizontal: false, vertical: true)
    }
  }
}
