#if canImport(AppKit)
import AppKit
import SwiftUI

/// A kit glyph, drawn in the foreground style (`.foregroundStyle(KitColor.muted)`, say).
public struct GlyphView: View {
    private let glyph: Glyph
    private let size: CGFloat

    public init(_ glyph: Glyph, size: CGFloat = KitMetric.glyphSidebarSize) {
        self.glyph = glyph
        self.size = size
    }

    public var body: some View {
        Image(nsImage: Self.image(glyph))
            .renderingMode(.template)
            .resizable()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    // Each SVG is parsed once; the template image scales to any size, so the glyph alone is the key.
    @MainActor private static var images: [Glyph: NSImage] = [:]

    @MainActor private static func image(_ glyph: Glyph) -> NSImage {
        if let image = images[glyph] { return image }
        let image = NSImage(data: Data(glyph.svg.utf8)) ?? NSImage()
        image.isTemplate = true
        images[glyph] = image
        return image
    }
}
#endif
