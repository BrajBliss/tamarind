import SwiftUI

/// Tamarind's design tokens. Views use these instead of literal numbers and colors; see DESIGN.md.
enum Theme {
    enum Palette {
        /// Tamarind amber, from the icon. Used sparingly: brand moments, never on every row.
        static let accent = Color(red: 0xE0 / 255, green: 0x8A / 255, blue: 0x45 / 255)
        static let accentDeep = Color(red: 0xA4 / 255, green: 0x47 / 255, blue: 0x1F / 255)
        static let pod = Color(red: 0x6B / 255, green: 0x34 / 255, blue: 0x17 / 255)

        static let selection = Color.primary.opacity(0.13)
        static let selectionStrong = Color.primary.opacity(0.18)
        static let fillSubtle = Color.primary.opacity(0.05)
        static let fillMuted = Color.primary.opacity(0.08)
        static let keyCap = Color.primary.opacity(0.09)
        static let hairline = Color.primary.opacity(0.11)
        static let border = Color.primary.opacity(0.18)
        static let footer = Color.primary.opacity(0.04)
        static let scrim = Color.black.opacity(0.32)
        static let glassBase = Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return isDark
                ? NSColor(srgbRed: 0.085, green: 0.085, blue: 0.095, alpha: 0.94)
                : NSColor.windowBackgroundColor.withAlphaComponent(0.92)
        })
        static let destructive = Color.red

        /// Emoji tints: soft at rest, stronger when selected.
        static let tintRest = 0.12
        static let tintSelected = 0.30
    }

    enum Typography {
        static let search = Font.system(size: 17)
        static let body = Font.system(size: 13.5)
        static let bodyStrong = Font.system(size: 13.5, weight: .semibold)
        static let caption = Font.system(size: 12.5)
        static let captionStrong = Font.system(size: 12.5, weight: .medium)
        static let footnote = Font.system(size: 11.5)
        static let sectionHeader = Font.system(size: 11.5, weight: .semibold)
        static let keyCap = Font.system(size: 11, weight: .medium)
        static let emptyTitle = Font.system(size: 15, weight: .semibold)
        static let emptyMessage = Font.system(size: 13)
        static let mono = Font.system(size: 13.5, design: .monospaced)
        static let emoji = Font.system(size: 38)
        static let symbol = Font.system(size: 30)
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
        static let searchBar: CGFloat = 56
        static let footer: CGFloat = 40
        static let row: CGFloat = 38
        static let actionRow: CGFloat = 30
        static let emojiCell: CGFloat = 72
        static let rowIcon: CGFloat = 20
        static let keyCap: CGFloat = 18
        static let listWidth: CGFloat = 300
        static let actionPanelWidth: CGFloat = 320
        static let dialogWidth: CGFloat = 380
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
