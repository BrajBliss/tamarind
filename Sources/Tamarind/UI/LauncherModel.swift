import AppKit
import Carbon.HIToolbox
import SwiftUI

/// State and key handling shared by both launchers: search text, the ⌘K action panel,
/// the app being pasted into, and closing.
class LauncherModel: ObservableObject, PanelKeyHandler {
    @Published var query = "" { didSet { if query != oldValue { queryChanged() } } }
    @Published var isActionPanelOpen = false
    @Published var actionQuery = ""
    @Published var actionSelection = 0
    @Published var targetAppName: String?
    @Published var targetAppIcon: NSImage?
    /// Bumped on every show so the search field takes focus again.
    @Published var focusToken = 0
    @Published var isPresented = false

    var close: () -> Void = {}

    // MARK: Overridden by each launcher

    func queryChanged() {}
    func willShow() {}
    func allActions() -> [PanelAction] { [] }
    /// Arrow keys and other list navigation. Return true when handled.
    func handleNavigation(_ event: NSEvent) -> Bool { false }

    // MARK: Shared

    var visibleActions: [PanelAction] {
        let actions = allActions()
        let needle = actionQuery.trimmingCharacters(in: .whitespaces).lowercased()
        return needle.isEmpty ? actions : actions.filter { $0.title.lowercased().contains(needle) }
    }

    func panelWillShow(targetApp: NSRunningApplication?) {
        targetAppName = targetApp?.localizedName
        targetAppIcon = targetApp?.icon
        query = ""
        closeActionPanel()
        focusToken += 1
        willShow()
        animateIn()
    }

    /// A small scale-and-fade as the panel opens.
    func animateIn() {
        isPresented = false
        DispatchQueue.main.async {
            withAnimation(Theme.Motion.open) { self.isPresented = true }
        }
    }

    func toggleActionPanel() {
        isActionPanelOpen ? closeActionPanel() : openActionPanel()
    }

    func openActionPanel() {
        actionQuery = ""
        actionSelection = 0
        isActionPanelOpen = true
    }

    func closeActionPanel() {
        isActionPanelOpen = false
        actionQuery = ""
    }

    func run(_ action: PanelAction) {
        closeActionPanel()
        action.run()
    }

    func handleKey(_ event: NSEvent) -> Bool {
        if Shortcut.cmdK.matches(event) {
            toggleActionPanel()
            return true
        }
        if isActionPanelOpen { return handleActionPanelKey(event) }
        if Int(event.keyCode) == kVK_Escape {
            if query.isEmpty { close() } else { query = "" }
            return true
        }
        if Shortcut.cmdComma.matches(event) {
            close()
            AppDelegate.shared?.openSettings()
            return true
        }
        if let action = allActions().first(where: { $0.shortcut?.matches(event) == true }) {
            action.run()
            return true
        }
        if handleTextEditingShortcut(event) { return true }
        return handleNavigation(event)
    }

    private func handleTextEditingShortcut(_ event: NSEvent) -> Bool {
        let mods = event.modifierFlags.intersection([.command, .control, .option, .shift])
        guard mods == .command, let key = event.charactersIgnoringModifiers?.lowercased() else { return false }
        switch key {
        case "a": return NSApp.sendAction(#selector(NSText.selectAll(_:)), to: nil, from: nil)
        case "c": return NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: nil)
        case "v": return NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: nil)
        case "x": return NSApp.sendAction(#selector(NSText.cut(_:)), to: nil, from: nil)
        case "z": return NSApp.sendAction(Selector(("undo:")), to: nil, from: nil)
        default: return false
        }
    }

    /// While the action panel is open, typing filters actions instead of the main list.
    private func handleActionPanelKey(_ event: NSEvent) -> Bool {
        let actions = visibleActions
        switch Int(event.keyCode) {
        case kVK_Escape:
            closeActionPanel()
        case kVK_UpArrow:
            actionSelection = max(actionSelection - 1, 0)
        case kVK_DownArrow:
            actionSelection = min(actionSelection + 1, max(actions.count - 1, 0))
        case kVK_Return:
            if actions.indices.contains(actionSelection) { run(actions[actionSelection]) }
        case kVK_Delete:
            if !actionQuery.isEmpty { actionQuery.removeLast() }
            actionSelection = 0
        default:
            if let action = allActions().first(where: { $0.shortcut?.matches(event) == true }) {
                run(action)
            } else if let chars = event.characters, !chars.isEmpty,
                      event.modifierFlags.intersection([.command, .control]).isEmpty,
                      chars.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) }) {
                actionQuery += chars
                actionSelection = 0
            }
        }
        return true
    }
}
