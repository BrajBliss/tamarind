import Foundation

/// Each press pastes the next older history entry, starting from the newest.
/// The sequence starts over after the timeout or on reset.
enum PasteSequence {
    private static var index = 0
    private static var lastPaste = Date.distantPast

    static func nextIndex(currentIndex: Int, lastPaste: Date, now: Date, timeout: TimeInterval, count: Int) -> Int? {
        let start = now.timeIntervalSince(lastPaste) > timeout ? 0 : currentIndex
        return start < count ? start : nil
    }

    static func pasteNext() {
        let prefs = Preferences.shared
        let store = ClipboardStore.shared
        let now = Date()
        let items = store.items.sorted { $0.lastCopied > $1.lastCopied }
        guard let resolved = nextIndex(
            currentIndex: index,
            lastPaste: lastPaste,
            now: now,
            timeout: TimeInterval(prefs.sequenceTimeout.rawValue),
            count: items.count
        ) else {
            HUD.show("End of Clipboard History", symbol: "exclamationmark.circle.fill")
            return
        }
        index = resolved
        let item = items[index]
        var pasteboardItems = store.pasteboardItems(for: item, plainText: prefs.preferPlainText)
        if prefs.newLineAfterSequentialPaste, item.kind != .image, item.kind != .file, let text = item.text {
            pasteboardItems = store.pasteboardItems(for: item, plainText: true)
            pasteboardItems.first?.setString(text + "\n", forType: .string)
        }
        Paster.write(pasteboardItems)
        HUD.show("Copied Next in Sequence")
        index += 1
        lastPaste = Date()
    }

    static func reset() {
        index = 0
        lastPaste = .distantPast
        HUD.show("Paste Sequence Reset")
    }
}
