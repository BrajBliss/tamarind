import AppKit
import Carbon.HIToolbox
import Combine
import SwiftUI

struct EmojiSection: Identifiable {
    var id: String { "\(title)-\(emojis.count)-\(emojis.prefix(4).map(\.e).joined())" }
    var title: String
    var emojis: [Emoji]
}

struct GridPosition: Equatable {
    var section: Int
    var index: Int
}

final class EmojiModel: LauncherModel {
    static let columns = 8
    static let allCategories = "All Categories"

    @Published var category = EmojiModel.allCategories { didSet { refresh(); resetSelection() } }
    @Published private(set) var sections: [EmojiSection] = []
    @Published var selection = GridPosition(section: 0, index: 0)
    @Published var keywordsEmoji: Emoji?
    @Published var keywordsText = ""
    @Published var keywordsFocusToken = 0
    @Published var tonePickerEmoji: Emoji?
    @Published var toneSelection = 0

    let store = EmojiStore.shared
    private let prefs = Preferences.shared
    private var cancellables: Set<AnyCancellable> = []
    private var keepStateOnNextShow = false
    var reopen: () -> Void = {}

    private lazy var byCharacter: [String: Emoji] = {
        var map: [String: Emoji] = [:]
        for group in EmojiData.groups { for emoji in group.emojis where map[emoji.e] == nil { map[emoji.e] = emoji } }
        return map
    }()

    var categories: [String] { [Self.allCategories] + EmojiData.groups.map(\.name) }

