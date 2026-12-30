import AppKit
import SwiftUI

extension View {
    func surface(cornerRadius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return clipShape(shape)
            .glassEffect(.regular.tint(Theme.Palette.glassTint), in: shape)
            .overlay(shape.strokeBorder(Theme.Palette.hairline, lineWidth: 1))
    }
}

/// A borderless text field that grabs focus whenever `focusToken` changes.
struct SearchField: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String
    var focusToken: Int

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: round(17 * Preferences.shared.appScale.factor))
        field.placeholderString = placeholder
        field.delegate = context.coordinator
        field.cell?.usesSingleLineMode = true
        field.cell?.lineBreakMode = .byTruncatingTail
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.text = $text
        field.font = .systemFont(ofSize: round(17 * Preferences.shared.appScale.factor))
        if field.stringValue != text && (field.currentEditor() == nil || text.isEmpty) {
            field.stringValue = text
        }
        field.placeholderString = placeholder
        if context.coordinator.lastFocusToken != focusToken {
            context.coordinator.lastFocusToken = focusToken
            DispatchQueue.main.async {
                field.window?.makeFirstResponder(field)
                field.currentEditor()?.selectedRange = NSRange(location: field.stringValue.count, length: 0)
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var text: Binding<String>
        var lastFocusToken = -1
        init(text: Binding<String>) { self.text = text }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            text.wrappedValue = field.stringValue
        }
    }
}

struct KeyCap: View {
    var glyph: String

    var body: some View {
        Text(glyph)
            .font(Theme.Typography.keyCap)
            .foregroundStyle(.secondary)
            .frame(minWidth: Theme.Size.keyCap, minHeight: Theme.Size.keyCap)
            .padding(.horizontal, glyph.count > 1 ? 5 : 0)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.keyCap, style: .continuous)
                    .fill(Theme.Palette.keyCap)
                    .shadow(color: .black.opacity(0.18), radius: 0, y: 1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.keyCap, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.14), .clear], startPoint: .top, endPoint: .bottom), lineWidth: 0.5)
            )
    }
}

struct ShortcutView: View {
    var shortcut: Shortcut
    var body: some View {
        HStack(spacing: Theme.Spacing.xxs) { ForEach(Array(shortcut.glyphs.enumerated()), id: \.offset) { KeyCap(glyph: $0.element) } }
    }
}

/// The search row at the top: field on the left, an optional filter on the right.
struct LauncherSearchBar<Accessory: View>: View {
    @Binding var text: String
    var placeholder: String
    var focusToken: Int
    @ViewBuilder var accessory: () -> Accessory

    var body: some View {
        HStack(spacing: 12) {
            SearchField(text: $text, placeholder: placeholder, focusToken: focusToken)
            accessory()
        }
        .padding(.horizontal, Theme.Spacing.xxl)
        .frame(height: Theme.Size.searchBar)
    }
}

/// The bar along the bottom: what you're in on the left, the main action and ⌘K on the right.
struct LauncherFooter: View {
    var title: String
    var icon: String
    var primaryTitle: String?
    var primaryShortcut: Shortcut = .enter
    var onPrimary: () -> Void
    var onActions: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(.secondary)
            Text(title).font(Theme.Typography.caption).foregroundStyle(.secondary).lineLimit(1)
            Spacer()
            if let primaryTitle {
                Button(action: onPrimary) {
                    HStack(spacing: 6) {
                        Text(primaryTitle).font(Theme.Typography.captionStrong)
                        ShortcutView(shortcut: primaryShortcut)
                    }
                }
                .buttonStyle(.plain)
                Divider().frame(height: 14)
            }
            Button(action: onActions) {
                HStack(spacing: 6) {
                    Text("Actions").font(Theme.Typography.captionStrong)
                    ShortcutView(shortcut: .cmdK)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .frame(height: Theme.Size.footer)
        .background(Theme.Palette.footer)
    }
}

/// The ⌘K panel: actions grouped in sections, each with its shortcut.
struct ActionPanelView: View {
    @ObservedObject var model: LauncherModel

