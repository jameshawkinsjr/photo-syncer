// Draws the app icon and writes it as an .iconset folder.
//
//     swift scripts/make-icon.swift <output.iconset>
//
// `iconutil -c icns <output.iconset>` then turns that into AppIcon.icns.
// The build script runs both steps, so the icon never needs to be checked in.

import AppKit

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: make-icon.swift <output.iconset>\n".utf8))
    exit(64)
}
let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

/// A tilted Polaroid of hills under the moon, drawn flat to the Devonshire Labs icon style
/// (devonshire-labs/docs/app-icon-style.md): a yellow tile, a white print, and ink for the picture.
func drawIcon(in context: CGContext, side: CGFloat) {
    context.scaleBy(x: side / 1024, y: side / 1024)
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    func hex(_ value: Int, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(colorSpace: colorSpace, components: [CGFloat(value >> 16 & 0xFF) / 255, CGFloat(value >> 8 & 0xFF) / 255, CGFloat(value & 0xFF) / 255, alpha])!
    }
    let yellow = hex(0xFFC531), white = hex(0xFFFFFF), ink = hex(0x1E1B18)

    // The standard macOS icon shape in one flat colour.
    let shape = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: hex(0x000000, 0.3))
    context.addPath(shape)
    context.setFillColor(yellow)
    context.fillPath()
    context.restoreGState()

    // The print, turned 6 degrees anticlockwise about the middle of the canvas.
    context.translateBy(x: 512, y: 512)
    context.rotate(by: 6 * .pi / 180)
    context.translateBy(x: -512, y: -512)
    context.setFillColor(white)
    context.addPath(CGPath(roundedRect: CGRect(x: 282, y: 242, width: 460, height: 560), cornerWidth: 36, cornerHeight: 36, transform: nil))
    context.fillPath()

    // The picture: a night sky with a white moon over yellow hills, with the print's wide border below it.
    let window = CGPath(roundedRect: CGRect(x: 322, y: 392, width: 380, height: 370), cornerWidth: 14, cornerHeight: 14, transform: nil)
    context.setFillColor(ink)
    context.addPath(window)
    context.fillPath()
    context.setFillColor(white)
    context.fillEllipse(in: CGRect(x: 604 - 48, y: 658 - 48, width: 96, height: 96))
    context.saveGState()
    context.addPath(window)
    context.clip()
    let hills: [CGPoint] = [CGPoint(x: 312, y: 384), CGPoint(x: 312, y: 464), CGPoint(x: 430, y: 546), CGPoint(x: 520, y: 456),
                            CGPoint(x: 592, y: 512), CGPoint(x: 712, y: 424), CGPoint(x: 712, y: 384)]
    context.addLines(between: hills)
    context.closePath()
    context.setFillColor(yellow)
    context.setStrokeColor(yellow)
    context.setLineWidth(12)
    context.setLineJoin(.round)
    context.drawPath(using: .fillStroke)
    context.restoreGState()
}

func writePNG(side: Int, name: String) throws {
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { throw CocoaError(.fileWriteUnknown) }
    context.interpolationQuality = .high
    drawIcon(in: context, side: CGFloat(side))
    guard let image = context.makeImage(),
          let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    else { throw CocoaError(.fileWriteUnknown) }
    try data.write(to: output.appendingPathComponent(name))
}

for points in [16, 32, 128, 256, 512] {
    try writePNG(side: points, name: "icon_\(points)x\(points).png")
    try writePNG(side: points * 2, name: "icon_\(points)x\(points)@2x.png")
}
