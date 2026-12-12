import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    static private(set) weak var shared: AppDelegate?

    private let prefs = Preferences.shared
    private var statusItem: NSStatusItem!
    private var clipboardPanel: PanelController!
    private var emojiPanel: PanelController!
    private let clipboardModel = ClipboardModel()
    private let emojiModel = EmojiModel()
    private var windows: [String: NSWindow] = [:]
    private var hotKeyIDs: [UInt32] = []
    private(set) var failedHotKeys: [String] = []

    override init() {
        super.init()
        AppDelegate.shared = self
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let size = NSSize(width: Theme.Size.panel.width, height: Theme.Size.panel.height)
        clipboardPanel = PanelController(size: size, handler: clipboardModel) { ClipboardView(model: clipboardModel) }
        emojiPanel = PanelController(size: size, handler: emojiModel) { EmojiView(model: emojiModel) }
        clipboardModel.close = { [weak self] in self?.clipboardPanel.hide() }
        emojiModel.close = { [weak self] in self?.emojiPanel.hide() }
        emojiModel.reopen = { [weak self] in self?.emojiPanel.show() }

        setUpStatusItem()
        prefs.onHotKeysChanged = { [weak self] in self?.registerHotKeys() }
        registerHotKeys()
        ClipboardStore.shared.start()
        DispatchQueue.global(qos: .utility).async { _ = EmojiData.groups }

        if !Paster.isTrusted { Paster.requestAccess() }
        if prefs.checkForUpdatesAutomatically { UpdateChecker.shared.checkForUpdates(silent: true) }
    }

    private func setUpStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = Self.menuBarIcon
        rebuildMenu()
    }

    private func rebuildMenu() {
        let menu = NSMenu()
        let clipboard = NSMenuItem(title: "Clipboard History  \(prefs.clipboardHotKey.displayString)", action: #selector(showClipboard), keyEquivalent: "")
        let emoji = NSMenuItem(title: "Search Emoji & Symbols  \(prefs.emojiHotKey.displayString)", action: #selector(showEmoji), keyEquivalent: "")
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        let faq = NSMenuItem(title: "Help & FAQ", action: #selector(openFAQ), keyEquivalent: "")
        let privacy = NSMenuItem(title: "Privacy", action: #selector(openPrivacy), keyEquivalent: "")
        let feedback = NSMenuItem(title: "Send Feedback…", action: #selector(sendFeedback), keyEquivalent: "")
        let updates = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        let about = NSMenuItem(title: "About Tamarind", action: #selector(openAbout), keyEquivalent: "")
        let quit = NSMenuItem(title: "Quit Tamarind", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        [clipboard, emoji, settings, faq, privacy, feedback, updates, about].forEach { $0.target = self }
        menu.items = [clipboard, emoji, .separator(), settings, faq, privacy, feedback, updates, about, .separator(), quit]
        statusItem.menu = menu
    }

    func registerHotKeys() {
        suspendHotKeys()
        failedHotKeys = []
        let pairs: [(KeyCombo?, () -> Void)] = [
            (prefs.clipboardHotKey, { [weak self] in self?.toggle(self?.clipboardPanel, other: self?.emojiPanel) }),
            (prefs.emojiHotKey, { [weak self] in self?.toggle(self?.emojiPanel, other: self?.clipboardPanel) }),
            (prefs.pasteSequentiallyHotKey, { PasteSequence.pasteNext() }),
            (prefs.resetSequenceHotKey, { PasteSequence.reset() }),
        ]
        for case let (combo?, handler) in pairs {
            if let id = HotKeyCenter.shared.register(combo, handler: handler) {
                hotKeyIDs.append(id)
            } else {
                failedHotKeys.append(combo.displayString)
            }
        }
        rebuildMenu()
        prefs.objectWillChange.send()
    }

    /// While a shortcut is being recorded, the current ones mustn't fire.
    func suspendHotKeys() {
        hotKeyIDs.forEach { HotKeyCenter.shared.unregister($0) }
        hotKeyIDs = []
    }

    private func toggle(_ panel: PanelController?, other: PanelController?) {
        if other?.isVisible == true { other?.hide() }
        panel?.toggle()
    }

    @objc private func showClipboard() { toggle(clipboardPanel, other: emojiPanel) }
    @objc private func showEmoji() { toggle(emojiPanel, other: clipboardPanel) }

    @objc func openSettings() { show(window: "settings", title: "Tamarind Settings") { SettingsView() } }
    @objc func openFAQ() { show(window: "faq", title: "Tamarind Help & FAQ") { FAQView() } }
    @objc func openPrivacy() { show(window: "privacy", title: "Tamarind Privacy") { PrivacyView() } }
    @objc func checkForUpdates() { UpdateChecker.shared.checkForUpdates(silent: false) }

    @objc func openAbout() { show(window: "about", title: "About Tamarind") { AboutView() } }

    @objc func sendFeedback() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        let os = ProcessInfo.processInfo.operatingSystemVersionString
        let body = "**Tamarind:** \(version) (\(build))\n**macOS:** \(os)\n\n<!-- Describe your feedback or issue below (no clipboard data is included) -->\n"
        var components = URLComponents(string: "https://github.com/BrajBliss/tamarind/issues/new")!
        components.queryItems = [
            URLQueryItem(name: "labels", value: "feedback"),
            URLQueryItem(name: "title", value: "[Feedback] "),
            URLQueryItem(name: "body", value: body),
        ]
        if let url = components.url { NSWorkspace.shared.open(url) }
    }

    private func show<Content: View>(window key: String, title: String, content: () -> Content) {
        let window = windows[key] ?? {
            let window = NSWindow(contentViewController: NSHostingController(rootView: content()))
            window.title = title
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            windows[key] = window
            return window
        }()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    /// The pod from the app icon as a template image, so macOS tints it for light and dark menu bars.
    private static let menuBarIcon: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let lobes: [(CGFloat, CGFloat, CGFloat)] = [(4.6, 6.2, 3.1), (8.9, 7.6, 3.4), (13.2, 8.7, 3.1)]
            let spine = NSBezierPath()
            spine.move(to: NSPoint(x: lobes[0].0, y: lobes[0].1))
            spine.curve(to: NSPoint(x: lobes[2].0, y: lobes[2].1), controlPoint1: NSPoint(x: 6.8, y: 7.4), controlPoint2: NSPoint(x: 11, y: 8.6))
            spine.lineWidth = 4.6
            spine.lineCapStyle = .round
            NSColor.black.set()
            spine.stroke()
            for (x, y, r) in lobes { NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: r * 2, height: r * 2)).fill() }
            let stem = NSBezierPath()
            stem.move(to: NSPoint(x: 15.4, y: 10.4))
            stem.curve(to: NSPoint(x: 17, y: 14.6), controlPoint1: NSPoint(x: 16.4, y: 11.4), controlPoint2: NSPoint(x: 16.9, y: 13))
            stem.lineWidth = 1.3
            stem.lineCapStyle = .round
            stem.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Tamarind"
        return image
    }()
}
