import SwiftUI

struct EmojiView: View {
    @ObservedObject var model: EmojiModel

    var body: some View {
        LauncherFrame(
            model: model,
            placeholder: "Search Emoji & Symbols…",
            footerTitle: model.selectedEmoji.map { $0.n.capitalizedFirst } ?? "Search Emoji & Symbols",
            footerIcon: "face.smiling",
            primaryTitle: model.selectedEmoji == nil ? nil : "Copy to Clipboard",
            onPrimary: model.primary,
            accessory: {
                Picker("", selection: $model.category) {
                    ForEach(model.categories, id: \.self) { Text($0).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
            },
            content: {
                if model.sections.isEmpty {
                    FriendlyEmptyState(
                        symbol: "face.dashed",
                        title: "No emoji for “\(model.query)”",
                        message: "Try another word. You can also give any emoji your own keywords with ⌘E."
                    )
                } else {
                    EmojiGrid(model: model)
                }
            }
        )
        .overlay { overlays }
    }

    @ViewBuilder private var overlays: some View {
        if let emoji = model.tonePickerEmoji {
            Modal {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Copy with Skin Tone").font(.system(size: 13, weight: .semibold))
                    HStack(spacing: 8) {
                        ForEach(Array(model.toneOptions(emoji).enumerated()), id: \.offset) { index, option in
                            Text(option)
                                .font(.system(size: 30))
                                .frame(width: 48, height: 48)
                                .background(RoundedRectangle(cornerRadius: 8).fill(index == model.toneSelection ? Theme.Palette.selection : .clear))
                                .contentShape(RoundedRectangle(cornerRadius: 8))
                                .onHover { hovering in if hovering { model.toneSelection = index } }
                                .onTapGesture { model.tonePickerEmoji = nil; model.paste(option, emoji) }
                        }
                    }
                    HStack {
                        Text("← → to choose").font(.system(size: 11)).foregroundStyle(.secondary)
                        Spacer()
                        ModalActionButton(title: "Cancel", keyGlyph: "esc") { model.tonePickerEmoji = nil }
                        ModalActionButton(title: "Copy", shortcut: .enter) {
                            let options = model.toneOptions(emoji)
                            let chosen = options[min(model.toneSelection, options.count - 1)]
                            model.tonePickerEmoji = nil
                            model.paste(chosen, emoji)
                        }
                    }
                }
            }
        } else if let emoji = model.keywordsEmoji {
            Modal {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text(emoji.e).font(.system(size: 22))
                        Text("Custom Keywords").font(.system(size: 13, weight: .semibold))
                    }
                    SearchField(text: $model.keywordsText, placeholder: "e.g. ship, done, yay", focusToken: model.keywordsFocusToken)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.control).fill(Theme.Palette.fillMuted))
                    HStack {
                        Text("Separate keywords with commas or spaces.").font(.system(size: 11)).foregroundStyle(.secondary)
                        Spacer()
                        ModalActionButton(title: "Save", shortcut: .enter) { model.commitKeywords() }
                    }
                }
            }
        }
    }
}

private struct Modal<Content: View>: View {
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

private struct EmojiGrid: View {
    @ObservedObject var model: EmojiModel

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    Color.clear.frame(height: 0).id("top")
                    ForEach(Array(model.sections.enumerated()), id: \.element.id) { sectionIndex, section in
                        Text(section.title)
                            .font(Theme.Typography.sectionHeader)
                            .foregroundStyle(.secondary)
                            .padding(.top, 12)
                            .padding(.bottom, 2)
                            .padding(.horizontal, 4)
                        ForEach(rowStarts(for: section.emojis.count), id: \.self) { rowStart in
                            EmojiRow(
                                model: model,
                                sectionIndex: sectionIndex,
                                emojis: section.emojis,
                                rowStart: rowStart
                            )
                            .id("row-\(sectionIndex)-\(section.id)-\(rowStart / EmojiModel.columns)")
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
            }
            .onChange(of: model.query) { _, _ in
                proxy.scrollTo("top", anchor: .top)
            }
            .onChange(of: model.selection) { _, position in
                let firstSection = model.sections.firstIndex { !$0.emojis.isEmpty } ?? 0
                if position.section == firstSection && position.index < EmojiModel.columns {
                    withAnimation(.easeOut(duration: 0.12)) { proxy.scrollTo("top", anchor: .top) }
                } else if model.sections.indices.contains(position.section) {
                    let rowID = "row-\(position.section)-\(model.sections[position.section].id)-\(position.index / EmojiModel.columns)"
                    withAnimation(.easeOut(duration: 0.12)) { proxy.scrollTo(rowID, anchor: .center) }
                }
            }
        }
    }

    private func rowStarts(for count: Int) -> [Int] {
        stride(from: 0, to: count, by: EmojiModel.columns).map { $0 }
    }
}

private struct EmojiRow: View {
    @ObservedObject var model: EmojiModel
    let sectionIndex: Int
    let emojis: [Emoji]
    let rowStart: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<EmojiModel.columns, id: \.self) { col in
                let index = rowStart + col
                if index < emojis.count {
                    let emoji = emojis[index]
                    let position = GridPosition(section: sectionIndex, index: index)
                    EmojiCell(
                        text: emoji.toned(Preferences.shared.skinTone),
                        hue: emoji.isSymbol ? nil : EmojiHue.color(for: emoji.e),
                        isSymbol: emoji.isSymbol,
                        isPinned: model.store.isPinned(emoji),
                        isSelected: model.selection == position
                    )
                    .onTapGesture(count: 2) { model.selection = position; model.primary() }
                    .simultaneousGesture(TapGesture().onEnded { model.selection = position })
                } else {
                    Color.clear.frame(maxWidth: .infinity).frame(height: Theme.Size.emojiCell)
                }
            }
        }
    }
}

private struct EmojiCell: View {
    var text: String
    var hue: Color?
    var isSymbol: Bool
    var isPinned: Bool
    var isSelected: Bool
    @StateObject private var isHovered = Box(false)

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.cell, style: .continuous)
        Text(text)
            .font(isSymbol ? Theme.Typography.symbol : Theme.Typography.emoji)
            .scaleEffect(isSelected ? Theme.Motion.selectedEmojiScale : 1)
            .frame(maxWidth: .infinity)
            .frame(height: Theme.Size.emojiCell)
            .background {
                if let hue, isSelected || isHovered.value {
                    RadialGradient(
                        colors: [hue.opacity(isSelected ? 0.42 : 0.26), .clear],
                        center: .center,
                        startRadius: 2,
                        endRadius: 34
                    )
                }
            }
            .background(shape.fill(isSelected ? Theme.Palette.selectionStrong : (isHovered.value ? Theme.Palette.selection : Theme.Palette.fillSubtle)))
            .overlay(alignment: .topTrailing) {
                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(4)
                }
            }
            .overlay(shape.strokeBorder(isSelected ? (hue ?? Theme.Palette.accent).opacity(0.9) : .clear, lineWidth: 2))
            .contentShape(shape)
            .focusEffectDisabled()
            .onHover { isHovered.value = $0 }
            .animation(Theme.Motion.select, value: isSelected)
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
