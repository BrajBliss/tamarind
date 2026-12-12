import SwiftUI

struct EmojiView: View {
    @ObservedObject var model: EmojiModel

    var body: some View {
        LauncherFrame(
            model: model,
            placeholder: "Search Emoji & Symbols…",
            footerTitle: model.selectedEmoji.map { $0.n.capitalizedFirst } ?? "Search Emoji & Symbols",
            footerIcon: "face.smiling",
            primaryTitle: model.selectedEmoji == nil ? nil : "Paste to \(model.targetAppName ?? "Active App")",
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
                    Text("Paste with Skin Tone").font(.system(size: 13, weight: .semibold))
                    HStack(spacing: 8) {
                        ForEach(Array(model.toneOptions(emoji).enumerated()), id: \.offset) { index, option in
                            Text(option)
                                .font(.system(size: 30))
                                .frame(width: 48, height: 48)
                                .background(RoundedRectangle(cornerRadius: 8).fill(index == model.toneSelection ? Theme.Palette.selection : .clear))
                                .onTapGesture { model.tonePickerEmoji = nil; model.paste(option, emoji) }
                        }
                    }
                    HStack {
                        Text("← → to choose").font(.system(size: 11)).foregroundStyle(.secondary)
                        Spacer()
                        Text("Paste").font(.system(size: 12, weight: .medium))
                        ShortcutView(shortcut: .enter)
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
                        Text("Save").font(.system(size: 12, weight: .medium))
                        ShortcutView(shortcut: .enter)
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
    private let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 6), count: EmojiModel.columns)

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(model.sections.enumerated()), id: \.element.id) { sectionIndex, section in
                        Text(section.title)
                            .font(Theme.Typography.sectionHeader)
                            .foregroundStyle(.secondary)
                            .padding(.top, 12)
                            .padding(.bottom, 6)
                            .padding(.horizontal, 4)
                        LazyVGrid(columns: gridColumns, spacing: 6) {
                            ForEach(Array(section.emojis.enumerated()), id: \.element.e) { index, emoji in
                                let position = GridPosition(section: sectionIndex, index: index)
                                EmojiCell(
                                    text: emoji.toned(Preferences.shared.skinTone),
                                    hue: emoji.isSymbol ? nil : EmojiHue.color(for: emoji.e),
                                    isSymbol: emoji.isSymbol,
                                    isSelected: model.selection == position
                                )
                                .id("\(sectionIndex)-\(index)")
                                .onTapGesture(count: 2) { model.selection = position; model.primary() }
                                .simultaneousGesture(TapGesture().onEnded { model.selection = position })
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
            }
            .onChange(of: model.selection) { _, position in
                proxy.scrollTo("\(position.section)-\(position.index)")
            }
        }
    }
}

private struct EmojiCell: View {
    var text: String
    var hue: Color?
    var isSymbol: Bool
    var isSelected: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.cell, style: .continuous)
        Text(text)
            .font(isSymbol ? Theme.Typography.symbol : Theme.Typography.emoji)
            .scaleEffect(isSelected ? Theme.Motion.selectedEmojiScale : 1)
            .frame(maxWidth: .infinity)
            .frame(height: Theme.Size.emojiCell)
            .background(shape.fill(fill))
            .overlay(shape.strokeBorder(isSelected ? (hue ?? Theme.Palette.accent).opacity(0.9) : .clear, lineWidth: 2))
            .contentShape(shape)
            .animation(Theme.Motion.select, value: isSelected)
    }

    private var fill: Color {
        guard let hue else { return isSelected ? Theme.Palette.selectionStrong : Theme.Palette.fillSubtle }
        return hue.opacity(isSelected ? Theme.Palette.tintSelected : Theme.Palette.tintRest)
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
