import AppKit
import SwiftUI

struct ClipboardView: View {
    @ObservedObject var model: ClipboardModel

    var body: some View {
        LauncherFrame(
            model: model,
            placeholder: "Type to filter entries…",
            footerTitle: "Clipboard History",
            footerIcon: "list.clipboard",
            primaryTitle: model.selectedItem == nil ? nil : model.primaryTitle,
            onPrimary: model.primary,
            accessory: {
                Picker("", selection: $model.filter) {
                    ForEach(ClipFilter.allCases) { Text($0.title).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
            },
            content: {
                if model.flatItems.isEmpty {
                    if model.query.isEmpty && model.filter == .all {
                        FriendlyEmptyState(
                            symbol: "doc.on.clipboard",
                            title: "Nothing copied yet",
                            message: "Copy anything with ⌘C and it shows up here, ready to paste again."
                        )
                    } else {
                        FriendlyEmptyState(
                            symbol: "magnifyingglass",
                            title: model.query.isEmpty ? "No \(model.filter.title.lowercased()) yet" : "No matches for “\(model.query)”",
                            message: "Try fewer words, or press ⌘P to change the type filter."
                        )
                    }
                } else {
                    HStack(spacing: 0) {
                        ClipList(model: model).frame(width: Theme.Size.listWidth)
                        Divider()
                        if let item = model.selectedItem {
                            ClipPreview(item: item, store: model.store).frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        )
        .overlay { overlays }
    }

    @ViewBuilder private var overlays: some View {
        if model.renamingID != nil {
            Dimmed {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Rename Entry").font(.system(size: 13, weight: .semibold))
                    SearchField(text: $model.renameText, placeholder: "Name", focusToken: model.renameFocusToken)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.control).fill(Theme.Palette.fillMuted))
                    HStack {
                        Text("Leave empty to use the content as its name.").font(.system(size: 11)).foregroundStyle(.secondary)
                        Spacer()
                        ModalActionButton(title: "Save", shortcut: .enter) { model.commitRename() }
                    }
                }
            }
        } else if model.isDeleteChooserOpen {
            Dimmed {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Delete Entries From…").font(.system(size: 13, weight: .semibold)).padding(.bottom, 8)
                    ForEach(Array(ClipboardModel.deleteWindows.enumerated()), id: \.offset) { index, choice in
                        HStack {
                            Text(choice.label).font(.system(size: 13)).foregroundStyle(choice.minutes == nil ? Color.red : .primary)
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 28)
                        .background(RoundedRectangle(cornerRadius: 6).fill(index == model.deleteChoice ? Theme.Palette.selection : .clear))
                        .contentShape(Rectangle())
                        .onHover { hovering in if hovering { model.deleteChoice = index } }
                        .onTapGesture { model.deleteChoice = index; model.chooseDelete() }
                    }
                    Text("Pinned entries are always kept.")
                        .font(.system(size: 11)).foregroundStyle(.secondary).padding(.top, 8)
                }
            }
        } else if let confirmation = model.confirmation {
            Dimmed {
                VStack(alignment: .leading, spacing: 8) {
                    Text(confirmation.title).font(.system(size: 13, weight: .semibold))
                    Text(confirmation.message).font(.system(size: 12)).foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Spacer()
                        ModalActionButton(title: "Cancel", keyGlyph: "esc") { model.confirmation = nil }
                        ModalActionButton(title: confirmation.confirmTitle, shortcut: .enter, isDestructive: true) {
                            model.confirmation = nil
                            confirmation.action()
                        }
                    }
                    .padding(.top, 6)
                }
            }
        }
    }
}

private struct Dimmed<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        ZStack {
            Theme.Palette.scrim
            content()
                .padding(16)
                .frame(width: Theme.Size.dialogWidth)
                .surface(cornerRadius: Theme.Radius.dialog)
                .shadow(radius: 20)
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.window, style: .continuous))
    }
}


private struct ClipList: View {
    @ObservedObject var model: ClipboardModel

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2, pinnedViews: []) {
                    Color.clear.frame(height: 0).id("top")
                    ForEach(model.sections) { section in
                        Text(section.title)
                            .font(Theme.Typography.sectionHeader)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.top, 10)
                            .padding(.bottom, 4)
                        ForEach(section.items) { item in
                            ClipRow(item: item, store: model.store, isSelected: item.id == model.selectedID)
                                .id(item.id)
                                .onTapGesture(count: 2) { model.selectedID = item.id; model.primary() }
                                .simultaneousGesture(TapGesture().onEnded {
                                    model.selectedID = item.id
                                    model.syncQuickLookIfVisible(for: item)
                                })
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
            }
            .onChange(of: model.selectedID) { _, id in
                guard let id else { return }
                if id == model.flatItems.first?.id {
                    proxy.scrollTo("top", anchor: .top)
                } else {
                    proxy.scrollTo(id)
                }
            }
            .onChange(of: model.scrollToTopToken) { _, _ in
                withAnimation(Theme.Motion.pin) { proxy.scrollTo("top", anchor: .top) }
            }
        }
    }
}

private struct ClipRow: View {
    var item: ClipItem
    var store: ClipboardStore
    var isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            ClipIcon(item: item, store: store).frame(width: Theme.Size.rowIcon, height: Theme.Size.rowIcon)
            Text(item.displayTitle).font(Theme.Typography.body).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 4)
            if item.isPinned {
                Image(systemName: "pin.fill").font(.system(size: 10)).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: Theme.Size.row)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous).fill(isSelected ? Theme.Palette.selection : .clear))
        .contentShape(Rectangle())
        .focusEffectDisabled()
    }
}

