import SwiftUI
import VocalisContracts
import VocalisConversation
import VocalisDesignSystem

/// The Talk place inside the canvas: the screen, its title and the user's
/// favourite phrases for "Say a phrase".
struct TalkPlace: View {
  let store: TalkStore
  let phraseRepository: (any PhraseRepository)?
  let screenIdentifier: String?

  /// `nil` while there are no favourites: the screen offers its ready sentences only.
  @State private var favourites: [TalkPhrase]?

  var body: some View {
    TalkScreen(store: store, phrases: favourites, screenIdentifier: screenIdentifier)
      .navigationTitle(Text(verbatim: CanvasStrings().placeTitle(.communicate)))
      #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
      #endif
      .task(id: store.language) { await loadFavourites() }
  }

  private func loadFavourites() async {
    guard let phraseRepository else { return }
    let filter = PhraseFilter(favoritesOnly: true, language: store.language)
    let items = (try? await phraseRepository.phrases(matching: filter)) ?? []
    favourites = items.isEmpty ? nil : items.map { TalkPhrase(id: $0.id.uuidString, text: $0.text) }
  }
}
