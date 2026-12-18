import AppKit
import Quartz
import SwiftUI

/// Something that gets first look at key presses while its panel is open.
protocol PanelKeyHandler: AnyObject {
    /// Return true to swallow the event (it never reaches the search field).
    func handleKey(_ event: NSEvent) -> Bool
    func panelWillShow(targetApp: NSRunningApplication?)
}

/// A borderless panel that takes keyboard focus without activating Tamarind, so the app the
/// user was in stays frontmost and a simulated ⌘V lands there.
final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init(size: NSSize) {
        super.init(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        hidesOnDeactivate = false
        isMovableByWindowBackground = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        isReleasedWhenClosed = false
    }
}

final class PanelController: NSObject, NSWindowDelegate {
    let panel: FloatingPanel
    private let baseSize: NSSize
    private weak var handler: PanelKeyHandler?
    private var keyMonitor: Any?

    init<Content: View>(size: NSSize, handler: PanelKeyHandler, @ViewBuilder content: () -> Content) {
        baseSize = size
        panel = FloatingPanel(size: size)
        self.handler = handler
        super.init()
        let hosting = NSHostingView(rootView: content().frame(maxWidth: .infinity, maxHeight: .infinity))
        hosting.frame = NSRect(origin: .zero, size: size)
        panel.contentView = hosting
        panel.delegate = self
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() {
        isVisible ? hide() : show()
    }

    func show() {
        let scale = Preferences.shared.appScale.factor
        let targetSize = NSSize(width: round(baseSize.width * scale), height: round(baseSize.height * scale))
        if panel.frame.size != targetSize {
            panel.setContentSize(targetSize)
        }
        let target = NSWorkspace.shared.frontmostApplication
        handler?.panelWillShow(targetApp: target?.bundleIdentifier == Bundle.main.bundleIdentifier ? nil : target)
        position()
        panel.makeKeyAndOrderFront(nil)
        installMonitor()
    }

    func hide() {
        removeMonitor()
        if QLPreviewPanel.sharedPreviewPanelExists(), let ql = QLPreviewPanel.shared(), ql.isVisible {
            ql.orderOut(nil)
        }
        panel.orderOut(nil)
    }

    /// Clicking anywhere else closes the panel, like a launcher.
    func windowDidResignKey(_ notification: Notification) {
        if QLPreviewPanel.sharedPreviewPanelExists(), let ql = QLPreviewPanel.shared(), ql.isVisible {
            return
        }
        if panel.attachedSheet == nil { hide() }
    }

    private func position() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { return }
        let size = panel.frame.size
        // Slightly above centre, where a launcher usually sits.
        let origin = NSPoint(x: frame.midX - size.width / 2, y: frame.minY + frame.height * 0.62 - size.height / 2)
        panel.setFrameOrigin(origin)
    }

    private func installMonitor() {
        removeMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window === self.panel else { return event }
            return self.handler?.handleKey(event) == true ? nil : event
        }
    }

    private func removeMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }
}
