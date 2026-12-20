import CoreGraphics
import SwiftUI
import Testing
import VocalisContracts
import VocalisDesignSystem

@testable import VocalisFeatures

/// Renders the placeholder views off screen and inspects the pixels, so a
/// blank or clipped screen fails. The checks are layout level (ink present,
/// ink differs by destination and language, ink stays inside the side
/// margins in narrow and wide windows at default and accessibility text
/// sizes). Text content is asserted on ``PlaceholderContent``; real taps and
/// the accessibility tree are covered by the A4 UI tests (V1-T10, V1-T11).
@Suite("Placeholder rendering")
@MainActor
struct PlaceholderRenderingTests {
  /// Window widths: compact (narrow Stage Manager or Split View), iPad
  /// portrait detail, iPad landscape detail.
  nonisolated static let widths: [CGFloat] = [375, 834, 1194]

  nonisolated static let sizes: [DynamicTypeSize] = [.large, .accessibility5]

  nonisolated static let cases: [(CGFloat, DynamicTypeSize)] = widths.flatMap { width in
    sizes.map { (width, $0) }
  }

  struct Snapshot {
    let width: Int
    let height: Int
    let pixels: [UInt8]
    /// `true` where a pixel differs from the background, which is the
    /// bottom-right pixel that no content reaches.
    let ink: [Bool]

    init(width: Int, height: Int, pixels: [UInt8]) {
      self.width = width
      self.height = height
      self.pixels = pixels
      let last = ((height - 1) * width + (width - 1)) * 4
      let background = Array(pixels[last..<last + 4])
      var ink = [Bool](repeating: false, count: width * height)
      for index in 0..<(width * height) {
        let start = index * 4
        ink[index] =
          pixels[start] != background[0] || pixels[start + 1] != background[1]
          || pixels[start + 2] != background[2] || pixels[start + 3] != background[3]
      }
      self.ink = ink
    }

    var inkCount: Int {
      ink.reduce(0) { $0 + ($1 ? 1 : 0) }
    }

    /// Ink inside the vertical band `x in columns`.
    func inkCount(inColumns columns: Range<Int>) -> Int {
      var count = 0
      for y in 0..<height {
        for x in columns where ink[y * width + x] { count += 1 }
      }
      return count
    }

    /// Number of rows with ink, a proxy for how much content is drawn.
    var inkRows: Int {
      (0..<height).filter { y in (0..<width).contains { ink[y * width + $0] } }.count
    }
  }

