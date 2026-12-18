import AppKit
import Carbon.HIToolbox
import Combine
import Quartz
import SwiftUI
import UniformTypeIdentifiers

enum ClipFilter: String, CaseIterable, Identifiable {
    case all, text, images, files, links, emails, colors
    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "All Types"
        case .text: return "Text"
        case .images: return "Images"
        case .files: return "Files"
        case .links: return "Links"
        case .emails: return "Emails"
        case .colors: return "Colors"
        }
    }

    func includes(_ kind: ClipKind) -> Bool {
        switch self {
        case .all: return true
        case .text: return kind == .text
        case .images: return kind == .image
        case .files: return kind == .file
        case .links: return kind == .link
        case .emails: return kind == .email
        case .colors: return kind == .color
        }
    }
}

struct ClipSection: Identifiable {
    var id: String { title }
    var title: String
    var items: [ClipItem]
}

/// A question that has to be answered before something destructive happens.
struct PendingConfirmation {
    var title: String
    var message: String
    var confirmTitle: String
    var action: () -> Void
}

final class ClipboardModel: LauncherModel {
    @Published var filter: ClipFilter = .all { didSet { refresh() } }
    @Published private(set) var sections: [ClipSection] = []
    @Published var selectedID: UUID?
    @Published var renamingID: UUID?
    @Published var renameText = ""
    @Published var renameFocusToken = 0
    @Published var confirmation: PendingConfirmation?
    @Published var isDeleteChooserOpen = false
    @Published var deleteChoice = 0
    @Published var scrollToTopToken = 0

    static let deleteWindows: [(label: String, minutes: Int?)] = [
        ("Last 5 Minutes", 5), ("Last 15 Minutes", 15), ("Last 30 Minutes", 30),
        ("Last Hour", 60), ("Last 24 Hours", 1440), ("All Entries", nil),
    ]

    let store = ClipboardStore.shared
    private let prefs = Preferences.shared
    private var cancellables: Set<AnyCancellable> = []

