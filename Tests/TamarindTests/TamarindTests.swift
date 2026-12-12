import Foundation
import Testing
@testable import Tamarind

@Suite("Tamarind Unit Tests")
struct TamarindTests {
    // MARK: - ClipboardStore.classify

    @Test("Classifies colors correctly")
    func classifyColors() {
        #expect(ClipboardStore.classify("#E08A45") == .color)
        #expect(ClipboardStore.classify("#fff") == .color)
        #expect(ClipboardStore.classify("rgb(224, 138, 69)") == .color)
        #expect(ClipboardStore.classify("hsl(27, 72%, 57%)") == .color)
    }

    @Test("Classifies emails correctly")
    func classifyEmails() {
        #expect(ClipboardStore.classify("hello@tamarind.app") == .email)
        #expect(ClipboardStore.classify("mailto:hello@tamarind.app") == .email)
    }

    @Test("Classifies links correctly")
    func classifyLinks() {
        #expect(ClipboardStore.classify("https://github.com/BrajBliss/tamarind") == .link)
        #expect(ClipboardStore.classify("http://example.com/path?a=1") == .link)
    }

    @Test("Classifies plain and multiline text as text")
    func classifyTextAndMultiline() {
        #expect(ClipboardStore.classify("just plain text") == .text)
        #expect(ClipboardStore.classify("https://example.com\nsecond line") == .text)
    }

    // MARK: - Retention Pruning

    @Test("Retention pruning keeps pinned and recent items")
    func retentionPruningKeepsPinnedAndRecent() {
        let now = Date()
        let old = now.addingTimeInterval(-3600)
        let recent = now.addingTimeInterval(-60)

        let expiredUnpinned = ClipItem(kind: .text, text: "old", contentHash: "1", lastCopied: old, pinnedAt: nil)
        let expiredPinned = ClipItem(kind: .text, text: "pinned", contentHash: "2", lastCopied: old, pinnedAt: old)
        let freshUnpinned = ClipItem(kind: .text, text: "fresh", contentHash: "3", lastCopied: recent, pinnedAt: nil)

        let expired = ClipboardStore.expiredIDs(
            in: [expiredUnpinned, expiredPinned, freshUnpinned],
            retentionInterval: 1800,
            now: now
        )

        #expect(expired == [expiredUnpinned.id])
    }

    // MARK: - PasteSequence Order & Timeout

    @Test("PasteSequence advances in order and resets on timeout")
    func pasteSequenceOrderAndTimeout() {
        let now = Date()
        let withinTimeout = now.addingTimeInterval(-5)
        let pastTimeout = now.addingTimeInterval(-60)

        #expect(PasteSequence.nextIndex(currentIndex: 0, lastPaste: withinTimeout, now: now, timeout: 30, count: 3) == 0)
        #expect(PasteSequence.nextIndex(currentIndex: 1, lastPaste: withinTimeout, now: now, timeout: 30, count: 3) == 1)
        #expect(PasteSequence.nextIndex(currentIndex: 2, lastPaste: withinTimeout, now: now, timeout: 30, count: 3) == 2)
        #expect(PasteSequence.nextIndex(currentIndex: 3, lastPaste: withinTimeout, now: now, timeout: 30, count: 3) == nil)
        #expect(PasteSequence.nextIndex(currentIndex: 2, lastPaste: pastTimeout, now: now, timeout: 30, count: 3) == 0)
    }

    // MARK: - EmojiModel Scoring & Navigation

    @Test("EmojiModel scores exact, keyword, symbol, and miss")
    func emojiScoring() {
        let model = EmojiModel()
        let fire = Emoji(e: "🔥", n: "fire", k: ["flame", "hot"], v: nil, s: nil)
        let campfire = Emoji(e: "🏕️", n: "camping", k: ["fire", "tent"], v: nil, s: nil)
        let symbol = Emoji(e: "★", n: "black star", k: ["star"], v: nil, s: 1)

        let exactScore = model.score(fire, "fire")
        let keywordScore = model.score(campfire, "fire")
        let symbolScore = model.score(symbol, "star")
        let missScore = model.score(fire, "nonexistent")

        #expect(exactScore == 0)
        #expect(keywordScore != nil)
        if let exactScore, let keywordScore {
            #expect(exactScore < keywordScore)
        }
        #expect(symbolScore != nil)
        #expect(missScore == nil)
    }

    @Test("EmojiModel grid navigation steps across sections and clamps at start")
    func emojiGridNavigation() {
        let model = EmojiModel()
        model.refresh()
        guard model.sections.count >= 2,
              model.sections[0].emojis.count >= 2,
              !model.sections[1].emojis.isEmpty else {
            return
        }

        let start = GridPosition(section: 0, index: 0)
        #expect(model.step(start, by: 1) == GridPosition(section: 0, index: 1))
        #expect(model.step(start, by: -1) == start)

        let endOfFirst = GridPosition(section: 0, index: model.sections[0].emojis.count - 1)
        #expect(model.step(endOfFirst, by: 1) == GridPosition(section: 1, index: 0))
    }

    // MARK: - EmojiHue

    @Test("EmojiHue returns nil for grey/black emoji and distinct hues for colorful emoji")
    func emojiHueReturnsNilForGreyEmoji() {
        #expect(EmojiHue.color(for: "⚫") == nil)
        #expect(EmojiHue.color(for: "▫️") == nil)
        let fire = EmojiHue.color(for: "🔥")
        let purpleHeart = EmojiHue.color(for: "💜")
        #expect(fire != nil)
        #expect(purpleHeart != nil)
        #expect(fire != purpleHeart)
    }

    // MARK: - UpdateChecker

    @Test("UpdateChecker compares semantic version strings")
    func updateCheckerVersionComparison() {
        #expect(UpdateChecker.isNewer("1.0.1", than: "1.0.0") == true)
        #expect(UpdateChecker.isNewer("1.1.0", than: "1.0.9") == true)
        #expect(UpdateChecker.isNewer("1.0.0", than: "1.0.0") == false)
        #expect(UpdateChecker.isNewer("0.9.9", than: "1.0.0") == false)
    }
}
