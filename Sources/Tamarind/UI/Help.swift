import SwiftUI

/// One place for every explanation, so the FAQ and the ⓘ hovers in Settings always say the same thing.
enum HelpTopic: String, CaseIterable, Identifiable {
    case whatIsTamarind, clipboardHotKey, emojiHotKey, actions
    case recording, retention, textRecognition, recognitionMode, universalClipboard, linkPreviews
    case primaryAction, plainText, updateHistory
    case pasteSequentially, resetSequence, sequenceTimeout, sequenceNewLine
    case disabledApps, pins, rename, deleteEntries
    case skinTone, emojiPrimaryAction, emojiPins, frequentlyUsed, customKeywords, pasteKeepOpen
    case accessibility, launchAtLogin, network, storage, sendFeedback, autoUpdates

    var id: String { rawValue }

    var section: String {
        switch self {
        case .whatIsTamarind, .clipboardHotKey, .emojiHotKey, .actions: return "Basics"
        case .recording, .retention, .textRecognition, .recognitionMode, .universalClipboard, .linkPreviews,
             .primaryAction, .plainText, .updateHistory, .disabledApps, .pins, .rename, .deleteEntries: return "Clipboard History"
        case .pasteSequentially, .resetSequence, .sequenceTimeout, .sequenceNewLine: return "Paste Sequentially"
        case .skinTone, .emojiPrimaryAction, .emojiPins, .frequentlyUsed, .customKeywords, .pasteKeepOpen: return "Emoji & Symbols"
        case .accessibility, .launchAtLogin, .network, .storage, .sendFeedback, .autoUpdates: return "Permissions & Privacy"
        }
    }

    var question: String {
        switch self {
        case .whatIsTamarind: return "What is Tamarind?"
        case .clipboardHotKey: return "How do I open Clipboard History?"
        case .emojiHotKey: return "How do I open the emoji picker?"
        case .actions: return "What does ⌘K do?"
        case .recording: return "What does “Enabled” do?"
        case .retention: return "How long is my history kept?"
        case .textRecognition: return "What is Text Recognition?"
        case .recognitionMode: return "Fast or Accurate recognition?"
        case .universalClipboard: return "What are Universal Clipboard items?"
        case .linkPreviews: return "How are Link Previews generated?"
        case .primaryAction: return "What does the Primary Action change?"
        case .plainText: return "What does “Prefer Pasting as Plain Text” do?"
        case .updateHistory: return "What does “Update History After Action” do?"
        case .disabledApps: return "What are Disabled Applications?"
        case .pins: return "How do pinned entries work?"
        case .rename: return "Can I rename an entry?"
        case .deleteEntries: return "How do I delete entries?"
        case .pasteSequentially: return "What is Paste Sequentially?"
        case .resetSequence: return "What does Reset Paste Sequence do?"
        case .sequenceTimeout: return "What is the Sequence Timeout?"
        case .sequenceNewLine: return "Why add a new line after pasting?"
        case .skinTone: return "How do skin tones work?"
        case .emojiPrimaryAction: return "What does Emoji Primary Action change?"
        case .emojiPins: return "Can I pin emoji?"
        case .frequentlyUsed: return "What is Frequently Used?"
        case .customKeywords: return "What are custom keywords?"
        case .pasteKeepOpen: return "Can I paste several emoji in a row?"
        case .accessibility: return "Why does Tamarind need Accessibility access?"
        case .launchAtLogin: return "What does Launch at Login do?"
        case .network: return "Does Tamarind use the internet?"
        case .storage: return "Where is my data stored?"
        case .sendFeedback: return "What does Send Feedback… send?"
        case .autoUpdates: return "How do updates work?"
        }
    }

