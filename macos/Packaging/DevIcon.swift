// Add the Dev badge to each resolution in a temporary copy of the production iconset.
import AppKit

let directory = URL(fileURLWithPath: CommandLine.arguments[1])
for file in try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
where file.pathExtension == "png" {
    guard let source = NSBitmapImageRep(data: try Data(contentsOf: file)),
          let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: source.pixelsWide, pixelsHigh: source.pixelsHigh,
                                       bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                       colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
          let context = NSGraphicsContext(bitmapImageRep: image) else { throw CocoaError(.fileReadCorruptFile) }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    let width = CGFloat(image.pixelsWide)
    source.draw(in: NSRect(x: 0, y: 0, width: width, height: width))
    let badge = NSRect(x: width * 0.32, y: width * 0.07, width: width * 0.64, height: width * 0.32)
    NSColor(srgbRed: 1, green: 0.72, blue: 0.10, alpha: 1).setFill()
    NSBezierPath(roundedRect: badge, xRadius: width * 0.07, yRadius: width * 0.07).fill()
    let text = NSAttributedString(string: width < 32 ? "D" : "DEV", attributes: [
        .font: NSFont.systemFont(ofSize: width * 0.22, weight: .black),
        .foregroundColor: NSColor.black
    ])
    text.draw(at: NSPoint(x: badge.midX - text.size().width / 2, y: badge.midY - text.size().height / 2))
    NSGraphicsContext.restoreGraphicsState()
    guard let png = image.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
    try png.write(to: file)
}
