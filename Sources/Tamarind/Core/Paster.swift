import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// Writes to the pasteboard and, for a paste, sends ⌘V to whatever app is in front.
enum Paster {
    /// Marks pasteboard writes made by Tamarind so the history doesn't record them as new copies.
    static let ownMarker = NSPasteboard.PasteboardType("app.tamarind.own")

    static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Shows the system prompt that points at Privacy & Security → Accessibility.
    static func requestAccess() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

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

    /// Call after the panel has closed, so the previous app is frontmost again.
    static func sendPaste() {
        guard isTrusted else {
            requestAccess()
            return
        }
        // Give the target app a beat to take focus back before the keystroke lands.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
            let source = CGEventSource(stateID: .combinedSessionState)
            let keyV = CGKeyCode(kVK_ANSI_V)
            let down = CGEvent(keyboardEventSource: source, virtualKey: keyV, keyDown: true)
            let up = CGEvent(keyboardEventSource: source, virtualKey: keyV, keyDown: false)
            down?.flags = .maskCommand
            up?.flags = .maskCommand
            down?.post(tap: .cgAnnotatedSessionEventTap)
            up?.post(tap: .cgAnnotatedSessionEventTap)
        }
    }
}
