import AppKit

/// Writes items to the general pasteboard, tagged so Tamarind doesn't re-record its own copies.
enum Paster {
    /// Marks pasteboard writes made by Tamarind so the history doesn't record them as new copies.
    static let ownMarker = NSPasteboard.PasteboardType("app.tamarind.own")

    static func write(_ items: [NSPasteboardItem]) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        items.forEach { $0.setString("1", forType: ownMarker) }
        pasteboard.writeObjects(items)
    }

    static func writeString(_ string: String) {
        let item = NSPasteboardItem()
        item.setString(string, forType: .string)
        write([item])
    }
}
