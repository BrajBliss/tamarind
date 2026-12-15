import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettings().tabItem { Label("General", systemImage: "gearshape") }
            ClipboardSettings().tabItem { Label("Clipboard History", systemImage: "list.clipboard") }
            EmojiSettings().tabItem { Label("Emoji", systemImage: "face.smiling") }
            AboutSettings().tabItem { Label("About", systemImage: "info.circle") }
        }
        .padding(.top, 10)
        .frame(width: 520, height: 440)
        .tint(Theme.Palette.accent)
    }
}

private struct GeneralSettings: View {
    @ObservedObject var prefs = Preferences.shared
    @StateObject private var trusted = Box(Paster.isTrusted)
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section("Hotkeys") {
                LabeledContent { HotKeyRecorder(combo: required($prefs.clipboardHotKey, .clipboardDefault), fallback: .clipboardDefault) } label: { HelpLabel("Clipboard History", .clipboardHotKey) }
                LabeledContent { HotKeyRecorder(combo: required($prefs.emojiHotKey, .emojiDefault), fallback: .emojiDefault) } label: { HelpLabel("Search Emoji & Symbols", .emojiHotKey) }
                LabeledContent { HotKeyRecorder(combo: $prefs.pasteSequentiallyHotKey, fallback: nil) } label: { HelpLabel("Paste Sequentially", .pasteSequentially) }
                LabeledContent { HotKeyRecorder(combo: $prefs.resetSequenceHotKey, fallback: nil) } label: { HelpLabel("Reset Paste Sequence", .resetSequence) }
                if let failed = AppDelegate.shared?.failedHotKeys, !failed.isEmpty {
                    Text("Another app already uses \(failed.joined(separator: " and ")). Pick a different shortcut.")
                        .font(.caption).foregroundStyle(.red)
                }
            }
            Section("Pasting") {
                LabeledContent {
                    if trusted.value {
                        Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    } else {
                        Button("Allow…") {
                            Paster.requestAccess()
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                        }
                    }
                } label: { HelpLabel("Accessibility", .accessibility) }
                Text("Needed to paste straight into the app you were using. Without it, entries are still copied.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section {
                Toggle(isOn: Binding(get: { prefs.launchAtLogin }, set: { prefs.launchAtLogin = $0 })) { HelpLabel("Launch at Login", .launchAtLogin) }
            }
            Section("Updates") {
                Toggle(isOn: $prefs.checkForUpdatesAutomatically) { HelpLabel("Automatically Check for Updates", .autoUpdates) }
                Picker(selection: $prefs.updateChannel) {
                    ForEach(UpdateChannel.allCases) { Text($0.title).tag($0) }
                } label: { Text("Update Channel") }
                Text("Defaults to Stable. Switching back to an earlier version requires reinstalling manually from GitHub Releases.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Check for Updates…") { UpdateChecker.shared.checkForUpdates(silent: false) }
            }
        }
        .formStyle(.grouped)
        .onReceive(timer) { _ in trusted.value = Paster.isTrusted }
    }
}

private func required(_ binding: Binding<KeyCombo>, _ fallback: KeyCombo) -> Binding<KeyCombo?> {
    Binding(get: { binding.wrappedValue }, set: { binding.wrappedValue = $0 ?? fallback })
}