  static func render<Content: View>(
    _ view: Content, width: CGFloat, height: CGFloat = 900, size: DynamicTypeSize = .large,
    scheme: ColorScheme = .light, sizeClass: UserInterfaceSizeClass? = nil
  ) -> Snapshot? {
    let framed =
      view
      .frame(width: width, height: height)
      .environment(\.dynamicTypeSize, size)
      .environment(\.colorScheme, scheme)
      .environment(\.horizontalSizeClass, sizeClass)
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
          data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else {
        return false
      }
      context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
      return true
    }
    return drawn ? Snapshot(width: w, height: h, pixels: pixels) : nil
  }

  static func root(
    _ destination: AppDestination, locale: String = "en"
  ) -> some View {
    PlaceholderColumn(
      content: PlaceholderContent(
        destination: destination, strings: ShellStrings(localeIdentifier: locale))
    ) { EmptyView() }
    .frame(maxHeight: .infinity, alignment: .top)
    .vocalisBackground(.background)
  }

  @Test(arguments: AppDestination.allCases)
  func everyDestinationDrawsContent(destination: AppDestination) throws {
    let snapshot = try #require(Self.render(Self.root(destination), width: 834))
    #expect(snapshot.inkCount > 500)
    #expect(snapshot.inkRows > 40)
  }

  @Test func blankContentIsDetected() throws {
    let blank = try #require(
      Self.render(Color.clear.vocalisBackground(.background), width: 834))
    #expect(blank.inkCount == 0)
  }

  @Test func destinationsRenderDifferently() throws {
    var seen: [[UInt8]] = []
    for destination in AppDestination.allCases {
      let snapshot = try #require(Self.render(Self.root(destination), width: 834))
      seen.append(snapshot.pixels)
    }
    #expect(Set(seen).count == AppDestination.allCases.count)
  }

  @Test(arguments: AppDestination.allCases)
  func portugueseRendersDifferentlyFromEnglish(destination: AppDestination) throws {
    let english = try #require(Self.render(Self.root(destination, locale: "en"), width: 834))
    let portuguese = try #require(Self.render(Self.root(destination, locale: "pt-BR"), width: 834))
    #expect(english.pixels != portuguese.pixels)
    #expect(portuguese.inkCount > 500)
  }

  @Test(arguments: cases)
  func contentStaysInsideTheSideMargins(width: CGFloat, size: DynamicTypeSize) throws {
    // The screen pads its content by `VocalisSpacing.l` on both sides, so a
    // strip half that wide at each edge stays empty unless text is clipped
    // or overflows.
    let strip = Int(VocalisSpacing.l / 2)
    for destination in AppDestination.allCases {
      let snapshot = try #require(
        Self.render(Self.root(destination), width: width, size: size))
      #expect(snapshot.inkCount > 500, "\(destination) blank at \(width) pt, \(size)")
      #expect(snapshot.inkCount(inColumns: 0..<strip) == 0, "\(destination) left \(width) \(size)")
      #expect(
        snapshot.inkCount(inColumns: (snapshot.width - strip)..<snapshot.width) == 0,
        "\(destination) right \(width) \(size)")
    }
  }

  @Test func largerTextDrawsMoreRowsInANarrowWindow() throws {
    let normal = try #require(
      Self.render(Self.root(.personalize), width: 375, height: 2400, size: .large))
    let large = try #require(
      Self.render(Self.root(.personalize), width: 375, height: 2400, size: .accessibility5))
    #expect(large.inkRows > normal.inkRows)
  }

  @Test func darkAppearanceStillDrawsContent() throws {
    let snapshot = try #require(
      Self.render(Self.root(.settings), width: 834, scheme: .dark))
    #expect(snapshot.inkCount > 500)
  }

  @Test func contentHeadingRule() {
    typealias Layout = PlaceholderLayout
    // Accessibility sizes: every width.
    for sizeClass: UserInterfaceSizeClass? in [nil, .regular, .compact] {
      #expect(
        Layout.showsContentHeading(horizontalSizeClass: sizeClass, dynamicTypeSize: .accessibility1)
      )
      #expect(
        Layout.showsContentHeading(horizontalSizeClass: sizeClass, dynamicTypeSize: .accessibility5)
      )
    }
    // Compact width: from xxLarge.
    #expect(Layout.showsContentHeading(horizontalSizeClass: .compact, dynamicTypeSize: .xxLarge))
    #expect(Layout.showsContentHeading(horizontalSizeClass: .compact, dynamicTypeSize: .xxxLarge))
    #expect(!Layout.showsContentHeading(horizontalSizeClass: .compact, dynamicTypeSize: .xLarge))
    #expect(!Layout.showsContentHeading(horizontalSizeClass: .compact, dynamicTypeSize: .large))
    // Wide windows at non-accessibility sizes: the navigation title is enough.
    #expect(!Layout.showsContentHeading(horizontalSizeClass: .regular, dynamicTypeSize: .xxxLarge))
    #expect(!Layout.showsContentHeading(horizontalSizeClass: nil, dynamicTypeSize: .large))
  }

  @Test func compactWidthAddsTheWrappingHeading() throws {
    // Same width and text size: only the size class differs, so the extra ink
    // is the repeated title.
    let regular = try #require(
      Self.render(Self.root(.personalize), width: 375, size: .xxLarge, sizeClass: .regular))
    let compact = try #require(
      Self.render(Self.root(.personalize), width: 375, size: .xxLarge, sizeClass: .compact))
    #expect(compact.pixels != regular.pixels)
    #expect(compact.inkRows > regular.inkRows)
  }
}