    override init() {
        super.init()
        store.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in DispatchQueue.main.async { self?.refresh() } }
            .store(in: &cancellables)
    }

    var selectedEmoji: Emoji? {
        guard sections.indices.contains(selection.section) else { return nil }
        let emojis = sections[selection.section].emojis
        return emojis.indices.contains(selection.index) ? emojis[selection.index] : nil
    }

    override func panelWillShow(targetApp: NSRunningApplication?) {
        if keepStateOnNextShow {
            keepStateOnNextShow = false
            focusToken += 1
            animateIn()
            return
        }
        super.panelWillShow(targetApp: targetApp)
    }

    override func willShow() {
        keywordsEmoji = nil
        tonePickerEmoji = nil
        if category != Self.allCategories { category = Self.allCategories }
        refresh()
        resetSelection()
    }

    override func queryChanged() {
        refresh()
        resetSelection()
    }

    private func resetSelection() {
        selection = GridPosition(section: sections.firstIndex { !$0.emojis.isEmpty } ?? 0, index: 0)
    }

    func refresh() {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        let groups = category == Self.allCategories ? EmojiData.groups : EmojiData.groups.filter { $0.name == category }
        var result: [EmojiSection] = []

        if !needle.isEmpty {
            let scored = groups.flatMap(\.emojis).compactMap { emoji -> (Emoji, Int)? in
                guard let score = score(emoji, needle) else { return nil }
                return (emoji, score - min(store.usage[emoji.e] ?? 0, 20))
            }
            let hits = scored.enumerated()
                .sorted { $0.element.1 != $1.element.1 ? $0.element.1 < $1.element.1 : $0.offset < $1.offset }
                .map(\.element.0)
            if !hits.isEmpty { result.append(EmojiSection(title: "Results", emojis: hits)) }
        } else {
            if category == Self.allCategories {
                let pinned = store.pinned.compactMap { byCharacter[$0] }
                if !pinned.isEmpty { result.append(EmojiSection(title: "Pinned", emojis: pinned)) }
                let frequent = store.frequent(limit: Self.columns * 2).compactMap { byCharacter[$0] }
                if !frequent.isEmpty { result.append(EmojiSection(title: "Frequently Used", emojis: frequent)) }
            }
            result += groups.map { EmojiSection(title: $0.name, emojis: $0.emojis) }
        }
        sections = result
        if selectedEmoji == nil { resetSelection() }
    }

    /// Lower is better; nil means no match. Every query word has to match the name or a keyword.
    func score(_ emoji: Emoji, _ needle: String) -> Int? {
        let name = emoji.n.lowercased()
        if name == needle { return 0 }
        let custom = store.customKeywords(emoji)
        if custom.contains(needle) { return 1 }
        if name.hasPrefix(needle) { return 2 }
        let nameWords = name.split(whereSeparator: { $0 == " " || $0 == "-" || $0 == ":" }).map(String.init)
        let words = needle.split(separator: " ").map(String.init)
        var total = 3
        for word in words {
            if nameWords.contains(where: { $0.hasPrefix(word) }) { continue }
            if custom.contains(where: { $0.hasPrefix(word) }) { continue }
            if emoji.keywords.contains(where: { $0.hasPrefix(word) }) { total += 2; continue }
            if name.contains(word) { total += 4; continue }
            return nil
        }
        return total + (emoji.isSymbol ? 10 : 0)
    }

    // MARK: Actions

    private func output(_ emoji: Emoji, tone: SkinTone? = nil) -> String {
        emoji.toned(tone ?? prefs.skinTone)
    }

    func primary() {
        guard let emoji = selectedEmoji else { return }
        if prefs.emojiPrimaryAction == .paste {
            paste(output(emoji), emoji)
        } else {
            copy(output(emoji), emoji)
        }
    }

    func paste(_ text: String, _ emoji: Emoji, keepOpen: Bool = false) {
        Paster.writeString(text)
        close()
        Paster.sendPaste()
        store.recordUse(emoji)
        if keepOpen {
            keepStateOnNextShow = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in self?.reopen() }
        }
    }

    func copy(_ text: String, _ emoji: Emoji?, message: String = "Copied to Clipboard") {
        Paster.writeString(text)
        if let emoji { store.recordUse(emoji) }
        close()
        HUD.show(message)
    }

    func startKeywords() {
        guard let emoji = selectedEmoji else { return }
        keywordsText = store.customKeywords(emoji).joined(separator: ", ")
        keywordsEmoji = emoji
        keywordsFocusToken += 1
    }

    func commitKeywords() {
        if let keywordsEmoji { store.setKeywords(keywordsEmoji, from: keywordsText) }
        keywordsEmoji = nil
        focusToken += 1
    }

    func startTonePicker() {
        guard let emoji = selectedEmoji, emoji.v != nil else { return }
        toneSelection = 0
        tonePickerEmoji = emoji
    }

    func toneOptions(_ emoji: Emoji) -> [String] { [emoji.e] + (emoji.v ?? []) }

    override func allActions() -> [PanelAction] {
        guard let emoji = selectedEmoji else { return [] }
        let text = output(emoji)
        let pasteTitle = "Paste to \(targetAppName ?? "Active App")"
        let pasteFirst = prefs.emojiPrimaryAction == .paste
        let pasteAction = PanelAction(title: pasteTitle, icon: "doc.on.clipboard", shortcut: pasteFirst ? .enter : .cmdEnter) { [weak self] in
            self?.paste(text, emoji)
        }
        let copyAction = PanelAction(title: "Copy to Clipboard", icon: "doc.on.doc", shortcut: pasteFirst ? .cmdEnter : .enter) { [weak self] in
            self?.copy(text, emoji)
        }
        var actions = (pasteFirst ? [pasteAction, copyAction] : [copyAction, pasteAction]) + [
            PanelAction(title: "Paste and Keep Window Open", icon: "macwindow.on.rectangle", shortcut: .shiftCmdEnter) { [weak self] in
                self?.paste(text, emoji, keepOpen: true)
            },
        ]
        if emoji.v != nil {
            actions.append(PanelAction(title: "Paste with Skin Tone…", icon: "hand.raised", shortcut: .optCmdV, run: startTonePicker))
        }
        actions += [
            PanelAction(title: "Copy Unicode", icon: "number", shortcut: .optShiftCmdC, section: 1) { [weak self] in
                self?.copy(emoji.unicodeString, nil)
            },
            PanelAction(title: "Copy Name", icon: "textformat", section: 1) { [weak self] in self?.copy(emoji.n, nil) },
            PanelAction(title: store.isPinned(emoji) ? "Unpin Emoji" : "Pin Emoji", icon: store.isPinned(emoji) ? "pin.slash" : "pin",
                        shortcut: .cmdPeriod, section: 2) { [weak self] in withAnimation(Theme.Motion.pin) { self?.store.togglePin(emoji); self?.refresh() } },
        ]
        if store.isPinned(emoji) {
            actions += [
                PanelAction(title: "Move Up in Pinned", icon: "arrow.up", shortcut: Shortcut(keyCode: kVK_UpArrow, modifiers: [.option, .command]),
                            section: 2) { [weak self] in self?.store.movePin(emoji, by: -1) },
                PanelAction(title: "Move Down in Pinned", icon: "arrow.down", shortcut: Shortcut(keyCode: kVK_DownArrow, modifiers: [.option, .command]),
                            section: 2) { [weak self] in self?.store.movePin(emoji, by: 1) },
            ]
        }
        actions.append(PanelAction(title: "Edit Custom Keywords", icon: "tag", shortcut: .cmdE, section: 2, run: startKeywords))
        if store.usage[emoji.e] != nil {
            actions.append(PanelAction(title: "Remove from Frequently Used", icon: "clock.arrow.circlepath", isDestructive: true, section: 3) { [weak self] in
                self?.store.resetUsage(emoji)
            })
        }
        return actions
    }

    // MARK: Keys

    override func handleKey(_ event: NSEvent) -> Bool {
        if let emoji = tonePickerEmoji {
            let options = toneOptions(emoji)
            switch Int(event.keyCode) {
            case kVK_LeftArrow: toneSelection = max(toneSelection - 1, 0)
            case kVK_RightArrow: toneSelection = min(toneSelection + 1, options.count - 1)
            case kVK_Return:
                tonePickerEmoji = nil
                paste(options[toneSelection], emoji)
            case kVK_Escape: tonePickerEmoji = nil
            default: break
            }
            return true
        }
        if keywordsEmoji != nil {
            switch Int(event.keyCode) {
            case kVK_Return: commitKeywords(); return true
            case kVK_Escape: keywordsEmoji = nil; focusToken += 1; return true
            default: return false
            }
        }
        return super.handleKey(event)
    }

    override func handleNavigation(_ event: NSEvent) -> Bool {
        guard !event.modifierFlags.contains(.command), selectedEmoji != nil else { return false }
        let columns = Self.columns
        var position = selection
        switch Int(event.keyCode) {
        case kVK_LeftArrow:
            // Left/right only move through the grid while the search text cursor has nothing to move over.
            if !query.isEmpty && position == GridPosition(section: firstSection, index: 0) { return false }
            position = step(position, by: -1)
        case kVK_RightArrow:
            position = step(position, by: 1)
        case kVK_UpArrow:
            let column = position.index % columns
            if position.index >= columns {
                position.index -= columns
            } else if let previous = (0..<position.section).last(where: { !sections[$0].emojis.isEmpty }) {
                let count = sections[previous].emojis.count
                let lastRowStart = (count - 1) / columns * columns
                position = GridPosition(section: previous, index: min(lastRowStart + column, count - 1))
            }
        case kVK_DownArrow:
            let column = position.index % columns
            let count = sections[position.section].emojis.count
            let rowStart = position.index / columns * columns
            if rowStart + columns < count {
                position.index = min(position.index + columns, count - 1)
            } else if let next = ((position.section + 1)..<sections.count).first(where: { !sections[$0].emojis.isEmpty }) {
                position = GridPosition(section: next, index: min(column, sections[next].emojis.count - 1))
            }
        default:
            return false
        }
        selection = position
        return true
    }

    private var firstSection: Int { sections.firstIndex { !$0.emojis.isEmpty } ?? 0 }

    func step(_ position: GridPosition, by offset: Int) -> GridPosition {
        var position = position
        position.index += offset
        if position.index < 0 {
            guard let previous = (0..<position.section).last(where: { !sections[$0].emojis.isEmpty }) else { return GridPosition(section: position.section, index: 0) }
            return GridPosition(section: previous, index: sections[previous].emojis.count - 1)
        }
        if position.index >= sections[position.section].emojis.count {
            guard let next = ((position.section + 1)..<sections.count).first(where: { !sections[$0].emojis.isEmpty }) else {
                return GridPosition(section: position.section, index: sections[position.section].emojis.count - 1)
            }
            return GridPosition(section: next, index: 0)
        }
        return position
    }
}
