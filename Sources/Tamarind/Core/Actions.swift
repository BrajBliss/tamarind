import AppKit
import Carbon.HIToolbox

/// A keyboard shortcut inside a panel, matched against key events.
struct Shortcut: Equatable {
    var keyCode: Int
    var modifiers: NSEvent.ModifierFlags

    static func cmd(_ keyCode: Int) -> Shortcut { Shortcut(keyCode: keyCode, modifiers: .command) }

    func matches(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        return Int(event.keyCode) == keyCode && flags == modifiers
    }

    /// Each glyph separately, so the footer can draw them as key caps.
    var glyphs: [String] {
        var parts: [String] = []
        if modifiers.contains(.control) { parts.append("⌃") }
        if modifiers.contains(.option) { parts.append("⌥") }
        if modifiers.contains(.shift) { parts.append("⇧") }
        if modifiers.contains(.command) { parts.append("⌘") }
        parts.append(KeyCombo.keyName(for: UInt32(keyCode)))
        return parts
    }
}

extension Shortcut {
    static let enter = Shortcut(keyCode: kVK_Return, modifiers: [])
    static let cmdEnter = Shortcut(keyCode: kVK_Return, modifiers: .command)
    static let shiftCmdEnter = Shortcut(keyCode: kVK_Return, modifiers: [.shift, .command])
    static let cmdK = Shortcut.cmd(kVK_ANSI_K)
    static let cmdPeriod = Shortcut.cmd(kVK_ANSI_Period)
    static let cmdE = Shortcut.cmd(kVK_ANSI_E)
    static let cmdP = Shortcut.cmd(kVK_ANSI_P)
    static let cmdO = Shortcut.cmd(kVK_ANSI_O)
    static let cmdS = Shortcut.cmd(kVK_ANSI_S)
    static let cmdY = Shortcut.cmd(kVK_ANSI_Y)
    static let cmdX = Shortcut.cmd(kVK_ANSI_X)
    static let shiftCmdX = Shortcut(keyCode: kVK_ANSI_X, modifiers: [.shift, .command])
    static let optCmdV = Shortcut(keyCode: kVK_ANSI_V, modifiers: [.option, .command])
    static let shiftCmdV = Shortcut(keyCode: kVK_ANSI_V, modifiers: [.shift, .command])
    static let optShiftCmdC = Shortcut(keyCode: kVK_ANSI_C, modifiers: [.option, .shift, .command])
    static let cmdComma = Shortcut.cmd(kVK_ANSI_Comma)
}

/// One entry in the ⌘K action panel (and, when it has a shortcut, a key binding).
struct PanelAction: Identifiable {
    let id = UUID()
    var title: String
    var icon: String
    var shortcut: Shortcut?
    var isDestructive = false
    var section = 0
    var run: () -> Void
}
