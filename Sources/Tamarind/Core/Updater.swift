import AppKit
import Foundation
import SwiftUI

/// Checks GitHub Releases for the selected channel and installs the update .zip in-app inside the sandbox.
final class UpdateChecker: NSObject, ObservableObject, URLSessionDownloadDelegate {
    static let shared = UpdateChecker()

    enum State: Equatable {
        case idle
        case checking
        case upToDate(version: String, channel: UpdateChannel)
        case available(latest: String, current: String, notes: String, zipURL: URL?, fallbackURL: String)
        case downloading(progress: Double)
        case installing
        case failed(String)
    }

    @Published private(set) var state: State = .idle

    private static let pendingWhatsNewVersionKey = "pendingWhatsNewVersion"
    private static let pendingWhatsNewNotesKey = "pendingWhatsNewNotes"

    private var window: NSWindow?
    private var whatsNewWindow: NSWindow?
    private var downloadTask: URLSessionDownloadTask?
    private var pendingVersion: String?
    private var pendingNotes: String = ""
    private var fallbackURL: String = "https://github.com/BrajBliss/tamarind/releases"
    private lazy var session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)

    private struct Release: Decodable {
        let tag_name: String
        let html_url: String
        let body: String?
        let draft: Bool
        let assets: [Asset]

        struct Asset: Decodable {
            let name: String
            let browser_download_url: String
        }
    }

    func showWhatsNewIfUpdated() {
        let defaults = UserDefaults.standard
        guard let version = defaults.string(forKey: Self.pendingWhatsNewVersionKey),
              !version.isEmpty,
              version == currentVersion || currentVersion.hasPrefix(version)
        else { return }
        let notes = defaults.string(forKey: Self.pendingWhatsNewNotesKey) ?? ""
        defaults.removeObject(forKey: Self.pendingWhatsNewVersionKey)
        defaults.removeObject(forKey: Self.pendingWhatsNewNotesKey)

        let win = whatsNewWindow ?? {
            let view = WhatsNewView(version: currentVersion, notes: notes) { [weak self] in
                self?.whatsNewWindow?.close()
            }
            let w = NSWindow(contentViewController: NSHostingController(rootView: view))
            w.title = "What's New in Tamarind \(currentVersion)"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            whatsNewWindow = w
            return w
        }()
        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }

    func checkForUpdates(silent: Bool) {
        let channel = Preferences.shared.updateChannel
        if !silent {
            DispatchQueue.main.async {
                self.state = .checking
                self.showWindow()
            }
        }

        let endpoint = channel == .stable
            ? "https://api.github.com/repos/BrajBliss/tamarind/releases/latest"
            : "https://api.github.com/repos/BrajBliss/tamarind/releases?per_page=20"
        guard let url = URL(string: endpoint) else { return }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 10

        URLSession.shared.dataTask(with: request) { data, response, _ in
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200, let data else {
                if !silent {
                    DispatchQueue.main.async { self.state = .upToDate(version: self.currentVersion, channel: channel) }
                }
                return
            }

            let release: Release?
            if channel == .stable {
                release = try? JSONDecoder().decode(Release.self, from: data)
            } else {
                let list = (try? JSONDecoder().decode([Release].self, from: data)) ?? []
                let marker = "-\(channel.rawValue)."
                release = list.first { !$0.draft && $0.tag_name.lowercased().contains(marker) }
            }

            guard let release else {
                if !silent {
                    DispatchQueue.main.async { self.state = .upToDate(version: self.currentVersion, channel: channel) }
                }
                return
            }

            let latest = release.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            let notes = (release.body ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let current = self.currentVersion
            DispatchQueue.main.async {
                if Self.isNewer(latest, than: current) {
                    let zipURL = release.assets.first(where: { $0.name.hasSuffix(".zip") }).flatMap { URL(string: $0.browser_download_url) }
                    self.fallbackURL = release.html_url
                    self.pendingVersion = latest
                    self.pendingNotes = notes
                    self.state = .available(latest: latest, current: current, notes: notes, zipURL: zipURL, fallbackURL: release.html_url)
                    if silent { self.showWindow() }
                } else if !silent {
                    self.state = .upToDate(version: current, channel: channel)
                }
            }
        }.resume()
    }

    func install(from url: URL) {
        DispatchQueue.main.async {
            self.state = .downloading(progress: 0)
            self.showWindow()
        }
        downloadTask?.cancel()
        downloadTask = session.downloadTask(with: url)
        downloadTask?.resume()
    }

    func cancelDownload() {
        downloadTask?.cancel()
        downloadTask = nil
        window?.close()
        state = .idle
    }

    func closeWindow() {
        window?.close()
    }

    // MARK: - URLSessionDownloadDelegate

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        let progress = min(max(Double(totalBytesWritten) / Double(totalBytesExpectedToWrite), 0), 1)
        DispatchQueue.main.async {
            self.state = .downloading(progress: progress)
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        let workDir = FileManager.default.temporaryDirectory.appendingPathComponent("Tamarind-update-\(UUID().uuidString)", isDirectory: true)
        let zipURL = workDir.appendingPathComponent("Tamarind.zip")
        do {
            try FileManager.default.createDirectory(at: workDir, withIntermediateDirectories: true)
            try FileManager.default.moveItem(at: location, to: zipURL)
        } catch {
            DispatchQueue.main.async { self.state = .failed("Could not save the downloaded update.") }
            return
        }
        defer { try? FileManager.default.removeItem(at: workDir) }

        DispatchQueue.main.async { self.state = .installing }

        let extractDir = workDir.appendingPathComponent("extracted", isDirectory: true)
        guard extractZip(at: zipURL, to: extractDir) else {
            DispatchQueue.main.async { self.state = .failed("Could not unpack the downloaded update.") }
            return
        }
        try? FileManager.default.removeItem(at: zipURL)

        let sourceApp = extractDir.appendingPathComponent("Tamarind.app")
        guard verifyApp(at: sourceApp) else {
            DispatchQueue.main.async { self.state = .failed("Update failed signature or bundle verification.") }
            return
        }

        let resolved = resolveApplicationsFolder()
        guard let destinationDir = resolved.url else {
            DispatchQueue.main.async { self.state = .failed("Update cancelled.") }
            return
        }
        defer {
            if resolved.isScoped { destinationDir.stopAccessingSecurityScopedResource() }
        }

        let destinationApp = destinationDir.appendingPathComponent("Tamarind.app")
        do {
            if FileManager.default.fileExists(atPath: destinationApp.path) {
                try FileManager.default.removeItem(at: destinationApp)
            }
            try FileManager.default.copyItem(at: sourceApp, to: destinationApp)
            if let pendingVersion {
                UserDefaults.standard.set(pendingVersion, forKey: Self.pendingWhatsNewVersionKey)
                UserDefaults.standard.set(pendingNotes, forKey: Self.pendingWhatsNewNotesKey)
            }
            DispatchQueue.main.async {
                let config = NSWorkspace.OpenConfiguration()
                config.createsNewApplicationInstance = true
                NSWorkspace.shared.openApplication(at: destinationApp, configuration: config) { _, _ in
                    DispatchQueue.main.async { NSApp.terminate(nil) }
                }
            }
        } catch {
            DispatchQueue.main.async { self.state = .failed("Could not replace Tamarind.app in \(destinationDir.lastPathComponent).") }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error, (error as NSError).code != NSURLErrorCancelled else { return }
        DispatchQueue.main.async { self.state = .failed(error.localizedDescription) }
    }

    // MARK: - Helpers

    private var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    static func isNewer(_ candidate: String, than current: String) -> Bool {
        let baseA = candidate.split(separator: "-", maxSplits: 1).first.map(String.init) ?? candidate
        let baseB = current.split(separator: "-", maxSplits: 1).first.map(String.init) ?? current
        let a = baseA.split(separator: ".").compactMap { Int($0) }
        let b = baseB.split(separator: ".").compactMap { Int($0) }
        let count = max(a.count, b.count)
        for i in 0..<count {
            let av = i < a.count ? a[i] : 0
            let bv = i < b.count ? b[i] : 0
            if av != bv { return av > bv }
        }
        return candidate != current && candidate.contains("-") && !current.contains("-") ? false : (candidate > current && baseA == baseB)
    }

    private func showWindow() {
        let win = window ?? {
            let w = NSWindow(contentViewController: NSHostingController(rootView: UpdateWindowView(updater: self)))
            w.title = "Tamarind Updates"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
            return w
        }()
        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }

    private func extractZip(at zipURL: URL, to destination: URL) -> Bool {
        try? FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-x", "-k", zipURL.path, destination.path]
        guard (try? process.run()) != nil else { return false }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }

    private func verifyApp(at url: URL) -> Bool {
        guard Bundle(url: url)?.bundleIdentifier == "app.tamarind" else { return false }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        process.arguments = ["--verify", "--deep", "--strict", url.path]
        guard (try? process.run()) != nil else { return false }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }

    private static let applicationsBookmarkKey = "applicationsFolderBookmark"

    /// App Sandbox blocks writing to /Applications unless the user grants access once;
    /// a security-scoped bookmark remembers that permission across all future updates.
    private func resolveApplicationsFolder() -> (url: URL?, isScoped: Bool) {
        let defaultURL = URL(fileURLWithPath: "/Applications", isDirectory: true)
        if FileManager.default.isWritableFile(atPath: defaultURL.path) { return (defaultURL, false) }

        if let data = UserDefaults.standard.data(forKey: Self.applicationsBookmarkKey) {
            var stale = false
            if let bookmarked = try? URL(
                resolvingBookmarkData: data,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            ), bookmarked.startAccessingSecurityScopedResource() {
                if stale, let refreshed = try? bookmarked.bookmarkData(options: .withSecurityScope) {
                    UserDefaults.standard.set(refreshed, forKey: Self.applicationsBookmarkKey)
                }
                return (bookmarked, true)
            }
        }

        var chosen: URL?
        DispatchQueue.main.sync {
            NSApp.activate(ignoringOtherApps: true)
            let panel = NSOpenPanel()
            panel.message = "Select your Applications folder once so Tamarind can install updates automatically."
            panel.prompt = "Install Here"
            panel.directoryURL = defaultURL
            panel.canChooseFiles = false
            panel.canChooseDirectories = true
            panel.allowsMultipleSelection = false
            if panel.runModal() == .OK { chosen = panel.url }
        }
        guard let chosen else { return (nil, false) }
        if let bookmark = try? chosen.bookmarkData(options: .withSecurityScope) {
            UserDefaults.standard.set(bookmark, forKey: Self.applicationsBookmarkKey)
        }
        return (chosen, false)
    }
}

private struct UpdateWindowView: View {
    @ObservedObject var updater: UpdateChecker

    var body: some View {
        VStack(spacing: 14) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon).resizable().frame(width: 56, height: 56)
            }
            switch updater.state {
            case .idle, .checking:
                Text("Checking for Updates…").font(.headline)
                ProgressView().controlSize(.small)
            case let .upToDate(version, channel):
                Text("You're up to date").font(.headline)
                Text("Tamarind \(version) is the latest version on the \(channel.title) channel.")
                    .font(.system(size: 13)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button("OK") { updater.closeWindow() }.keyboardShortcut(.defaultAction)
            case let .available(latest, current, notes, zipURL, fallbackURL):
                Text("Tamarind \(latest) is available").font(.headline)
                Text("You're currently on version \(current). The downloaded archive is deleted automatically after installation.")
                    .font(.system(size: 13)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if !notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("What's New").font(.system(size: 12, weight: .semibold))
                        ScrollView {
                            Text(notes)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxHeight: 130)
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous).fill(Theme.Palette.fillSubtle))
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous).stroke(Theme.Palette.hairline, lineWidth: 1))
                }
                HStack(spacing: 10) {
                    Button("Later") { updater.closeWindow() }
                    if let zipURL {
                        Button("Install Update") { updater.install(from: zipURL) }.keyboardShortcut(.defaultAction)
                    } else if let url = URL(string: fallbackURL) {
                        Button("Open Release Page") { NSWorkspace.shared.open(url); updater.closeWindow() }.keyboardShortcut(.defaultAction)
                    }
                }
            case let .downloading(progress):
                Text("Downloading Update…").font(.headline)
                ProgressView(value: progress, total: 1.0)
                    .tint(Theme.Palette.accent)
                    .frame(width: 280)
                Text("\(Int(progress * 100))%")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Cancel") { updater.cancelDownload() }
            case .installing:
                Text("Installing Update…").font(.headline)
                ProgressView().controlSize(.small)
                Text("Replacing Tamarind.app in Applications and cleaning up…")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            case let .failed(message):
                Text("Update Failed").font(.headline)
                Text(message).font(.system(size: 13)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button("Close") { updater.closeWindow() }
                    Button("Download Manually") {
                        if let url = URL(string: "https://github.com/BrajBliss/tamarind/releases") {
                            NSWorkspace.shared.open(url)
                        }
                        updater.closeWindow()
                    }
                }
            }
        }
        .padding(24)
        .frame(width: 420)
    }
}

private struct WhatsNewView: View {
    var version: String
    var notes: String
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon).resizable().frame(width: 56, height: 56)
            }
            Text("Updated to Tamarind \(version)").font(.headline)
            if !notes.isEmpty {
                ScrollView {
                    Text(notes)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                .frame(maxHeight: 200)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous).fill(Theme.Palette.fillSubtle))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous).stroke(Theme.Palette.hairline, lineWidth: 1))
            } else {
                Text("Tamarind \(version) is installed and ready.")
                    .font(.system(size: 13)).foregroundStyle(.secondary)
            }
            Button("Continue", action: onClose).keyboardShortcut(.defaultAction)
        }
        .padding(24)
        .frame(width: 420)
    }
}
