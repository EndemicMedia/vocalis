import CoreGraphics
import SwiftUI
import Testing
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport

/// Renders the output card off screen and inspects the pixels, so a blank,
/// clipped or untranslated card fails (V3-T04). The checks are layout level;
/// real taps, VoiceOver and the accessibility audit are covered by the A4 UI
/// tests (V3-T11) and E2E-03 (V3-T12).
@Suite("OutputCard rendering")
@MainActor
struct OutputCardRenderingTests {
  /// iPad portrait detail, iPad landscape detail and a narrow Stage Manager
  /// window.
  nonisolated static let widths: [CGFloat] = [375, 834, 1194]

  struct Snapshot {
    let width: Int
    let height: Int
    let pixels: [UInt8]
    /// `true` where a pixel is neither the outer background nor the card
    /// surface, so it comes from text, icons or the card border.
    let ink: [Bool]

    init(width: Int, height: Int, pixels: [UInt8]) {
      self.width = width
      self.height = height
      self.pixels = pixels
      let last = ((height - 1) * width + (width - 1)) * 4
      let background = Array(pixels[last..<last + 4])
      let center = (4 * width + width / 2) * 4
      let surface = Array(pixels[center..<center + 4])
      var ink = [Bool](repeating: false, count: width * height)
      for index in 0..<(width * height) {
        let start = index * 4
        let isBackground =
          pixels[start] == background[0] && pixels[start + 1] == background[1]
          && pixels[start + 2] == background[2] && pixels[start + 3] == background[3]
        let isSurface =
          pixels[start] == surface[0] && pixels[start + 1] == surface[1]
          && pixels[start + 2] == surface[2] && pixels[start + 3] == surface[3]
        ink[index] = !isBackground && !isSurface
      }
      self.ink = ink
    }

    var inkCount: Int {
      ink.reduce(0) { $0 + ($1 ? 1 : 0) }
    }

    /// Number of rows with ink, a proxy for how much content is drawn.
    var inkRows: Int {
      (0..<height).filter { y in (0..<width).contains { ink[y * width + $0] } }.count
    }

    /// Ink in the last `rows` rows, where the controls sit.
    func inkCount(inBottomRows rows: Int) -> Int {
      var count = 0
      for y in (height - rows)..<height {
        for x in 0..<width where ink[y * width + x] { count += 1 }
      }
      return count
    }
  }

  static func render(
    _ view: some View, width: CGFloat, height: CGFloat = 700,
    size: DynamicTypeSize = .large, scheme: ColorScheme = .light
  ) -> Snapshot? {
    let framed =
      view
      .frame(width: width, height: height)
      .environment(\.dynamicTypeSize, size)
      .environment(\.colorScheme, scheme)
    let renderer = ImageRenderer(content: framed)
    renderer.scale = 1
    guard let image = renderer.cgImage else {
      return nil
    }
    let w = image.width
    let h = image.height
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
      guard
        let context = CGContext(
          data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8,
          bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else {
        return false
      }
      context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
      return true
    }
    return drawn ? Snapshot(width: w, height: h, pixels: pixels) : nil
  }

  /// Card with `text` already spoken through the fake service, or empty.
  private func card(
    text: String? = nil, locale: String = "en", failure: TTSError? = nil
  ) async -> OutputCardView {
    let tts = FakeTTSService()
    let viewModel = OutputCardViewModel(ttsService: tts)
    if let failure {
      await tts.enqueueSpeakFailure(failure)
    }
    if let text {
      await viewModel.speak(
        TTSUtterance(text: text, language: .brazilianPortuguese))
    }
    return OutputCardView(
      viewModel: viewModel, strings: OutputCardStrings(localeIdentifier: locale))
  }

  @Test(arguments: widths)
  func emptyCardDrawsPromptAndControls(width: CGFloat) async throws {
    let snapshot = try #require(Self.render(await card(), width: width))
    #expect(snapshot.inkCount > 500)
    #expect(snapshot.inkRows > 20)
  }

  @Test(arguments: widths)
  func spokenTextDrawsMoreInkThanEmptyCard(width: CGFloat) async throws {
    let empty = try #require(Self.render(await card(), width: width))
    let spoken = try #require(
      Self.render(
        await card(
          text: "Olá! Eu preciso de ajuda para chegar ao banheiro, por favor."),
        width: width))
    #expect(spoken.inkCount > empty.inkCount)
  }

  @Test func failureStateDrawsErrorAndKeepsText() async throws {
    let paused = try #require(
      Self.render(await card(text: "Hello!"), width: 834))
    let failed = try #require(
      Self.render(
        await card(text: "Hello!", failure: .voiceUnavailable), width: 834))
    #expect(failed.inkCount > 500)
    #expect(failed.pixels != paused.pixels)
  }

  @Test func portugueseCardRendersDifferentlyFromEnglish() async throws {
    let english = try #require(
      Self.render(await card(text: "Hello!", locale: "en"), width: 834))
    let portuguese = try #require(
      Self.render(await card(text: "Hello!", locale: "pt-BR"), width: 834))
    #expect(english.pixels != portuguese.pixels)
    #expect(portuguese.inkCount > 500)
  }

  // `ImageRenderer` on macOS pins text to the default size even when the
  // dynamicTypeSize environment is set, so scaling itself is asserted in the
  // hosted/UI tests (V3-T11, L5); here the largest size must still draw.
  @Test(arguments: widths)
  func accessibility5StillDrawsContent(width: CGFloat) async throws {
    let text = "Olá! Eu preciso de ajuda para chegar ao banheiro, por favor."
    let large = try #require(
      Self.render(await card(text: text), width: width, height: 2000, size: .accessibility5))
    #expect(large.inkCount > 500)
    #expect(large.inkRows > 20)
  }

  @Test func controlsStayVisibleAtAccessibility5InShortWindow() async throws {
    let snapshot = try #require(
      Self.render(
        await card(text: String(repeating: "A long spoken text. ", count: 20)),
        width: 375, height: 600, size: .accessibility5))
    #expect(snapshot.inkCount(inBottomRows: 140) > 100)
  }

  @Test func darkAppearanceStillDrawsContent() async throws {
    let snapshot = try #require(
      Self.render(await card(text: "Hello!"), width: 834, scheme: .dark))
    #expect(snapshot.inkCount > 500)
  }
}
