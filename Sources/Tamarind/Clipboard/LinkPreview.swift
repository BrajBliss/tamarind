import AppKit
import LinkPresentation
import SwiftUI

struct LinkPreviewData {
    var title: String?
    var host: String
    var icon: NSImage?
}

/// Fetches page title and icon for copied http/https links using Apple's LinkPresentation
/// only when Link Previews is enabled in Settings.
final class LinkPreviewLoader: ObservableObject {
    @Published private(set) var data: LinkPreviewData?
    @Published private(set) var isLoading = false

    private static var cache: [URL: LinkPreviewData] = [:]
    private var activeURL: URL?

    func load(urlString: String?) {
        guard Preferences.shared.linkPreviews,
              let raw = urlString?.trimmingCharacters(in: .whitespacesAndNewlines),
              let url = URL(string: raw),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host
        else {
            data = nil
            isLoading = false
            activeURL = nil
            return
        }

        if let cached = Self.cache[url] {
            data = cached
            isLoading = false
            return
        }

        if activeURL == url { return }
        activeURL = url
        data = nil
        isLoading = true

        let provider = LPMetadataProvider()
        provider.timeout = 5
        provider.shouldFetchSubresources = true
        provider.startFetchingMetadata(for: url) { [weak self] metadata, _ in
            guard let metadata else {
                DispatchQueue.main.async {
                    guard self?.activeURL == url else { return }
                    self?.isLoading = false
                }
                return
            }
            let title = metadata.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let iconProvider = metadata.iconProvider {
                iconProvider.loadObject(ofClass: NSImage.self) { image, _ in
                    let preview = LinkPreviewData(title: title, host: host, icon: image as? NSImage)
                    DispatchQueue.main.async {
                        Self.cache[url] = preview
                        guard self?.activeURL == url else { return }
                        self?.data = preview
                        self?.isLoading = false
                    }
                }
            } else {
                let preview = LinkPreviewData(title: title, host: host, icon: nil)
                DispatchQueue.main.async {
                    Self.cache[url] = preview
                    guard self?.activeURL == url else { return }
                    self?.data = preview
                    self?.isLoading = false
                }
            }
        }
    }
}