    var answer: String {
        switch self {
        case .whatIsTamarind:
            return "A menu bar app with two quick launchers: a searchable history of everything you copy, and a picker for emoji and symbols. Both open with a hotkey and paste straight into the app you're using."
        case .clipboardHotKey:
            return "Press ⌥⌘V, or pick Clipboard History from the menu bar icon. You can change the hotkey in Settings → General."
        case .emojiHotKey:
            return "Press ⌃⌘E, or pick Search Emoji & Symbols from the menu bar icon. You can change the hotkey in Settings → General."
        case .actions:
            return "It opens the actions menu for the selected item: paste, copy, pin, rename, delete and more. Each action shows its own shortcut, and you can type to filter the list."
        case .recording:
            return "Turns saving on or off. While it's off, nothing you copy is added to the history. What's already saved stays."
        case .retention:
            return "Entries older than this are deleted automatically. Pinned entries are never deleted this way."
        case .textRecognition:
            return "Reads the text inside images you copy, such as a screenshot of an error, so you can find them by searching for words in them. It runs entirely on your Mac."
        case .recognitionMode:
            return "Fast uses less battery and works well for normal screenshots. Accurate is better at small or low-contrast text but takes more effort."
        case .universalClipboard:
            return "Things you copy on your iPhone or iPad that show up on this Mac. When this is off, they're skipped, so the history only holds what you copied here."
        case .linkPreviews:
            return "Off by default. When turned on, Tamarind uses Apple's LinkPresentation on your Mac to fetch only the page title and icon for http/https links you preview. Nothing else from your clipboard ever uses the internet, and previews are cached only in memory."
        case .primaryAction:
            return "Chooses what ↵ does in Clipboard History: paste into the app you were using, or only copy to the clipboard. ⌘↵ does the other one."
        case .plainText:
            return "Pastes text without its formatting (fonts, colors, links), so it matches wherever you paste it. ⇧⌘V always pastes plain text."
        case .updateHistory:
            return "When you paste or copy an older entry, it moves back to the top of the list, so the things you reuse stay close."
        case .disabledApps:
            return "Nothing you copy while one of these apps is in front is saved. Password managers usually mark their copies as private, and those are always skipped anyway."
        case .pins:
            return "Press ⌘. to pin an entry. Pinned entries stay at the top and are never deleted by the history limit."
        case .rename:
            return "Yes. Press ⌘E and give it a name you'll remember. Search finds it by that name too."
        case .deleteEntries:
            return "⌘X deletes the selected entry. ⇧⌘X lets you delete everything from the last few minutes or hours, or the whole history. You confirm before anything is deleted."
        case .pasteSequentially:
            return "A hotkey that pastes your history one entry at a time. The first press pastes the newest entry, the next press pastes the one before it, and so on. Handy for filling in a form from several things you just copied. Set its hotkey in Settings → General."
        case .resetSequence:
            return "Starts Paste Sequentially over from the newest entry, without waiting for the timeout."
        case .sequenceTimeout:
            return "If you don't use Paste Sequentially for this long, the next press starts again from the newest entry."
        case .sequenceNewLine:
            return "Adds a line break after each pasted text, so entries land on separate lines when you paste several in a row."
        case .skinTone:
            return "Choose a default skin tone in Settings → Emoji and every emoji that supports it uses that tone. ⌥⌘V picks a different tone for a single paste."
        case .emojiPrimaryAction:
            return "Chooses what ↵ does in Emoji & Symbols: paste into the app you were using, or only copy to the clipboard. ⌘↵ does the other one."
        case .emojiPins:
            return "Yes. Press ⌘. on an emoji to pin it. Pinned emoji show first. ⌥⌘↑ and ⌥⌘↓ change their order."
        case .frequentlyUsed:
            return "The emoji you paste most often, shown near the top. Remove one with ⌘K → Remove from Frequently Used."
        case .customKeywords:
            return "Your own search words for an emoji. Press ⌘E, type “ship, done”, and from then on searching “ship” finds it."
        case .pasteKeepOpen:
            return "Yes. ⇧⌘↵ pastes the emoji and opens the picker again right away."
        case .accessibility:
            return "macOS only lets an app paste into another app (by pressing ⌘V for you) with Accessibility access. Without it, Tamarind still copies, and you press ⌘V yourself."
        case .launchAtLogin:
            return "Starts Tamarind automatically when you log in, so the hotkeys always work."
        case .network:
            return "Not by default. Everything runs locally unless you turn on Link Previews in Settings, which fetches only the title and icon for http/https links you preview."
        case .storage:
            return "Only on this Mac, inside Tamarind's own private folder. Nothing is synced or uploaded."
        case .sendFeedback:
            return "It opens a new GitHub issue in your browser labeled feedback, prefilled only with your Tamarind version and macOS version—never anything from your clipboard."
        case .autoUpdates:
            return "Off by default. Checks the selected Update Channel (Stable by default) on GitHub Releases, unpacks the update inside the sandbox, installs it to Applications, and permanently deletes the download afterward. To roll back to an older version, reinstall it manually."
        }
    }
}

/// A small ⓘ next to a setting: hover for the answer, click to pin it open.
struct HelpButton: View {
    var topic: HelpTopic
    @StateObject private var isShown = Box(false)

