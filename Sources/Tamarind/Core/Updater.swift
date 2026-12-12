import AppKit
import Foundation

/// Checks GitHub Releases for a newer stable version when requested or opted in.
final class UpdateChecker {
    static let shared = UpdateChecker()
    private init() {}

    private struct Release: Decodable {
        let tag_name: String
        let html_url: String
        let assets: [Asset]

        struct Asset: Decodable {
            let name: String
            let browser_download_url: String
        }
    }

    func checkForUpdates(silent: Bool) {
        guard let url = URL(string: "https://api.github.com/repos/BrajBliss/tamarind/releases/latest") else { return }
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 10

        URLSession.shared.dataTask(with: request) { data, response, _ in
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200, let data, let release = try? JSONDecoder().decode(Release.self, from: data) else {
                if !silent {
                    DispatchQueue.main.async { self.showUpToDateAlert(current: self.currentVersion) }
                }
                return
            }

            let latest = release.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            let current = self.currentVersion
            DispatchQueue.main.async {
                if Self.isNewer(latest, than: current) {
                    let download = release.assets.first(where: { $0.name.hasSuffix(".dmg") })?.browser_download_url ?? release.html_url
                    self.showUpdateAvailableAlert(latest: latest, current: current, downloadURL: download)
                } else if !silent {
                    self.showUpToDateAlert(current: current)
                }
            }
        }.resume()
    }

    private var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    static func isNewer(_ candidate: String, than current: String) -> Bool {
        let a = candidate.split(separator: ".").compactMap { Int($0) }
        let b = current.split(separator: ".").compactMap { Int($0) }
        let count = max(a.count, b.count)
        for i in 0..<count {
            let av = i < a.count ? a[i] : 0
            let bv = i < b.count ? b[i] : 0
            if av != bv { return av > bv }
        }
        return false
    }

    private func showUpdateAvailableAlert(latest: String, current: String, downloadURL: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Tamarind \(latest) is available"
        alert.informativeText = "You're currently on version \(current). Download the latest release from GitHub?"
        alert.addButton(withTitle: "Download Update")
        alert.addButton(withTitle: "Later")
        if alert.runModal() == .alertFirstButtonReturn, let url = URL(string: downloadURL) {
            NSWorkspace.shared.open(url)
        }
    }

    private func showUpToDateAlert(current: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "You're up to date"
        alert.informativeText = "Tamarind \(current) is the latest version."
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}
