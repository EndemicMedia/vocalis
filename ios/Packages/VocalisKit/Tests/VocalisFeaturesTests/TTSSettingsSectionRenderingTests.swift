import CoreGraphics
import SwiftUI
import Testing
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport

/// Renders the speech settings section off screen at iPad widths and the
/// largest accessibility text size, so a crashing, blank or zero-sized layout
/// fails here (V3-T06). Real picker/slider interaction, VoiceOver and the
/// accessibility audit are covered by the A4 UI tests (V3-T11).
@Suite("TTSSettingsSection rendering")
@MainActor
struct TTSSettingsSectionRenderingTests {
  private func loadedViewModel(
    voices: [TTSVoice] = TTSFixtures.allVoices
  ) async -> TTSSettingsViewModel {
    let viewModel = TTSSettingsViewModel(
      voiceCatalog: FakeTTSVoiceCatalog(voices: voices),
      ttsService: FakeTTSService(),
      settingsRepository: FakeSettingsRepository(),
      preferencesStore: FakeTTSVoicePreferencesStore()
    )
    await viewModel.load()
    return viewModel
  }

  private func renderedSize(
    _ view: some View,
    width: CGFloat,
    size: DynamicTypeSize = .large
  ) -> CGSize? {
    let framed =
      view
      .frame(width: width)
      .environment(\.dynamicTypeSize, size)
    let renderer = ImageRenderer(content: framed)
    renderer.scale = 1
    guard let image = renderer.cgImage else {
      return nil
    }
    return CGSize(width: image.width, height: image.height)
  }

  @Test(arguments: [CGFloat(375), 834, 1194])
  func sectionRendersAtIPadWidths(width: CGFloat) async {
    let viewModel = await loadedViewModel()
    let size = renderedSize(TTSSettingsSection(viewModel: viewModel), width: width)
    #expect((size?.width ?? 0) > 0)
    #expect((size?.height ?? 0) > 0)
  }

  @Test func sectionRendersAtLargestAccessibilitySize() async {
    let viewModel = await loadedViewModel()
    let size = renderedSize(
      TTSSettingsSection(viewModel: viewModel),
      width: 375,
      size: .accessibility5
    )
    #expect((size?.height ?? 0) > 0)
  }

  @Test func sectionRendersWithoutInstalledVoices() async {
    let viewModel = await loadedViewModel(voices: TTSFixtures.emptyVoices)
    let size = renderedSize(TTSSettingsSection(viewModel: viewModel), width: 834)
    #expect((size?.height ?? 0) > 0)
  }
}