    override init() {
        super.init()
        store.$items
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)
    }

    var flatItems: [ClipItem] { sections.flatMap(\.items) }

    var selectedItem: ClipItem? {
        flatItems.first { $0.id == selectedID }
    }

    override func queryChanged() {
        refresh()
        selectedID = flatItems.first?.id
    }

    override func willShow() {
        filter = .all
        renamingID = nil
        confirmation = nil
        isDeleteChooserOpen = false
        refresh()
        selectedID = flatItems.first?.id
    }

    func refresh() {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        let matching = store.items.filter { item in
            filter.includes(item.kind) && (needle.isEmpty || item.searchText.contains(needle))
        }
        let pinned = matching.filter(\.isPinned).sorted { ($0.pinnedAt ?? .distantPast) > ($1.pinnedAt ?? .distantPast) }
        let rest = matching.filter { !$0.isPinned }.sorted { $0.lastCopied > $1.lastCopied }

        var result: [ClipSection] = []
        if !pinned.isEmpty { result.append(ClipSection(title: "Pinned", items: pinned)) }
        let calendar = Calendar.current
        var buckets: [(String, [ClipItem])] = [("Today", []), ("Yesterday", []), ("Previous 7 Days", []), ("Older", [])]
        for item in rest {
            let date = item.lastCopied
            let index: Int
            if calendar.isDateInToday(date) { index = 0 }
            else if calendar.isDateInYesterday(date) { index = 1 }
            else if date > Date().addingTimeInterval(-7 * 86_400) { index = 2 }
            else { index = 3 }
            buckets[index].1.append(item)
        }
        result += buckets.filter { !$0.1.isEmpty }.map { ClipSection(title: $0.0, items: $0.1) }
        sections = result
        if selectedItem == nil { selectedID = flatItems.first?.id }
    }

    // MARK: Actions

    var primaryTitle: String { "Copy to Clipboard" }

    func primary() {
        guard let item = selectedItem else { return }
        copy(item)
    }

    func copy(_ item: ClipItem, plain: Bool? = nil) {
        Paster.write(store.pasteboardItems(for: item, plainText: plain ?? prefs.preferPlainText))
        store.markUsed(item.id)
        close()
        HUD.show("Copied to Clipboard")
    }

    func saveAsFile(_ item: ClipItem) {
        close()
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSSavePanel()
        panel.canCreateDirectories = true

        if item.kind == .image {
            panel.allowedContentTypes = [.png, .jpeg, .tiff]
            let baseName = (item.customTitle?.isEmpty == false ? item.customTitle! : "Image")
                .replacingOccurrences(of: "/", with: "-")
            panel.nameFieldStringValue = "\(baseName).png"
            guard panel.runModal() == .OK, let dest = panel.url,
                  let png = try? Data(contentsOf: store.blobURL(item, "png")) else { return }
            let ext = dest.pathExtension.lowercased()
            let outputData: Data?
            if (ext == "jpg" || ext == "jpeg"), let rep = NSBitmapImageRep(data: png) {
                outputData = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92])
            } else if (ext == "tif" || ext == "tiff"), let rep = NSBitmapImageRep(data: png) {
                outputData = rep.representation(using: .tiff, properties: [:])
            } else {
                outputData = png
            }
            guard let data = outputData else { return }
            do {
                try data.write(to: dest, options: .atomic)
                HUD.show("Saved \(dest.lastPathComponent)")
            } catch {
                HUD.show("Could Not Save File", symbol: "exclamationmark.circle.fill")
            }
        } else if item.kind == .file, let first = item.filePaths.first {
            let source = URL(fileURLWithPath: first)
            panel.nameFieldStringValue = source.lastPathComponent
            guard panel.runModal() == .OK, let dest = panel.url else { return }
            do {
                if FileManager.default.fileExists(atPath: dest.path) {
                    try FileManager.default.removeItem(at: dest)
                }
                try FileManager.default.copyItem(at: source, to: dest)
                HUD.show("Saved \(dest.lastPathComponent)")
            } catch {
                HUD.show("Could Not Save File", symbol: "exclamationmark.circle.fill")
            }
        }
    }

    func startRename() {
        guard let item = selectedItem else { return }
        renameText = item.customTitle ?? item.displayTitle
        renamingID = item.id
        renameFocusToken += 1
    }

    func commitRename() {
        if let renamingID { store.rename(renamingID, to: renameText) }
        renamingID = nil
        focusToken += 1
    }

    func deleteSelected() {
        guard let item = selectedItem else { return }
        let items = flatItems
        let index = items.firstIndex(of: item) ?? 0
        store.delete([item.id])
        let remaining = flatItems
        selectedID = remaining.isEmpty ? nil : remaining[min(index, remaining.count - 1)].id
    }

    func confirmDeleteAll() {
        confirmation = PendingConfirmation(
            title: "Delete All Entries?",
            message: "This removes your whole clipboard history, pinned entries included. This can't be undone.",
            confirmTitle: "Delete All"
        ) { [weak self] in self?.store.deleteAll() }
    }

    func confirmDelete(last minutes: Int, label: String) {
        confirmation = PendingConfirmation(
            title: "Delete Entries From the \(label)?",
            message: "Pinned entries are kept. This can't be undone.",
            confirmTitle: "Delete"
        ) { [weak self] in self?.store.delete(since: TimeInterval(minutes * 60)) }
    }

    func openDeleteChooser() {
        deleteChoice = 0
        isDeleteChooserOpen = true
    }

    private func chooseDelete() {
        isDeleteChooserOpen = false
        let choice = Self.deleteWindows[deleteChoice]
        if let minutes = choice.minutes { confirmDelete(last: minutes, label: choice.label) } else { confirmDeleteAll() }
    }

    func cycleFilter() {
        let all = ClipFilter.allCases
        let index = all.firstIndex(of: filter) ?? 0
        filter = all[(index + 1) % all.count]
    }

    override func allActions() -> [PanelAction] {
        guard let item = selectedItem else {
            return [PanelAction(title: "Change Type Filter", icon: "line.3.horizontal.decrease", shortcut: .cmdP, run: cycleFilter)]
        }
        var actions: [PanelAction] = [
            PanelAction(title: "Copy to Clipboard", icon: "doc.on.doc", shortcut: .enter) { [weak self] in self?.copy(item) }
        ]
        if item.kind != .image && item.kind != .file && (item.hasRTF || item.hasHTML || !prefs.preferPlainText) {
            actions.append(PanelAction(title: "Copy as Plain Text", icon: "textformat", shortcut: .shiftCmdV) { [weak self] in
                self?.copy(item, plain: true)
            })
        }
        if item.kind == .link, let text = item.text, let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)) {
            actions.append(PanelAction(title: "Open in Browser", icon: "safari", shortcut: .cmdO) { [weak self] in
                self?.close()
                NSWorkspace.shared.open(url)
            })
        }
        if item.kind == .file, let path = item.filePaths.first {
            actions.append(PanelAction(title: "Show in Finder", icon: "folder", shortcut: .cmdO) { [weak self] in
                self?.close()
                NSWorkspace.shared.activateFileViewerSelecting(item.filePaths.map { URL(fileURLWithPath: $0) })
                _ = path
            })
        }
        if item.kind == .image || item.kind == .file {
            actions.append(PanelAction(title: "Quick Look", icon: "eye", shortcut: .cmdY) { [weak self] in
                self?.quickLook(item)
            })
            actions.append(PanelAction(title: "Save as File…", icon: "square.and.arrow.down", shortcut: .cmdS) { [weak self] in
                self?.saveAsFile(item)
            })
        }
        if let recognized = item.recognizedText {
            actions.append(PanelAction(title: "Copy Text from Image", icon: "text.viewfinder", shortcut: nil) { [weak self] in
                Paster.writeString(recognized)
                self?.close()
                HUD.show("Copied Text to Clipboard")
            })
        }
        actions += [
            PanelAction(title: "Rename Entry", icon: "pencil", shortcut: .cmdE, section: 1, run: startRename),
            PanelAction(title: item.isPinned ? "Unpin Entry" : "Pin Entry", icon: item.isPinned ? "pin.slash" : "pin",
                        shortcut: .cmdPeriod, section: 1) { [weak self] in
                let shouldScrollTop = !item.isPinned
                withAnimation(Theme.Motion.pin) {
                    self?.store.togglePin(item.id)
                    self?.refresh()
                    if shouldScrollTop { self?.scrollToTopToken += 1 }
                }
            },
            PanelAction(title: "Change Type Filter", icon: "line.3.horizontal.decrease", shortcut: .cmdP, section: 1, run: cycleFilter),
            PanelAction(title: "Delete Entry", icon: "trash", shortcut: .cmdX, isDestructive: true, section: 2, run: deleteSelected),
            PanelAction(title: "Delete Entries…", icon: "clock.arrow.circlepath", shortcut: .shiftCmdX, isDestructive: true, section: 2, run: openDeleteChooser),
            PanelAction(title: "Delete All Entries", icon: "trash.slash", isDestructive: true, section: 2, run: confirmDeleteAll),
        ]
        return actions
    }

    private func with(_ action: PanelAction, _ shortcut: Shortcut) -> PanelAction {
        var action = action
        action.shortcut = shortcut
        return action
    }

    // MARK: Keys

    override func handleKey(_ event: NSEvent) -> Bool {
        if let confirmation {
            switch Int(event.keyCode) {
            case kVK_Return:
                self.confirmation = nil
                confirmation.action()
            case kVK_Escape:
                self.confirmation = nil
            default: break
            }
            return true
        }
        if isDeleteChooserOpen {
            switch Int(event.keyCode) {
            case kVK_UpArrow: deleteChoice = max(deleteChoice - 1, 0)
            case kVK_DownArrow: deleteChoice = min(deleteChoice + 1, Self.deleteWindows.count - 1)
            case kVK_Return: chooseDelete()
            case kVK_Escape: isDeleteChooserOpen = false
            default: break
            }
            return true
        }
        if renamingID != nil {
            switch Int(event.keyCode) {
            case kVK_Return: commitRename(); return true
            case kVK_Escape: renamingID = nil; focusToken += 1; return true
            default: return false
            }
        }
        return super.handleKey(event)
    }

    override func handleNavigation(_ event: NSEvent) -> Bool {
        let items = flatItems
        guard !items.isEmpty else { return false }
        let index = items.firstIndex { $0.id == selectedID } ?? 0
        let nextItem: ClipItem
        switch Int(event.keyCode) {
        case kVK_UpArrow:
            nextItem = items[max(index - 1, 0)]
        case kVK_DownArrow:
            nextItem = items[min(index + 1, items.count - 1)]
        default:
            return false
        }
        selectedID = nextItem.id
        syncQuickLookIfVisible(for: nextItem)
        return true
    }

    func syncQuickLookIfVisible(for item: ClipItem) {
        guard QLPreviewPanel.sharedPreviewPanelExists(), let ql = QLPreviewPanel.shared(), ql.isVisible else { return }
        if item.kind == .image || item.kind == .file {
            quickLook(item)
        }
    }

    func quickLook(_ item: ClipItem) {
        let urls: [URL]
        if item.kind == .image {
            urls = store.imageURL(for: item).map { [$0] } ?? []
        } else {
            urls = item.filePaths.map { URL(fileURLWithPath: $0) }.filter { FileManager.default.fileExists(atPath: $0.path) }
        }
        guard !urls.isEmpty else { return }
        QuickLookCoordinator.shared.preview(urls: urls, model: self)
    }
}

private final class QuickLookCoordinator: NSObject, QLPreviewPanelDataSource, QLPreviewPanelDelegate {
    static let shared = QuickLookCoordinator()
    private var urls: [URL] = []
    private weak var activeModel: ClipboardModel?

    func preview(urls: [URL], model: ClipboardModel) {
        self.urls = urls
        self.activeModel = model
        guard let panel = QLPreviewPanel.shared() else { return }
        if panel.isVisible {
            panel.reloadData()
        } else {
            panel.dataSource = self
            panel.delegate = self
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
            panel.reloadData()
        }
    }

    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { urls.count }
    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! { urls[index] as NSURL }

    func previewPanel(_ panel: QLPreviewPanel!, handle event: NSEvent!) -> Bool {
        guard event.type == .keyDown else { return false }
        let code = Int(event.keyCode)
        if code == kVK_UpArrow || code == kVK_DownArrow {
            return activeModel?.handleNavigation(event) ?? false
        }
        if code == kVK_Escape || Shortcut.cmdY.matches(event) {
            panel.orderOut(nil)
            return true
        }
        return false
    }
}
