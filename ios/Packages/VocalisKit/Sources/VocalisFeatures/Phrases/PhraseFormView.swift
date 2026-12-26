import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// The phrase editor panel, beside the tiles or below them (section 6.5).
///
/// Text is kept exactly as typed and only validated on save (FR-099). "Hear
/// it" says the draft without saving or recording it.
public struct PhraseFormView: View {
  private let title: String
  private let showsFavoriteToggle: Bool
  private let strings: PhrasesStrings
  private let errorText: String?
  private let onHear: (@MainActor (PhraseFormDraft) -> Void)?
  private let onClose: @MainActor () -> Void
  private let onSave: (PhraseFormDraft) async -> Bool

  @State private var draft: PhraseFormDraft
  @State private var isSaving = false

  /// - Parameters:
  ///   - initialDraft: Draft prefilled from a phrase, or blank for add.
  ///   - errorText: Current content-free error text, shown above the fields.
  ///   - onHear: Speaks the draft, or `nil` to leave "Hear it" out.
  ///   - onClose: Closes the panel, after Cancel or a successful save.
  ///   - onSave: Saves the draft; returns `true` when the panel closes.
  public init(
    title: String,
    initialDraft: PhraseFormDraft,
    showsFavoriteToggle: Bool,
    strings: PhrasesStrings = PhrasesStrings(),
    errorText: String? = nil,
    onHear: (@MainActor (PhraseFormDraft) -> Void)? = nil,
    onClose: @escaping @MainActor () -> Void = {},
    onSave: @escaping (PhraseFormDraft) async -> Bool
  ) {
    self.title = title
    self.showsFavoriteToggle = showsFavoriteToggle
    self.strings = strings
    self.errorText = errorText
    self.onHear = onHear
    self.onClose = onClose
    self.onSave = onSave
    _draft = State(initialValue: initialDraft)
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: VocalisSpacing.m) {
      Text(verbatim: title)
        .vocalisFont(.title)
        .vocalisForeground(.textPrimary)
        .accessibilityAddTraits(.isHeader)
      if let errorText {
        Label(errorText, systemImage: "exclamationmark.triangle")
          .vocalisFont(.callout)
          .vocalisForeground(.statusError)
          .accessibilityIdentifier(PhrasesAccessibilityID.formErrorState)
      }
      fields
      actions
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .vocalisPadding(VocalisSpacing.m)
    .vocalisSurface(
      .card, in: RoundedRectangle(cornerRadius: VocalisRadius.card, style: .continuous)
    )
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(PhrasesAccessibilityID.form)
  }

  @ViewBuilder
  private var fields: some View {
    TextField(strings.textFieldLabel, text: $draft.text, axis: .vertical)
      .lineLimit(2...6)
      .vocalisFont(.communication)
      .frame(minHeight: VocalisTouchTarget.primary)
      .accessibilityLabel(Text(verbatim: strings.textFieldLabel))
      .accessibilityHint(Text(verbatim: strings.textFieldHint))
      .accessibilityIdentifier(PhrasesAccessibilityID.formText)

    TextField(strings.tagsFieldLabel, text: $draft.tagsText)
      .vocalisFont(.body)
      .frame(minHeight: VocalisTouchTarget.minimum)
      .accessibilityLabel(Text(verbatim: strings.tagsFieldLabel))
      .accessibilityHint(Text(verbatim: strings.tagsFieldHint))
      .accessibilityIdentifier(PhrasesAccessibilityID.formTags)

    if showsFavoriteToggle {
      Toggle(strings.favoriteFieldLabel, isOn: $draft.isFavorite)
        .vocalisFont(.body)
        .accessibilityHint(Text(verbatim: strings.favoriteFieldHint))
        .accessibilityIdentifier(PhrasesAccessibilityID.formFavorite)
        .vocalisTouchTarget()
    }

    Picker(strings.languageFieldLabel, selection: $draft.language) {
      ForEach(languages, id: \.self) { language in
        Text(verbatim: strings.languageName(for: language)).tag(language)
      }
    }
    .pickerStyle(.segmented)
    .accessibilityLabel(Text(verbatim: strings.languageFieldLabel))
    .accessibilityIdentifier(PhrasesAccessibilityID.formLanguage)
  }

  private var actions: some View {
    VocalisFlowLayout(spacing: VocalisSpacing.s) {
      if let onHear {
        VocalisButton(.plain) {
          onHear(draft)
        } label: {
          Label(strings.string(PhrasesStringKey.formHear), systemImage: "speaker.wave.2")
        }
        .disabled(draft.text.allSatisfy(\.isWhitespace))
        .accessibilityIdentifier(PhrasesAccessibilityID.formHear)
      }
      VocalisButton(.plain, action: onClose) {
        Text(verbatim: strings.cancelAction)
      }
      .keyboardShortcut(.cancelAction)
      .accessibilityHint(Text(verbatim: strings.cancelHint))
      .accessibilityIdentifier(PhrasesAccessibilityID.formCancel)
      VocalisButton(.filled, action: { Task { await save() } }) {
        Text(verbatim: strings.saveAction)
      }
      .disabled(isSaving)
      .accessibilityHint(Text(verbatim: strings.saveHint))
      .accessibilityIdentifier(PhrasesAccessibilityID.formSave)
    }
  }

  /// Picker options: the MVP languages, plus the draft language when it is
  /// not one of them, so an existing phrase never loses its language.
  private var languages: [LanguageTag] {
    var options = LanguageTag.mvpLanguages
    if !options.contains(draft.language) {
      options.append(draft.language)
    }
    return options
  }

  private func save() async {
    isSaving = true
    let saved = await onSave(draft)
    isSaving = false
    if saved {
      onClose()
    }
  }
}
