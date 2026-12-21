import CoreGraphics
import SwiftUI
import Testing
import VocalisContracts
import VocalisDesignSystem
import VocalisFeatures
import VocalisTestSupport

/// Renders the Communicate expansion screen off screen and inspects the
/// pixels, so a blank or untranslated state fails (V4-T08). The checks are
/// layout level; real taps, VoiceOver and the accessibility audit are covered
/// by the A4 UI tests (V4-T12) at L4/L5.
@Suite("Expansion rendering")
@MainActor
struct ExpansionRenderingTests {
  /// iPad portrait detail, iPad landscape detail and a narrow Stage Manager
  /// window.
  nonisolated static let widths: [CGFloat] = [375, 834, 1194]

  struct Snapshot {
    let width: Int
    let height: Int
    let pixels: [UInt8]
    /// `true` where a pixel is neither the outer background nor the surface,
    /// so it comes from text, icons or borders.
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

    /// Number of rows with ink, a proxy for how much content was drawn.
    var inkRows: Int {
      (0..<height).filter { y in (0..<width).contains { ink[y * width + $0] } }.count
    }
  }

  static func render(
    _ view: some View, width: CGFloat, height: CGFloat = 1400,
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

  /// Screen in `state`, driven through the fake services.
  private func screen(
    fragment: String? = nil,
    response: FakeExpansionResponse? = nil,
    locale: String = "en"
  ) async -> ExpansionView {
    let expansion = FakeExpansionService()
    let viewModel = ExpansionViewModel(
      expansionService: expansion,
      candidateSaving: FakeCandidateSaving(),
      ttsService: FakeTTSService()
    )
    if let fragment {
      viewModel.inputText = fragment
    }
    if let response {
      await expansion.enqueue(response)
      await viewModel.submit()
    }
    return ExpansionView(
      viewModel: viewModel, strings: ExpansionStrings(localeIdentifier: locale))
  }

  private func suggestions() -> [Candidate] {
    [
      Candidate(text: "Could you help me find the restroom, please?"),
      Candidate(text: "I would like some help getting to the restroom."),
    ]
  }

  @Test(arguments: widths)
  func idleScreenDrawsInputAndPrompt(width: CGFloat) async throws {
    let snapshot = try #require(Self.render(await screen(), width: width))
    #expect(snapshot.inkCount > 500)
    #expect(snapshot.inkRows > 20)
  }

  @Test(arguments: widths)
  func readyScreenDrawsCandidates(width: CGFloat) async throws {
    let idle = try #require(Self.render(await screen(), width: width))
    let ready = try #require(
      Self.render(
        await screen(fragment: "help restroom", response: .candidates(suggestions())),
        width: width))
    #expect(ready.inkCount > idle.inkCount)
  }

  @Test func errorStateShowsFallback() async throws {
    let snapshot = try #require(
      Self.render(
        await screen(fragment: "help", response: .failure(.modelUnavailable)),
        width: 834))
    #expect(snapshot.inkCount > 500)
    #expect(snapshot.inkRows > 20)
  }

  @Test func emptyResultDrawsItsOwnState() async throws {
    let idle = try #require(Self.render(await screen(), width: 834))
    let empty = try #require(
      Self.render(await screen(fragment: "hello", response: .candidates([])), width: 834))
    #expect(empty.pixels != idle.pixels)
    #expect(empty.inkCount > 500)
  }

  @Test func portugueseScreenRendersDifferentlyFromEnglish() async throws {
    let english = try #require(Self.render(await screen(locale: "en"), width: 834))
    let portuguese = try #require(Self.render(await screen(locale: "pt-BR"), width: 834))
    #expect(english.pixels != portuguese.pixels)
    #expect(portuguese.inkCount > 500)
  }

  // `ImageRenderer` on macOS pins text to the default size even when the
  // dynamicTypeSize environment is set, so scaling itself is asserted in the
  // hosted/UI tests (V4-T12, L5); here the largest size must still draw.
  @Test(arguments: widths)
  func accessibility5StillDrawsContent(width: CGFloat) async throws {
    let snapshot = try #require(
      Self.render(
        await screen(fragment: "help restroom", response: .candidates(suggestions())),
        width: width, height: 6000, size: .accessibility5))
    #expect(snapshot.inkCount > 500)
    #expect(snapshot.inkRows > 20)
  }

  @Test func darkAppearanceStillDrawsContent() async throws {
    let snapshot = try #require(
      Self.render(await screen(), width: 834, scheme: .dark))
    #expect(snapshot.inkCount > 500)
  }
}
