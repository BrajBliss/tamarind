import AppKit
import CoreText

struct Emoji: Decodable, Hashable {
    let e: String
    let n: String
    let k: [String]?
    /// Light → dark skin tone variants, when the emoji has them.
    let v: [String]?
    /// Set for plain Unicode symbols that aren't emoji.
    let s: Int?

    var isSymbol: Bool { s == 1 }
    var keywords: [String] { k ?? [] }

    func toned(_ tone: SkinTone) -> String {
        guard tone != .none, let v, v.indices.contains(tone.rawValue) else { return e }
        return v[tone.rawValue]
    }

    var unicodeString: String {
        e.unicodeScalars.map { String(format: "U+%04X", $0.value) }.joined(separator: " ")
    }
}

struct EmojiGroup: Decodable {
    let name: String
    let emojis: [Emoji]
}

/// The bundled emoji list, minus anything this Mac's fonts can't draw.
enum EmojiData {
    static let groups: [EmojiGroup] = load()

    private static func load() -> [EmojiGroup] {
        struct File: Decodable { let groups: [EmojiGroup] }
        // In the .app the file sits in Contents/Resources; under `swift run` it is in the SwiftPM bundle.
        guard let url = Bundle.main.url(forResource: "emoji", withExtension: "json") ?? Bundle.module.url(forResource: "emoji", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else { return [] }
        let emojiFont = CTFontCreateWithName("AppleColorEmoji" as CFString, 20, nil)
        let textFont = CTFontCreateUIFontForLanguage(.system, 20, nil) ?? CTFontCreateWithName("Helvetica" as CFString, 20, nil)
        return file.groups.compactMap { group in
            let emojis = group.emojis.filter { emoji in
                emoji.isSymbol ? canDrawSymbol(emoji.e, base: textFont) : canDrawEmoji(emoji.e, font: emojiFont)
            }
            return emojis.isEmpty ? nil : EmojiGroup(name: group.name, emojis: emojis)
        }
    }

    /// A supported emoji, sequences included, shapes into a single Apple Color Emoji glyph.
    private static func canDrawEmoji(_ string: String, font: CTFont) -> Bool {
        let attributed = NSAttributedString(string: string, attributes: [.font: font])
        let line = CTLineCreateWithAttributedString(attributed)
        guard CTLineGetGlyphCount(line) == 1,
              let runs = CTLineGetGlyphRuns(line) as? [CTRun], let run = runs.first else { return false }
        let attributes = CTRunGetAttributes(run) as NSDictionary
        guard let runFont = attributes[kCTFontAttributeName] else { return false }
        let name = CTFontCopyPostScriptName(runFont as! CTFont) as String
        return name == "AppleColorEmoji"
    }

    private static func canDrawSymbol(_ string: String, base: CTFont) -> Bool {
        let utf16 = Array(string.utf16)
        let font = CTFontCreateForString(base, string as CFString, CFRange(location: 0, length: utf16.count))
        let name = CTFontCopyPostScriptName(font) as String
        if name == "LastResort" { return false }
        var glyphs = [CGGlyph](repeating: 0, count: utf16.count)
        return CTFontGetGlyphsForCharacters(font, utf16, &glyphs, utf16.count) && !glyphs.contains(0)
    }
}
