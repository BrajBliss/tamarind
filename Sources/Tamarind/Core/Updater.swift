import AppKit
import Foundation

/// Checks GitHub Releases for the selected channel and installs the update .dmg in-app.
final class UpdateChecker {
    static let shared = UpdateChecker()
    private init() {}

    private struct Release: Decodable {
        let tag_name: String
        let html_url: String
        let prerelease: Bool
        let draft: Bool
        let assets: [Asset]

        struct Asset: Decodable {
            let name: String
            let browser_download_url: String
        }
    }

    func checkForUpdates(silent: Bool) {
        let channel = Preferences.shared.updateChannel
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
                    DispatchQueue.main.async { self.showUpToDateAlert(current: self.currentVersion, channel: channel) }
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
                    DispatchQueue.main.async { self.showUpToDateAlert(current: self.currentVersion, channel: channel) }
                }
                return
            }

            let latest = release.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            let current = self.currentVersion
            DispatchQueue.main.async {
                if Self.isNewer(latest, than: current) {
                    let dmgURL = release.assets.first(where: { $0.name.hasSuffix(".dmg") })?.browser_download_url
                    self.showUpdateAvailableAlert(latest: latest, current: current, dmgURL: dmgURL, fallbackURL: release.html_url)
                } else if !silent {
                    self.showUpToDateAlert(current: current, channel: channel)
                }
            }
        }.resume()
    }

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

    private func showUpdateAvailableAlert(latest: String, current: String, dmgURL: String?, fallbackURL: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Tamarind \(latest) is available"
        alert.informativeText = "You're currently on version \(current). Install the update now? The downloaded .dmg is deleted automatically afterward."
        alert.addButton(withTitle: dmgURL == nil ? "Open Release Page" : "Install Update")
        alert.addButton(withTitle: "Later")
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        if let dmgURL, let url = URL(string: dmgURL) {
            downloadAndInstall(from: url, fallbackURL: fallbackURL)
        } else if let url = URL(string: fallbackURL) {
            NSWorkspace.shared.open(url)
        }
    }

    private func downloadAndInstall(from url: URL, fallbackURL: String) {
        let task = URLSession.shared.downloadTask(with: url) { tempURL, _, _ in
            guard let tempURL else {
                DispatchQueue.main.async { self.openFallback(fallbackURL) }
                return
            }
            let dmgURL = FileManager.default.temporaryDirectory.appendingPathComponent("Tamarind-update-\(UUID().uuidString).dmg")
            try? FileManager.default.moveItem(at: tempURL, to: dmgURL)
            defer { try? FileManager.default.removeItem(at: dmgURL) }

            guard let mountPoint = self.attachDMG(at: dmgURL) else {
                DispatchQueue.main.async { self.openFallback(fallbackURL) }
                return
            }
            defer { self.detachDMG(at: mountPoint) }

            let sourceApp = mountPoint.appendingPathComponent("Tamarind.app")
            let destinationApp = URL(fileURLWithPath: "/Applications/Tamarind.app")
            do {
                if FileManager.default.fileExists(atPath: destinationApp.path) {
                    try FileManager.default.removeItem(at: destinationApp)
                }
                try FileManager.default.copyItem(at: sourceApp, to: destinationApp)
                DispatchQueue.main.async {
                    let config = NSWorkspace.OpenConfiguration()
                    config.createsNewApplicationInstance = true
                    NSWorkspace.shared.openApplication(at: destinationApp, configuration: config) { _, _ in
                        DispatchQueue.main.async { NSApp.terminate(nil) }
                    }
                }
            } catch {
                DispatchQueue.main.async { self.openFallback(fallbackURL) }
            }
        }
        task.resume()
    }

    private func attachDMG(at url: URL) -> URL? {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = ["attach", url.path, "-nobrowse", "-quiet", "-plist"]
        process.standardOutput = pipe
        guard (try? process.run()) != nil else { return nil }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let entities = plist["system-entities"] as? [[String: Any]],
              let path = entities.compactMap({ $0["mount-point"] as? String }).first else { return nil }
        return URL(fileURLWithPath: path)
    }

    private func detachDMG(at mountPoint: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = ["detach", mountPoint.path, "-quiet"]
        try? process.run()
        process.waitUntilExit()
    }

    private func openFallback(_ urlString: String) {
        if let url = URL(string: urlString) { NSWorkspace.shared.open(url) }
    }

    private func showUpToDateAlert(current: String, channel: UpdateChannel) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "You're up to date"
        alert.informativeText = "Tamarind \(current) is the latest version on the \(channel.title) channel."
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}