    var body: some View {
        let actions = model.visibleActions
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 1) {
                        ForEach(Array(actions.enumerated()), id: \.element.id) { index, action in
                            if index > 0, actions[index - 1].section != action.section {
                                Divider().padding(.vertical, 4)
                            }
                            row(action, selected: index == model.actionSelection)
                                .id(index)
                                .onTapGesture { model.run(action) }
                        }
                        if actions.isEmpty {
                            Text("No actions").font(Theme.Typography.caption).foregroundStyle(.secondary).padding(10)
                        }
                    }
                    .padding(6)
                }
                .onChange(of: model.actionSelection) { _, index in proxy.scrollTo(index) }
            }
            .frame(maxHeight: 300)
            Divider()
            HStack {
                Text(model.actionQuery.isEmpty ? "Search for actions…" : model.actionQuery)
                    .font(.system(size: 13))
                    .foregroundStyle(model.actionQuery.isEmpty ? .tertiary : .primary)
                Spacer()
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
        }
        .frame(width: Theme.Size.actionPanelWidth)
        .fixedSize(horizontal: false, vertical: true)
        .surface(cornerRadius: Theme.Radius.actionPanel)
        .shadow(color: .black.opacity(0.25), radius: 16, y: 6)
    }

    private func row(_ action: PanelAction, selected: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: action.icon)
                .frame(width: 16)
                .foregroundStyle(action.isDestructive ? Theme.Palette.destructive : .secondary)
            Text(action.title)
                .font(.system(size: 13))
                .foregroundStyle(action.isDestructive ? Theme.Palette.destructive : .primary)
            Spacer()
            if let shortcut = action.shortcut { ShortcutView(shortcut: shortcut) }
        }
        .padding(.horizontal, Theme.Spacing.m)
        .frame(height: Theme.Size.actionRow)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.actionRow, style: .continuous).fill(selected ? Theme.Palette.selection : .clear))
        .contentShape(Rectangle())
    }
}

/// The whole launcher frame: blurred rounded window, search bar, content, footer, ⌘K overlay.
struct LauncherFrame<Accessory: View, Content: View>: View {
    @ObservedObject var model: LauncherModel
    @ObservedObject private var prefs = Preferences.shared
    var placeholder: String
    var footerTitle: String
    var footerIcon: String
    var primaryTitle: String?
    var onPrimary: () -> Void
    @ViewBuilder var accessory: () -> Accessory
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            LauncherSearchBar(text: $model.query, placeholder: placeholder, focusToken: model.focusToken, accessory: accessory)
            Divider()
            content().frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            LauncherFooter(
                title: footerTitle,
                icon: footerIcon,
                primaryTitle: primaryTitle,
                onPrimary: onPrimary,
                onActions: { model.toggleActionPanel() }
            )
        }
        .overlay(alignment: .bottomTrailing) {
            if model.isActionPanelOpen {
                ActionPanelView(model: model).padding(.trailing, 12).padding(.bottom, 48)
            }
        }
        .surface(cornerRadius: Theme.Radius.window)
        .scaleEffect(model.isPresented ? 1 : Theme.Motion.openScale)
        .opacity(model.isPresented ? 1 : 0)
    }
}

/// A brief "Copied to Clipboard" style confirmation at the bottom of the screen.
enum HUD {
    private static var window: NSPanel?
    private static var hideWork: DispatchWorkItem?

    static func show(_ message: String, symbol: String = "checkmark.circle.fill") {
        let view = HStack(spacing: 8) {
            Image(systemName: symbol)
            Text(message).font(.system(size: 13, weight: .medium))
        }
        .padding(.horizontal, 16)
        .frame(height: 36)
        .surface(cornerRadius: Theme.Radius.hud)
        .fixedSize()

        let hosting = NSHostingView(rootView: view)
        let size = hosting.fittingSize
        let panel = window ?? {
            let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
            panel.level = .statusBar
            panel.backgroundColor = .clear
            panel.isOpaque = false
            panel.ignoresMouseEvents = true
            panel.collectionBehavior = [.canJoinAllSpaces, .transient]
            window = panel
            return panel
        }()
        panel.contentView = hosting
        if let frame = (NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main)?.visibleFrame {
            panel.setFrame(NSRect(x: frame.midX - size.width / 2, y: frame.minY + 80, width: size.width, height: size.height), display: true)
        }
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        hideWork?.cancel()
        let work = DispatchWorkItem {
            NSAnimationContext.runAnimationGroup({ $0.duration = Theme.Motion.hudFade; panel.animator().alphaValue = 0 }) { panel.orderOut(nil) }
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Theme.Motion.hudDuration, execute: work)
    }
}

/// A soft, friendly message when a list has nothing to show.
struct FriendlyEmptyState: View {
    var symbol: String
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 56, height: 56)
                .background(Circle().fill(Theme.Palette.fillMuted))
            Text(title).font(Theme.Typography.emptyTitle).lineLimit(1).truncationMode(.middle)
            Text(message)
                .font(Theme.Typography.emptyMessage).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
        }
        .padding(Theme.Spacing.xxxl)
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }
}

/// Hoverable, clickable action button with an optional keycap shortcut for overlay modals.
struct ModalActionButton: View {
    var title: String
    var keyGlyph: String? = nil
    var shortcut: Shortcut? = nil
    var isDestructive: Bool = false
    var action: () -> Void
    @StateObject private var isHovered = Box(false)

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 12, weight: isDestructive ? .medium : .regular))
                    .foregroundStyle(isDestructive ? Theme.Palette.destructive : .primary)
                if let keyGlyph { KeyCap(glyph: keyGlyph) }
                if let shortcut { ShortcutView(shortcut: shortcut) }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                    .fill(isHovered.value ? (isDestructive ? Color.red.opacity(0.18) : Theme.Palette.selection) : .clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered.value = $0 }
    }
}
