#if canImport(AppKit)
import AppKit
import SwiftUI

/// A PNG of any view at a size, in light or dark. `ImageRenderer` leaves scroll views blank on macOS,
/// so this draws through an `NSHostingView`. Apps use it for their screenshots.
public enum KitRender {
    @MainActor public static func png<V: View>(_ view: V, size: CGSize, dark: Bool) -> Data? {
        let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        host.frame = NSRect(origin: .zero, size: size)
        // The view's appearance picks light or dark, as the system's does in a running app.
        host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        host.layoutSubtreeIfNeeded()
        // Two pixels to each point, so the PNG is sharp on a Retina screen whatever the machine's scale.
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                                            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        bitmap.size = size
        host.cacheDisplay(in: host.bounds, to: bitmap)
        return bitmap.representation(using: .png, properties: [:])
    }
}
#endif
