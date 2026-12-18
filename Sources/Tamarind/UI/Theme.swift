import SwiftUI

/// Tamarind's design tokens. Views use these instead of literal numbers and colors; see DESIGN.md.
enum Theme {
    enum Palette {
        /// Tamarind amber, from the icon. Used sparingly: brand moments, never on every row.
        static let accent = Color(red: 0xE0 / 255, green: 0x8A / 255, blue: 0x45 / 255)
        static let accentDeep = Color(red: 0xA4 / 255, green: 0x47 / 255, blue: 0x1F / 255)
        static let pod = Color(red: 0x6B / 255, green: 0x34 / 255, blue: 0x17 / 255)

        static let selection = Color.primary.opacity(0.14)
        static let selectionStrong = Color.primary.opacity(0.20)
        static let fillSubtle = Color.primary.opacity(0.05)
        static let fillMuted = Color.primary.opacity(0.08)
        static let keyCap = Color.primary.opacity(0.10)
        static let hairline = Color.primary.opacity(0.12)
        static let border = Color.primary.opacity(0.18)
        static let footer = Color.primary.opacity(0.04)
        static let scrim = Color.black.opacity(0.32)
        static let glassTint = Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return isDark
                ? NSColor(white: 0.04, alpha: 0.48)
                : NSColor(white: 1.0, alpha: 0.25)
        })
        static let destructive = Color.red

        /// Emoji tints: soft at rest, stronger when selected.
        static let tintRest = 0.12
        static let tintSelected = 0.30
    }

    private static var scale: CGFloat { Preferences.shared.appScale.factor }
    private static func s(_ base: CGFloat) -> CGFloat { round(base * scale) }

    enum Typography {
        static var search: Font { .system(size: s(17)) }
        static var body: Font { .system(size: s(13.5)) }
        static var bodyStrong: Font { .system(size: s(13.5), weight: .semibold) }
        static var caption: Font { .system(size: s(12.5)) }
        static var captionStrong: Font { .system(size: s(12.5), weight: .medium) }
        static var footnote: Font { .system(size: s(11.5)) }
        static var sectionHeader: Font { .system(size: s(11.5), weight: .semibold) }
        static var keyCap: Font { .system(size: s(11), weight: .medium) }
        static var emptyTitle: Font { .system(size: s(15), weight: .semibold) }
        static var emptyMessage: Font { .system(size: s(13)) }
        static var mono: Font { .system(size: s(13.5), design: .monospaced) }
        static var emoji: Font { .system(size: s(38)) }
        static var symbol: Font { .system(size: s(30)) }
    }

    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let s: CGFloat = 6
        static let m: CGFloat = 8
        static let l: CGFloat = 10
        static let xl: CGFloat = 14
        static let xxl: CGFloat = 18
        static let xxxl: CGFloat = 24
    }

    enum Radius {
        static let keyCap: CGFloat = 5
        static let control: CGFloat = 6
        static let actionRow: CGFloat = 9
        static let row: CGFloat = 11
        static let actionPanel: CGFloat = 14
        static let cell: CGFloat = 16
        static let dialog: CGFloat = 16
        static let hud: CGFloat = 18
        static let window: CGFloat = 22
    }

    enum Size {
        static let panel = CGSize(width: 750, height: 475)
        static var searchBar: CGFloat { s(56) }
        static var footer: CGFloat { s(40) }
        static var row: CGFloat { s(38) }
        static var actionRow: CGFloat { s(30) }
        static var emojiCell: CGFloat { s(72) }
        static var rowIcon: CGFloat { s(20) }
        static var keyCap: CGFloat { s(18) }
        static var listWidth: CGFloat { s(300) }
        static var actionPanelWidth: CGFloat { s(320) }
        static var dialogWidth: CGFloat { s(380) }
    }

    enum Motion {
        static let open = Animation.spring(duration: 0.22, bounce: 0.2)
        static let select = Animation.spring(duration: 0.18, bounce: 0.3)
        static let pin = Animation.snappy
        static let openScale: CGFloat = 0.97
        static let selectedEmojiScale: CGFloat = 1.08
        static let hudFade: Double = 0.25
        static let hudDuration: Double = 1.3
    }
}