private struct ClipIcon: View {
    var item: ClipItem
    var store: ClipboardStore

    var body: some View {
        switch item.kind {
        case .color:
            if let color = Color(hexString: item.text ?? "") {
                RoundedRectangle(cornerRadius: 4).fill(color).overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.primary.opacity(0.2)))
            } else {
                Image(systemName: item.kind.symbol).foregroundStyle(.secondary)
            }
        case .image:
            if let image = store.image(for: item) {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill).frame(width: 20, height: 20).clipShape(RoundedRectangle(cornerRadius: 3))
            } else {
                Image(systemName: item.kind.symbol).foregroundStyle(.secondary)
            }
        case .file:
            Image(nsImage: NSWorkspace.shared.icon(forFile: item.filePaths.first ?? "/")).resizable()
        default:
            Image(systemName: item.kind.symbol).foregroundStyle(.secondary)
        }
    }
}

private struct ClipPreview: View {
    var item: ClipItem
    var store: ClipboardStore
    @ObservedObject private var prefs = Preferences.shared
    @StateObject private var linkPreview = LinkPreviewLoader()

    var body: some View {
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Information")
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.bottom, 6)
                    ForEach(Array(metadata.enumerated()), id: \.offset) { index, row in
                        if index > 0 { Divider() }
                        HStack {
                            Text(row.0).foregroundStyle(.secondary)
                            Spacer()
                            if row.0 == "Application", let icon = appIcon {
                                Image(nsImage: icon).resizable().frame(width: 14, height: 14)
                            }
                            Text(row.1).lineLimit(1).truncationMode(.middle)
                        }
                        .font(Theme.Typography.caption)
                        .padding(.vertical, 6)
                    }
                }
                .padding(14)
            }
            .frame(height: 170)
        }
    }

    @ViewBuilder private var content: some View {
        switch item.kind {
        case .image:
            if let image = store.image(for: item) {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fit).padding(14)
            }
        case .color:
            VStack(spacing: 10) {
                if let color = Color(hexString: item.text ?? "") {
                    RoundedRectangle(cornerRadius: 10).fill(color).frame(width: 120, height: 120)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.primary.opacity(0.15)))
                }
                Text(item.text ?? "").font(Theme.Typography.mono)
            }
        case .file:
            VStack(spacing: 10) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: item.filePaths.first ?? "/")).resizable().frame(width: 96, height: 96)
                Text(item.filePaths.map { ($0 as NSString).lastPathComponent }.joined(separator: ", "))
                    .font(Theme.Typography.body).multilineTextAlignment(.center).padding(.horizontal)
            }
        default:
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if item.kind == .link && prefs.linkPreviews {
                        LinkPreviewCard(loader: linkPreview)
                    }
                    Text(item.text ?? "")
                        .font(Theme.Typography.body)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
            }
            .onAppear {
                if item.kind == .link { linkPreview.load(urlString: item.text) }
            }
            .onChange(of: item.id) { _, _ in
                if item.kind == .link { linkPreview.load(urlString: item.text) }
            }
            .onChange(of: prefs.linkPreviews) { _, _ in
                if item.kind == .link { linkPreview.load(urlString: item.text) }
            }
        }
    }

    private var appIcon: NSImage? {
        guard let bundleID = item.sourceAppBundleID,
              let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    private var metadata: [(String, String)] {
        var rows: [(String, String)] = []
        if let app = item.sourceAppName { rows.append(("Application", app)) }
        rows.append(("Content type", item.kind.title))
        switch item.kind {
        case .image:
            if let w = item.imageWidth, let h = item.imageHeight { rows.append(("Dimensions", "\(w)×\(h)")) }
            if let bytes = item.byteCount { rows.append(("Image size", ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file))) }
        case .file:
            rows.append(("Path", item.filePaths.first ?? ""))
            if item.filePaths.count > 1 { rows.append(("Files", "\(item.filePaths.count)")) }
        default:
            let text = item.text ?? ""
            rows.append(("Characters", "\(text.count)"))
            rows.append(("Words", "\(text.split { $0.isWhitespace || $0.isNewline }.count)"))
        }
        rows.append(("Times copied", "\(item.timesCopied)"))
        rows.append(("Last copied", Self.format(item.lastCopied)))
        rows.append(("First copied", Self.format(item.firstCopied)))
        return rows
    }

    private static func format(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.doesRelativeDateFormatting = true
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

private struct LinkPreviewCard: View {
    @ObservedObject var loader: LinkPreviewLoader

    var body: some View {
        if let data = loader.data {
            HStack(spacing: Theme.Spacing.l) {
                if let icon = data.icon {
                    Image(nsImage: icon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 28, height: 28)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                } else {
                    Image(systemName: "link")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous).fill(Theme.Palette.fillMuted))
                }
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    if let title = data.title, !title.isEmpty {
                        Text(title)
                            .font(Theme.Typography.bodyStrong)
                            .lineLimit(2)
                    }
                    Text(data.host)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(Theme.Spacing.l)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous).fill(Theme.Palette.fillSubtle))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous).stroke(Theme.Palette.hairline, lineWidth: 1))
        } else if loader.isLoading {
            HStack(spacing: Theme.Spacing.m) {
                ProgressView().controlSize(.small)
                Text("Loading link preview…")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous).fill(Theme.Palette.fillSubtle))
        }
    }
}
