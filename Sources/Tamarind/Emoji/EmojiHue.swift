import AppKit
import SwiftUI

/// The main color of an emoji, used as a soft tint behind its cell.
/// Rendered once into a tiny bitmap and cached; grey or black emoji get no tint.
enum EmojiHue {
    private static var cache: [String: Color?] = [:]
    private static let side = 20

    static func color(for emoji: String) -> Color? {
        if let cached = cache[emoji] { return cached }
        let color = compute(emoji)
        cache[emoji] = color
        return color
    }

    private static func compute(_ emoji: String) -> Color? {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: side * 4, bitsPerPixel: 32
        ), let data = rep.bitmapData else { return nil }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let text = NSAttributedString(string: emoji, attributes: [.font: NSFont(name: "AppleColorEmoji", size: 16) ?? .systemFont(ofSize: 16)])
        let size = text.size()
        text.draw(at: NSPoint(x: (CGFloat(side) - size.width) / 2, y: (CGFloat(side) - size.height) / 2))
        NSGraphicsContext.restoreGraphicsState()

        // Average the pixels, weighting colorful ones more, so a face reads as yellow rather than its dark outline.
        var r = 0.0, g = 0.0, b = 0.0, total = 0.0
        for i in 0..<(side * side) {
            let alpha = Double(data[i * 4 + 3]) / 255
            guard alpha > 0.5 else { continue }
            let pr = Double(data[i * 4]) / 255 / alpha
            let pg = Double(data[i * 4 + 1]) / 255 / alpha
            let pb = Double(data[i * 4 + 2]) / 255 / alpha
            let saturation = max(pr, pg, pb) - min(pr, pg, pb)
            let weight = saturation * saturation + 0.02
            r += pr * weight; g += pg * weight; b += pb * weight; total += weight
        }
        guard total > 0 else { return nil }
        let average = NSColor(deviceRed: r / total, green: g / total, blue: b / total, alpha: 1)
        guard average.saturationComponent > 0.18 else { return nil }
        return Color(hue: average.hueComponent, saturation: min(max(average.saturationComponent, 0.45), 0.8), brightness: 0.9)
    }
}
