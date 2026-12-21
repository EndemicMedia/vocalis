import Foundation
import VocalisContracts
import VocalisDesignSystem

/// Editable draft behind the add and edit phrase forms (V2-T08).
///
/// The text field keeps the words exactly as typed (FR-099); the view model
/// and the repository validate them. Tags are edited as one comma-separated
/// field: ``tagsText`` joins tags with `, ` for display, and
/// ``tags(fromTagsText:)`` splits on commas and trims the separator spacing
/// around each tag. Validation of the parsed tags stays with
/// ``PhraseContent/validate()``.
public struct PhraseFormDraft: Equatable, Sendable {
  /// Phrase text, exactly as typed.
  public var text: String

  /// Language of ``text``.
  public var language: LanguageTag

  /// Tags edited as comma-separated text.
  public var tagsText: String

  /// Whether the phrase is a favorite. The add form sends it to the
  /// repository; the edit form shows it read-only because edits keep the
  /// favorite flag (contract rule).
  public var isFavorite: Bool

  /// Creates a draft.
  public init(
    text: String,
    language: LanguageTag,
    tagsText: String = "",
    isFavorite: Bool = false
  ) {
    self.text = text
    self.language = language
    self.tagsText = tagsText
    self.isFavorite = isFavorite
  }

  /// Creates a blank draft in `language`, for the add form.
  public init(language: LanguageTag) {
    self.init(text: "", language: language)
  }

  /// Creates a draft prefilled from `phrase`, for the edit form. Saving an
  /// unchanged draft sends back the phrase content unchanged.
  public init(phrase: PhraseItem) {
    self.init(
      text: phrase.text,
      language: phrase.language,
      tagsText: Self.tagsText(from: phrase.tags),
      isFavorite: phrase.isFavorite
    )
  }

  /// Tags parsed from ``tagsText``.
  public var tags: [String] {
    Self.tags(fromTagsText: tagsText)
  }

  /// Content sent to ``PhraseRepository/addPhrase(_:source:isFavorite:)`` or
  /// ``PhraseRepository/updatePhrase(id:with:)``.
  public var content: PhraseContent {
    PhraseContent(text: text, language: language, tags: tags)
  }

  /// Splits comma-separated tag text. Empty segments (for example a trailing
  /// comma) are dropped, so they never reach the empty-tag validation.
  public static func tags(fromTagsText tagsText: String) -> [String] {
    tagsText
      .split(separator: ",", omittingEmptySubsequences: false)
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }
  }

  /// Joins tags for the tags field, in display order.
  public static func tagsText(from tags: [String]) -> String {
    tags.joined(separator: ", ")
  }
}

/// Content of one phrase row, built from a phrase and the localized
/// strings, so the row view holds no literal text and the mapping is
/// testable without SwiftUI (V2-T08).
public struct PhraseRowContent: Equatable, Sendable {
  /// Stable identity of the phrase.
  public let id: UUID

  /// Phrase text, exactly as authored (FR-099). Shown and spoken verbatim.
  public let text: String

  /// Tags in display order, joined for display. Empty when untagged.
  public let tagsText: String

  /// Whether the phrase is a favorite.
  public let isFavorite: Bool

  /// Favorite action label for the current flag.
  public let favoriteActionLabel: String

  /// Favorite action hint for the current flag.
  public let favoriteActionHint: String

  /// Favorite action SF Symbol. Decorative: the label carries the meaning.
  public let favoriteSystemImage: String

  /// Edit action label.
  public let editLabel: String

  /// Edit action hint.
  public let editHint: String

  /// Delete action label.
  public let deleteLabel: String

  /// Delete action hint.
  public let deleteHint: String

  /// Hint of the action that speaks the phrase (V3-T05).
  public let speakHint: String

  /// Accessibility identifier of the row container.
  public let rowIdentifier: String

  /// Accessibility identifier of the speak action.
  public let speakIdentifier: String

  /// Accessibility identifier of the favorite action.
  public let favoriteIdentifier: String

  /// Accessibility identifier of the edit action.
  public let editIdentifier: String

  /// Accessibility identifier of the delete action.
  public let deleteIdentifier: String

  /// Creates row content for `phrase` with `strings`.
  ///
  /// `speakStrings` supplies the hint of the speak action added in V3-T05;
  /// the default follows the system language.
  public init(
    phrase: PhraseItem,
    strings: PhrasesStrings = PhrasesStrings(),
    speakStrings: PhraseSpeakStrings = PhraseSpeakStrings()
  ) {
    self.id = phrase.id
    self.text = phrase.text
    self.tagsText = phrase.tags.joined(separator: ", ")
    self.isFavorite = phrase.isFavorite
    self.favoriteActionLabel =
      phrase.isFavorite ? strings.favoriteRemoveAction : strings.favoriteAddAction
    self.favoriteActionHint =
      phrase.isFavorite ? strings.favoriteRemoveHint : strings.favoriteAddHint
    self.favoriteSystemImage = phrase.isFavorite ? "star.fill" : "star"
    self.editLabel = strings.editAction
    self.editHint = strings.editHint
    self.deleteLabel = strings.deleteAction
    self.deleteHint = strings.deleteHint
    self.speakHint = speakStrings.speakHint
    self.rowIdentifier = PhrasesAccessibilityID.row(phrase: phrase)
    self.favoriteIdentifier = PhrasesAccessibilityID.favorite(phrase: phrase)
    self.editIdentifier = PhrasesAccessibilityID.edit(phrase: phrase)
    self.deleteIdentifier = PhrasesAccessibilityID.delete(phrase: phrase)
    self.speakIdentifier = PhrasesAccessibilityID.speak(phrase: phrase)
  }
}