    var body: some View {
        Button { isShown.value.toggle() } label: {
            Image(systemName: "questionmark.circle").foregroundStyle(.secondary)
        }
        .buttonStyle(.borderless)
        .help(topic.answer)
        .popover(isPresented: $isShown.value, arrowEdge: .trailing) {
            VStack(alignment: .leading, spacing: 6) {
                Text(topic.question).font(.headline)
                Text(topic.answer).fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(width: 280)
        }
    }
}

/// A setting's title with its ⓘ.
struct HelpLabel: View {
    var title: String
    var topic: HelpTopic
    init(_ title: String, _ topic: HelpTopic) {
        self.title = title
        self.topic = topic
    }

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
            HelpButton(topic: topic)
        }
    }
}

struct FAQView: View {
    @StateObject private var search = Box("")

    private var sections: [(String, [HelpTopic])] {
        let needle = search.value.lowercased()
        let topics = HelpTopic.allCases.filter {
            needle.isEmpty || $0.question.lowercased().contains(needle) || $0.answer.lowercased().contains(needle)
        }
        var order: [String] = []
        var grouped: [String: [HelpTopic]] = [:]
        for topic in topics {
            if grouped[topic.section] == nil { order.append(topic.section) }
            grouped[topic.section, default: []].append(topic)
        }
        return order.map { ($0, grouped[$0]!) }
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("Search questions", text: $search.value)
                .textFieldStyle(.roundedBorder)
                .padding(16)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 22) {
                    ForEach(sections, id: \.0) { section, topics in
                        VStack(alignment: .leading, spacing: 14) {
                            Text(section).font(.title3.weight(.semibold))
                            ForEach(topics) { topic in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(topic.question).font(.system(size: 13, weight: .semibold))
                                    Text(topic.answer).font(.system(size: 13)).foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .textSelection(.enabled)
                                }
                            }
                        }
                    }
                    if sections.isEmpty {
                        Text("No matching questions.").foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(width: 520, height: 560)
    }
}

struct PrivacyView: View {
    private let points: [(String, String, String)] = [
        ("wifi.slash", "Offline by default",
         "Tamarind makes no network requests by default—no accounts, analytics, crash reports or update checks. If you turn on Link Previews in Settings, Apple's LinkPresentation fetches only the page title and icon for http/https links you preview."),
        ("internaldrive", "Your data stays on this Mac",
         "Your clipboard history, pinned items and emoji choices are saved only in Tamarind's private folder on this Mac. Nothing is synced or uploaded."),
        ("text.viewfinder", "Text in images is read on your Mac",
         "Text Recognition uses Apple's on-device engine. Your images never leave your computer."),
        ("lock.shield", "Passwords are skipped",
         "Copies that apps mark as private (most password managers) are never saved. Neither is anything copied in apps you add to Disabled Applications."),
        ("trash", "You're in control",
         "Delete one entry, a time range, or everything from Clipboard History. Quitting the app stops all recording."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Privacy").font(.largeTitle.weight(.bold))
                Text("The short version: what you copy is yours, and it never leaves this Mac.")
                    .font(.title3).foregroundStyle(.secondary)
                ForEach(points, id: \.1) { icon, title, body in
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: icon).font(.system(size: 18)).foregroundStyle(Theme.Palette.accent).frame(width: 26)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(title).font(.system(size: 14, weight: .semibold))
                            Text(body).font(.system(size: 13)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(24)
        }
        .frame(width: 480, height: 520)
    }
}

struct AboutView: View {
    var compact = false

    private var version: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "Version \(short) (\(build))"
    }

    var body: some View {
        VStack(spacing: 12) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon).resizable().frame(width: compact ? 56 : 72, height: compact ? 56 : 72)
            }
            Text("Tamarind").font(.title2.weight(.bold))
            Text(version).font(.caption).foregroundStyle(.secondary)
            Text("Private keyboard-driven Clipboard History and Emoji & Symbols for macOS.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Divider().padding(.vertical, 2)

            VStack(spacing: 8) {
                Text("Support Tamarind").font(.system(size: 12, weight: .semibold))
                HStack(spacing: 10) {
                    Button("GitHub Sponsors") {
                        NSWorkspace.shared.open(URL(string: "https://github.com/sponsors/BrajBliss")!)
                    }
                    Button("Buy Me a Coffee") {
                        NSWorkspace.shared.open(URL(string: "https://buymeacoffee.com/brajbliss")!)
                    }
                }
            }

            Divider().padding(.vertical, 2)

            Text("Licensed under GNU AGPL-3.0. The Tamarind name and icon are reserved for this project; if you have any copyright or legal concern, please open an issue on GitHub.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(compact ? 8 : 24)
        .frame(maxWidth: compact ? .infinity : 360)
    }
}

private struct GitHubRelease: Decodable, Identifiable {
    let tag_name: String
    let name: String?
    let body: String?
    let published_at: String?
    let html_url: String
    let draft: Bool
    let prerelease: Bool
    var id: String { tag_name }
}

