import SwiftUI
import VocalisContracts
import VocalisDesignSystem

/// Shown when the store cannot be opened: typed text still speaks, and reset is
/// offered unless a newer Vocalis wrote the data.
public struct StoreFailureView: View {
  private let error: RepositoryError
  private let language: LanguageTag
  private let ttsService: (any TTSService)?
  private let strings: SetupStrings
  private let urgent: UrgentBoardViewModel?
  private let onReset: @MainActor () -> Void

  @State private var text = ""
  @State private var speechFailed = false
  @State private var isConfirmingReset = false
  @State private var isSpeaking = false
  @State private var showsUrgent = false

  /// - Parameter urgent: The urgent sentences, which do not need the store.
  /// - Parameter onReset: Deletes the local data and opens a new store.
  public init(
    error: RepositoryError,
    language: LanguageTag,
    ttsService: (any TTSService)?,
    urgent: UrgentBoardViewModel? = nil,
    strings: SetupStrings = SetupStrings(),
    onReset: @escaping @MainActor () -> Void
  ) {
    self.error = error
    self.language = language
    self.ttsService = ttsService
    self.urgent = urgent
    self.strings = strings
    self.onReset = onReset
  }

  /// Resetting would destroy data a newer version can still read.
  static func offersReset(for error: RepositoryError) -> Bool {
    if case .schemaTooNew = error { return false }
    return true
  }

  public var body: some View {
    if showsUrgent, let urgent {
      UrgentBoardView(viewModel: urgent) { showsUrgent = false }
    } else {
      failure
    }
  }

  private var failure: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: VocalisSpacing.m) {
        Text(verbatim: strings("Your saved data did not open", "Seus dados salvos não abriram"))
          .vocalisFont(.largeTitle)
          .accessibilityAddTraits(.isHeader)
        Text(verbatim: explanation)
          .vocalisFont(.body)
          .accessibilityIdentifier("store-failure-message")
        speakCard
        if urgent != nil {
          VocalisButton(.filled, size: .large) {
            showsUrgent = true
          } label: {
            Label(strings("Urgent", "Urgente"), systemImage: "exclamationmark.triangle.fill")
          }
          .accessibilityIdentifier("store-failure-urgent")
        }
        if Self.offersReset(for: error) {
          VocalisButton(.outline) {
            isConfirmingReset = true
          } label: {
            Text(verbatim: strings("Reset saved data", "Redefinir dados salvos"))
          }
          .accessibilityIdentifier("store-failure-reset")
        }
      }
      .vocalisForeground(.textPrimary)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: VocalisContentWidth.readable)
      .frame(maxWidth: .infinity)
      .vocalisPadding(VocalisSpacing.l)
    }
    .vocalisBackground(.background)
    .confirmationDialog(
      strings("Delete all saved data?", "Apagar todos os dados salvos?"),
      isPresented: $isConfirmingReset, titleVisibility: .visible
    ) {
      Button(strings("Delete and start again", "Apagar e começar de novo"), role: .destructive) {
        onReset()
      }
      Button(strings("Cancel", "Cancelar"), role: .cancel) {}
    } message: {
      Text(
        verbatim: strings(
          "Phrases, history and settings are removed. This cannot be undone.",
          "Frases, histórico e ajustes são removidos. Não é possível desfazer."))
    }
  }

  private var speakCard: some View {
    SettingsCard(title: strings("You can still speak", "Você ainda pode falar")) {
      TextField(strings("Type what to say", "Digite o que dizer"), text: $text, axis: .vertical)
        .vocalisFont(.communication)
        .frame(minHeight: VocalisTouchTarget.primary)
        .accessibilityIdentifier("store-failure-field")
      VocalisButton(.filled, size: .large) {
        Task { await speak() }
      } label: {
        Label(strings("Speak", "Falar"), systemImage: "speaker.wave.2.fill")
      }
      .disabled(ttsService == nil || text.allSatisfy(\.isWhitespace))
      .accessibilityIdentifier("store-failure-speak")
      VocalisButton(.stop, size: .large, isStopActive: isSpeaking) {
        Task { await ttsService?.stop() }
      } label: {
        Label(strings("Stop voice", "Parar voz"), systemImage: "stop.fill")
      }
      .disabled(!isSpeaking)
      .accessibilityIdentifier("store-failure-stop")
      if speechFailed {
        Label(
          strings("Vocalis could not speak.", "O Vocalis não conseguiu falar."),
          systemImage: "speaker.slash.fill"
        )
        .vocalisForeground(.statusError)
      }
    }
  }

  private func speak() async {
    speechFailed = false
    isSpeaking = true
    defer { isSpeaking = false }
    do {
      try await ttsService?.speak(TTSUtterance(text: text, language: language))
    } catch {
      speechFailed = true
    }
  }

  private var explanation: String {
    switch error {
    case .schemaTooNew:
      strings(
        "A newer version of Vocalis saved it. Update Vocalis to open it. Nothing was changed.",
        "Uma versão mais nova do Vocalis salvou os dados. Atualize o Vocalis para abri-los. Nada foi alterado."
      )
    case .migrationFailed:
      strings(
        "Updating your data to this version failed. Nothing was lost. Close Vocalis and open it again.",
        "Não foi possível atualizar os dados para esta versão. Nada foi perdido. Feche o Vocalis e abra de novo."
      )
    case .storeCorrupted:
      strings("The saved data is damaged.", "Os dados salvos estão danificados.")
    default:
      strings(
        "The iPad could not read it. Check that there is free space, then open Vocalis again.",
        "O iPad não conseguiu ler os dados. Verifique se há espaço livre e abra o Vocalis de novo.")
    }
  }
}
