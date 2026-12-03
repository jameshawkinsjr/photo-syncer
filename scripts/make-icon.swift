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

/// A photo with a sync badge, drawn flat to the Devonshire Labs icon style
/// (devonshire-labs/docs/app-icon-style.md): one tile colour, white shapes, one accent, no shadows inside.
func drawIcon(in context: CGContext, side: CGFloat) {
    context.scaleBy(x: side / 1024, y: side / 1024)
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    func hex(_ value: Int, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(colorSpace: colorSpace, components: [CGFloat(value >> 16 & 0xFF) / 255, CGFloat(value >> 8 & 0xFF) / 255, CGFloat(value & 0xFF) / 255, alpha])!
    }
    let sky = hex(0x38B6F8), white = hex(0xFFFFFF), sun = hex(0xFFC53D)

    // The standard macOS icon shape in one flat colour.
    let shape = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: hex(0x000000, 0.3))
    context.addPath(shape)
    context.setFillColor(sky)
    context.fillPath()
    context.restoreGState()

    // One photo: a white card with two mountains cut out of it and a sun.
    let card = CGRect(x: 211, y: 413, width: 460, height: 350)
    context.setFillColor(white)
    context.addPath(CGPath(roundedRect: card, cornerWidth: 52, cornerHeight: 52, transform: nil))
    context.fillPath()
    let picture = card.insetBy(dx: 46, dy: 46)
    context.saveGState()
    context.addPath(CGPath(roundedRect: picture, cornerWidth: 20, cornerHeight: 20, transform: nil))
    context.clip()
    context.setFillColor(sky)
    for (peak, halfWidth) in [(CGPoint(x: picture.minX + 120, y: picture.minY + 170), CGFloat(130)),
                              (CGPoint(x: picture.minX + 270, y: picture.minY + 105), CGFloat(140))] {
        context.move(to: CGPoint(x: peak.x - halfWidth, y: picture.minY - 10))
        context.addLine(to: peak)
        context.addLine(to: CGPoint(x: peak.x + halfWidth, y: picture.minY - 10))
        context.closePath()
        context.fillPath()
    }
    context.restoreGState()
    context.setFillColor(sun)
    context.fillEllipse(in: CGRect(x: picture.maxX - 104, y: picture.maxY - 104, width: 66, height: 66))

    // The sync badge on the photo's corner, set apart from the card by a ring of the tile colour.
    let badge = CGPoint(x: card.maxX - 6, y: card.minY - 4), radius: CGFloat = 118, ring: CGFloat = 30
    context.setFillColor(sky)
    context.fillEllipse(in: CGRect(x: badge.x - radius - ring, y: badge.y - radius - ring, width: 2 * (radius + ring), height: 2 * (radius + ring)))
    context.setFillColor(white)
    context.fillEllipse(in: CGRect(x: badge.x - radius, y: badge.y - radius, width: 2 * radius, height: 2 * radius))
    // Two arrows chasing round the badge.
    context.setStrokeColor(sky)
    context.setFillColor(sky)
    context.setLineWidth(28)
    context.setLineCap(.round)
    let arc: CGFloat = 60, head: CGFloat = 38
    for start in [CGFloat.pi * 0.25, CGFloat.pi * 1.25] {
        let end = start + .pi * 0.55
        context.addArc(center: badge, radius: arc, startAngle: start, endAngle: end, clockwise: false)
        context.strokePath()
        let tip = CGPoint(x: badge.x + arc * cos(end + 0.6), y: badge.y + arc * sin(end + 0.6))
        let outer = CGPoint(x: badge.x + (arc + head) * cos(end), y: badge.y + (arc + head) * sin(end))
        let inner = CGPoint(x: badge.x + (arc - head) * cos(end), y: badge.y + (arc - head) * sin(end))
        context.move(to: tip)
        context.addLine(to: outer)
        context.addLine(to: inner)
        context.closePath()
        context.fillPath()
    }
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
