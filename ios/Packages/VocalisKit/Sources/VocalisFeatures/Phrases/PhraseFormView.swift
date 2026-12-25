import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Add and edit form of one phrase (V2-T08).
///
/// Text is kept exactly as typed and only validated on save (FR-099). The
/// favorite toggle is shown by the add form; the edit form hides it because
/// an edit keeps the favorite flag by contract — favorites change through
/// the row action instead, so the form never promises a change it drops.
/// Save is a primary action (at least 56 pt); cancel is at least 44 pt.
/// The form is presented in a sheet by the phrases screen, so it owns the
/// small navigation stack that shows its title inside the sheet; the shell
/// stack below stays untouched.
public struct PhraseFormView: View {
  @Environment(\.dismiss) private var dismiss

  private let title: String
  private let showsFavoriteToggle: Bool
  private let strings: PhrasesStrings
  private let errorText: String?
  private let onSave: (PhraseFormDraft) async -> Bool

  @State private var draft: PhraseFormDraft
  @State private var isSaving = false

  /// Creates the form.
  ///
  /// - Parameters:
  ///   - title: Localized form title, for example the add or edit title.
  ///   - initialDraft: Draft prefilled from a phrase for edit, or blank
  ///     (in the default language) for add.
  ///   - showsFavoriteToggle: `true` for add, `false` for edit.
  ///   - strings: String source. Defaults to the system language.
  ///   - errorText: Current content-free error text, shown above the fields.
  ///   - onSave: Saves the draft; returns `true` when the form closes.
  public init(
    title: String,
    initialDraft: PhraseFormDraft,
    showsFavoriteToggle: Bool,
    strings: PhrasesStrings = PhrasesStrings(),
    errorText: String? = nil,
    onSave: @escaping (PhraseFormDraft) async -> Bool
  ) {
    self.title = title
    self.showsFavoriteToggle = showsFavoriteToggle
    self.strings = strings
    self.errorText = errorText
    self.onSave = onSave
    _draft = State(initialValue: initialDraft)
  }

  public var body: some View {
    NavigationStack {
      VStack(alignment: .leading, spacing: VocalisSpacing.m) {
        if let errorText {
          Label(errorText, systemImage: "exclamationmark.triangle")
            .vocalisFont(.callout)
            .vocalisForeground(.statusError)
            .accessibilityIdentifier(PhrasesAccessibilityID.formErrorState)
        }

        TextField(
          strings.textFieldLabel,
          text: $draft.text,
          axis: .vertical
        )
        .lineLimit(2...6)
        .vocalisFont(.communication)
        .accessibilityLabel(Text(verbatim: strings.textFieldLabel))
        .accessibilityHint(Text(verbatim: strings.textFieldHint))
        .accessibilityIdentifier(PhrasesAccessibilityID.formText)

        Picker(strings.languageFieldLabel, selection: $draft.language) {
          ForEach(languages, id: \.self) { language in
            Text(verbatim: strings.languageName(for: language)).tag(language)
          }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(Text(verbatim: strings.languageFieldLabel))
        .accessibilityIdentifier(PhrasesAccessibilityID.formLanguage)

        TextField(strings.tagsFieldLabel, text: $draft.tagsText)
          .vocalisFont(.body)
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

        Spacer()

        HStack(spacing: VocalisSpacing.m) {
          Button(role: .cancel) {
            dismiss()
          } label: {
            Text(verbatim: strings.cancelAction)
              .vocalisFont(.bodyEmphasized)
              .vocalisTouchTarget()
          }
          .buttonStyle(.plain)
          .keyboardShortcut(.cancelAction)
          .accessibilityHint(Text(verbatim: strings.cancelHint))
          .accessibilityIdentifier(PhrasesAccessibilityID.formCancel)

          Button {
            Task { await save() }
          } label: {
            Text(verbatim: strings.saveAction)
              .vocalisFont(.bodyEmphasized)
              .vocalisTouchTarget(primary: true)
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(.borderedProminent)
          .disabled(isSaving)
          .accessibilityHint(Text(verbatim: strings.saveHint))
          .accessibilityIdentifier(PhrasesAccessibilityID.formSave)
        }
      }
      .vocalisPadding(VocalisSpacing.l)
      .vocalisBackground(.background)
      .navigationTitle(Text(verbatim: title))
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier(PhrasesAccessibilityID.form)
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
      dismiss()
    }
  }
}