private final class ChangelogLoader: ObservableObject {
    @Published var releases: [GitHubRelease] = []
    @Published var isLoading = true
    @Published var errorMessage: String?

    @MainActor
    func fetch() async {
        isLoading = true
        errorMessage = nil
        do {
            var request = URLRequest(url: URL(string: "https://api.github.com/repos/BrajBliss/tamarind/releases?per_page=30")!)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.timeoutInterval = 15
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw URLError(.badServerResponse)
            }
            let decoded = try JSONDecoder().decode([GitHubRelease].self, from: data)
            releases = decoded.filter { !$0.draft }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

struct ChangelogView: View {
    @StateObject private var loader = ChangelogLoader()

    var body: some View {
        VStack(spacing: 0) {
            if loader.isLoading && loader.releases.isEmpty {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Loading release notes from GitHub…")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorMessage = loader.errorMessage, loader.releases.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 28))
                        .foregroundStyle(.secondary)
                    Text("Could not load changelog")
                        .font(.headline)
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    HStack(spacing: 10) {
                        Button("Try Again") { Task { await loader.fetch() } }
                        Button("Open on GitHub") {
                            NSWorkspace.shared.open(URL(string: "https://github.com/BrajBliss/tamarind/releases")!)
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Changelog").font(.largeTitle.weight(.bold))
                                Text("Release history fetched from GitHub Releases.")
                                    .font(.title3)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Refresh") { Task { await loader.fetch() } }
                                .disabled(loader.isLoading)
                        }

                        ForEach(loader.releases) { release in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text(release.name?.isEmpty == false ? release.name! : release.tag_name)
                                        .font(.title3.weight(.semibold))
                                    if release.prerelease {
                                        Text("Pre-release")
                                            .font(.caption2.weight(.medium))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Theme.Palette.accent.opacity(0.18), in: Capsule())
                                            .foregroundStyle(Theme.Palette.accent)
                                    }
                                    if let date = formattedDate(release.published_at) {
                                        Text(date)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if let url = URL(string: release.html_url) {
                                        Link("GitHub", destination: url)
                                            .font(.caption)
                                    }
                                }

                                let notes = (release.body ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                                if notes.isEmpty || notes == "_None_" || notes == "None" {
                                    Text("No release notes provided.")
                                        .font(.system(size: 13))
                                        .foregroundStyle(.secondary)
                                } else {
                                    MarkdownNotesView(text: notes, fontSize: 13)
                                }
                            }
                            if release.id != loader.releases.last?.id {
                                Divider()
                            }
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .frame(width: 520, height: 560)
        .task { await loader.fetch() }
    }

    private func formattedDate(_ iso: String?) -> String? {
        guard let iso, iso.count >= 10 else { return nil }
        return String(iso.prefix(10))
    }
}

/// Renders GitHub Release markdown notes (`###` headings, `-`/`*` bullets, and inline `**bold**`/`code`).
struct MarkdownNotesView: View {
    let text: String
    var fontSize: CGFloat = 13

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                if let heading = headingText(line) {
                    Text(inlineMarkdown(heading))
                        .font(.system(size: max(11, fontSize - 1), weight: .semibold))
                        .foregroundStyle(Theme.Palette.accent)
                        .padding(.top, 4)
                } else if let bullet = bulletText(line) {
                    HStack(alignment: .top, spacing: 6) {
                        Text("•")
                            .font(.system(size: fontSize))
                            .foregroundStyle(.secondary)
                        Text(inlineMarkdown(bullet))
                            .font(.system(size: fontSize))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text(inlineMarkdown(line))
                        .font(.system(size: fontSize))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
    }

    private var lines: [String] {
        text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private func headingText(_ line: String) -> String? {
        guard line.hasPrefix("#") else { return nil }
        let stripped = line.drop(while: { $0 == "#" }).trimmingCharacters(in: .whitespaces)
        return stripped.isEmpty ? nil : stripped
    }

    private func bulletText(_ line: String) -> String? {
        if line.hasPrefix("- ") || line.hasPrefix("* ") {
            return String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
        }
        return nil
    }

    private func inlineMarkdown(_ raw: String) -> AttributedString {
        guard var attributed = try? AttributedString(markdown: raw, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) else {
            return AttributedString(raw)
        }
        for run in attributed.runs {
            if run.inlinePresentationIntent?.contains(.code) == true {
                attributed[run.range].font = .system(size: max(11, fontSize - 0.5), design: .monospaced)
                attributed[run.range].foregroundColor = .primary
                attributed[run.range].backgroundColor = Color.primary.opacity(0.08)
            }
        }
        return attributed
    }
}