private struct ClipboardSettings: View {
    @ObservedObject var prefs = Preferences.shared

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $prefs.isRecording) { HelpLabel("Enabled", .recording) }
                Picker(selection: $prefs.retention) {
                    ForEach(HistoryRetention.allCases) { Text($0.title).tag($0) }
                } label: { HelpLabel("Keep History For", .retention) }
                Toggle(isOn: $prefs.textRecognition) { HelpLabel("Text Recognition", .textRecognition) }
                if prefs.textRecognition {
                    Picker(selection: $prefs.recognitionMode) {
                        ForEach(RecognitionMode.allCases) { Text($0.title).tag($0) }
                    } label: { HelpLabel("Recognition Mode", .recognitionMode) }
                }
                Toggle(isOn: $prefs.saveUniversalImmediately) { HelpLabel("Save Universal Clipboard Items Immediately", .universalClipboard) }
                Toggle(isOn: $prefs.linkPreviews) { HelpLabel("Link Previews", .linkPreviews) }
            }
            Section("Clipboard History") {
                Picker(selection: $prefs.primaryAction) {
                    ForEach(PrimaryAction.allCases) { Text($0.title).tag($0) }
                } label: { HelpLabel("Primary Action", .primaryAction) }
                Toggle(isOn: $prefs.preferPlainText) { HelpLabel("Prefer Pasting as Plain Text", .plainText) }
                Toggle(isOn: $prefs.moveToTopAfterAction) { HelpLabel("Update History After Action", .updateHistory) }
            }
            Section {
                Picker(selection: $prefs.sequenceTimeout) {
                    ForEach(SequenceTimeout.allCases) { Text($0.title).tag($0) }
                } label: { HelpLabel("Sequence Timeout", .sequenceTimeout) }
                Toggle(isOn: $prefs.newLineAfterSequentialPaste) { HelpLabel("Add a New Line After Pasting Text", .sequenceNewLine) }
            } header: { HelpLabel("Paste Sequentially", .pasteSequentially) }
            Section {
                ForEach(prefs.disabledApps, id: \.self) { bundleID in
                    HStack {
                        AppLabel(bundleID: bundleID)
                        Spacer()
                        Button(role: .destructive) {
                            prefs.disabledApps.removeAll { $0 == bundleID }
                        } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                    }
                }
                Button("Add Application…", action: addApp)
                Text("Nothing copied while one of these apps is in front is saved. Copies that apps mark as concealed or temporary, such as passwords, are always skipped.")
                    .font(.caption).foregroundStyle(.secondary)
            } header: { HelpLabel("Disabled Applications", .disabledApps) }
        }
        .formStyle(.grouped)
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            if let id = Bundle(url: url)?.bundleIdentifier, !prefs.disabledApps.contains(id) { prefs.disabledApps.append(id) }
        }
    }
}

private struct AppLabel: View {
    var bundleID: String

    var body: some View {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
        HStack(spacing: 8) {
            if let url {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(width: 18, height: 18)
                Text(FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: ""))
            } else {
                Image(systemName: "app.dashed").frame(width: 18, height: 18)
                Text(bundleID).foregroundStyle(.secondary)
            }
        }
    }
}

private struct EmojiSettings: View {
    @ObservedObject var prefs = Preferences.shared

    var body: some View {
        Form {
            Picker(selection: $prefs.emojiPrimaryAction) {
                ForEach(PrimaryAction.allCases) { Text($0.title).tag($0) }
            } label: { HelpLabel("Primary Action", .emojiPrimaryAction) }
            Picker(selection: $prefs.skinTone) {
                ForEach(SkinTone.allCases) { Text("\($0.sample)  \($0.title)").tag($0) }
            } label: { HelpLabel("Default Skin Tone", .skinTone) }
        }
        .formStyle(.grouped)
    }
}

private struct AboutSettings: View {
    var body: some View {
        Form {
            Section {
                AboutView(compact: true)
            }
            Section("Help & Feedback") {
                Button("Help & FAQ") { AppDelegate.shared?.openFAQ() }
                Button("Privacy") { AppDelegate.shared?.openPrivacy() }
                Button("Changelog") { AppDelegate.shared?.openChangelog() }
                Button("Send Feedback…") { AppDelegate.shared?.sendFeedback() }
            }
        }
        .formStyle(.grouped)
    }
}

/// Click, then press the new shortcut. Esc cancels, ⌫ resets to the default (or clears it).
private struct HotKeyRecorder: View {
    @Binding var combo: KeyCombo?
    var fallback: KeyCombo?
    @StateObject private var state = RecorderState()

    var body: some View {
        Button(state.isRecording ? "Press shortcut…" : (combo?.displayString ?? "Record Hotkey")) {
            state.isRecording ? stop() : start()
        }
        .frame(minWidth: 120)
        .onDisappear(perform: stop)
    }

    private func start() {
        state.isRecording = true
        AppDelegate.shared?.suspendHotKeys()
        state.monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            switch Int(event.keyCode) {
            case 53: stop()
            case 51 where event.modifierFlags.intersection([.command, .option, .control]).isEmpty:
                combo = fallback
                stop()
            default:
                if let new = KeyCombo(event: event) {
                    combo = new
                    stop()
                }
            }
            return nil
        }
    }

    private func stop() {
        if let monitor = state.monitor { NSEvent.removeMonitor(monitor) }
        state.monitor = nil
        if state.isRecording { AppDelegate.shared?.registerHotKeys() }
        state.isRecording = false
    }
}

/// Stands in for @State, whose macro plugin ships only with Xcode.
final class Box<T>: ObservableObject {
    @Published var value: T
    init(_ value: T) { self.value = value }
}

private final class RecorderState: ObservableObject {
    @Published var isRecording = false
    var monitor: Any?
}
