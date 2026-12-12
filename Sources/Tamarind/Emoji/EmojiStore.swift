import Foundation

/// Pins, usage counts and custom keywords, keyed by the base emoji.
final class EmojiStore: ObservableObject {
    static let shared = EmojiStore()

    private let defaults = UserDefaults.standard

    @Published private(set) var pinned: [String] { didSet { defaults.set(pinned, forKey: "emojiPinned") } }
    @Published private(set) var usage: [String: Int] { didSet { defaults.set(usage, forKey: "emojiUsage") } }
    @Published private(set) var lastUsed: [String: Double] { didSet { defaults.set(lastUsed, forKey: "emojiLastUsed") } }
    @Published private(set) var keywords: [String: [String]] { didSet { defaults.set(keywords, forKey: "emojiKeywords") } }

    private init() {
        pinned = defaults.stringArray(forKey: "emojiPinned") ?? []
        usage = defaults.dictionary(forKey: "emojiUsage") as? [String: Int] ?? [:]
        lastUsed = defaults.dictionary(forKey: "emojiLastUsed") as? [String: Double] ?? [:]
        keywords = defaults.dictionary(forKey: "emojiKeywords") as? [String: [String]] ?? [:]
    }

    func isPinned(_ emoji: Emoji) -> Bool { pinned.contains(emoji.e) }

    func togglePin(_ emoji: Emoji) {
        if let index = pinned.firstIndex(of: emoji.e) { pinned.remove(at: index) } else { pinned.append(emoji.e) }
    }

    func movePin(_ emoji: Emoji, by offset: Int) {
        guard let index = pinned.firstIndex(of: emoji.e) else { return }
        let target = index + offset
        guard pinned.indices.contains(target) else { return }
        pinned.swapAt(index, target)
    }

    func recordUse(_ emoji: Emoji) {
        usage[emoji.e, default: 0] += 1
        lastUsed[emoji.e] = Date().timeIntervalSince1970
    }

    func resetUsage(_ emoji: Emoji) {
        usage[emoji.e] = nil
        lastUsed[emoji.e] = nil
    }

    /// Most used first; ties go to the more recent.
    func frequent(limit: Int) -> [String] {
        usage.keys.sorted {
            let a = usage[$0] ?? 0, b = usage[$1] ?? 0
            return a != b ? a > b : (lastUsed[$0] ?? 0) > (lastUsed[$1] ?? 0)
        }
        .prefix(limit)
        .map { $0 }
    }

    func customKeywords(_ emoji: Emoji) -> [String] { keywords[emoji.e] ?? [] }

    func setKeywords(_ emoji: Emoji, from text: String) {
        let words = text.split(whereSeparator: { $0 == "," || $0.isWhitespace })
            .map { $0.lowercased() }
            .filter { !$0.isEmpty }
        keywords[emoji.e] = words.isEmpty ? nil : words
    }
}
