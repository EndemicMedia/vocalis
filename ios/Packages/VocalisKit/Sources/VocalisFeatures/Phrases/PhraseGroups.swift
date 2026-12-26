import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Groups of the phrases screen: Favourites, then the user's tags, then All
/// (section 6.5).
enum PhraseGroup: Hashable {
  case favorites
  case tag(String)
  case all

  static func groups(for phrases: [PhraseItem]) -> [PhraseGroup] {
    let tags = Set(phrases.flatMap(\.tags))
    let sorted = tags.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    return [.favorites] + sorted.map(PhraseGroup.tag) + [.all]
  }

  func contains(_ phrase: PhraseItem) -> Bool {
    switch self {
    case .favorites: phrase.isFavorite
    case .tag(let tag): phrase.tags.contains(tag)
    case .all: true
    }
  }

  var identifier: String {
    switch self {
    case .favorites: PhrasesAccessibilityID.group("favorites")
    case .tag(let tag): PhrasesAccessibilityID.group("tag-\(tag)")
    case .all: PhrasesAccessibilityID.group("all")
    }
  }

  func title(_ strings: PhrasesStrings) -> String {
    switch self {
    case .favorites: strings.favoritesSectionTitle
    case .tag(let tag): tag
    case .all: strings.string(PhrasesStringKey.groupAll)
    }
  }
}

extension PhrasesAccessibilityID {
  static let editMode = "phrases-edit-mode"
  static let editNote = "phrases-edit-note"
  static let formHear = "phrases-form-hear"
  static let noResultsAdd = "phrases-no-results-add"

  static func group(_ name: String) -> String {
    "phrases-group-\(name)"
  }
}

/// Group chips that wrap onto more lines; one is selected.
struct PhraseGroupChips: View {
  let groups: [PhraseGroup]
  let selected: PhraseGroup
  let strings: PhrasesStrings
  let onSelect: @MainActor (PhraseGroup) -> Void

  var body: some View {
    VocalisFlowLayout(spacing: VocalisSpacing.s) {
      ForEach(groups, id: \.self) { group in
        chip(group)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func chip(_ group: PhraseGroup) -> some View {
    let isSelected = group == selected
    return VocalisButton(isSelected ? .outline : .plain, size: .small) {
      onSelect(group)
    } label: {
      HStack(spacing: VocalisSpacing.xxs) {
        if isSelected {
          Image(systemName: "checkmark").accessibilityHidden(true)
        }
        Text(verbatim: group.title(strings))
      }
    }
    .accessibilityAddTraits(isSelected ? .isSelected : [])
    .accessibilityIdentifier(group.identifier)
  }
}
