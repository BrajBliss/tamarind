# Changelog

All notable changes to Tamarind are documented in this file.

## [1.4.3] - 2026-12-30

### Fixed
- **Delete All Entries** now keeps pinned entries (only unpinned history is deleted) and updates the confirmation and chooser copy to match.
- Made action options in overlay modals (**Delete All Entries?**, **Delete Entries From…**, **Rename Entry**, **Copy with Skin Tone**, **Custom Keywords**) hoverable and clickable.

## [1.4.2] - 2026-12-18

### Removed
- Removed the leftover **Primary Action** (`Paste to Active App` / `Copy to Clipboard`) pickers from **Settings → Clipboard History** and **Settings → Emoji**, along with obsolete Accessibility / auto-paste FAQ entries, and updated **Prefer Copying as Plain Text**.

## [1.4.1] - 2026-12-18

### Added
- **Interface Size** setting in **Settings → General → Appearance** (`Compact 90%`, `Default 100%`, `Large 115%`, `Extra Large 130%`) scaling windows, icons, rows, emoji cells, and typography together.

### Fixed
- Replaced the opaque blue-tinted backdrop with true macOS **Liquid Glass** (`.glassEffect(.regular.tint(...))`) using a pure neutral black tint (`0.04` white) so depth, refraction, and contrast look crisp with zero blue cast.
- **Quick Look (`⌘Y`)** now updates live in real time when navigating between images/files with `↑` / `↓` arrow keys or clicking items.

### Changed
- Removed Accessibility permission and auto-paste (`CGEvent`) completely — pressing `Enter` in Clipboard History or Emoji now copies directly to your clipboard with zero macOS Accessibility prompts after updates.

## [1.4.0] - 2026-12-18

### Added
- **Quick Look (`⌘Y`)** in Clipboard History (and **Actions → Quick Look**) to preview copied images and files in macOS's native Quick Look sheet without opening another app.

### Changed
- Deepened Dark Mode panel background to a darker, higher-contrast Raycast-style obsidian (`#161618` with clear glass) and bumped body/caption/metadata typography sizes for sharper readability.

## [1.3.3] - 2026-12-18

### Fixed
- Fixed Emoji search results going stale across keystrokes and `Frequently Used` / section rows keeping stale `sectionIndex` or layout by keying `EmojiSection` and `EmojiRow` IDs on `sectionIndex`, `title`, count, and leading emojis.

## [1.3.2] - 2026-12-17

### Fixed
- Gave **What's New** scroll views in `Tamarind Updates` and post-update windows a minimum height so release notes are always visible instead of collapsing.
- Styled inline code spans (`monospaced` + subtle tint) in `MarkdownNotesView` and normalized empty `"_None_"` release notes in `ChangelogView`.
- Added `pin.fill` badge on pinned Emoji cells, scrolled Emoji grid to top on search/clear, and prevented `SearchField.updateNSView` from overwriting active typing.

## [1.3.1] - 2026-12-16

### Fixed
- Rendered GitHub Release markdown (`###` headings, bullets, `**bold**`, and inline `code`) in **Changelog**, **Tamarind Updates**, and **What's New** windows.
- Triggered **Deploy Landing Page** only on `stable` so `main` merges no longer fail environment-protection checks.

## [1.3.0] - 2026-12-16

### Added
- **What's New** changelog inside the `Tamarind Updates` window before installing, plus a one-time **What's New** window shown automatically after an in-app update completes.
- **Changelog** window in **Settings → About → Help & Feedback** showing release notes for every version.

### Fixed
- Fixed truncated text in `Tamarind Updates` by widening the window and wrapping description text cleanly.

## [1.2.3] - 2026-12-15

### Fixed
- Saved a security-scoped bookmark for `/Applications` on first update so future in-app updates install automatically without asking for the folder again.

## [1.2.2] - 2026-12-15

### Fixed
- Removed resting hue tint behind emoji cells so the hue glow appears only when hovering or selected.
- Sped up pasting (`0.01s` delay and closing/pasting before recording history/usage) so quick Enter/Send keypresses don't beat the paste.
- Scrolling up to the top entry in Clipboard History or Emoji now scrolls all the way to the top header.
- Pinning an entry in Clipboard History now scrolls to the top automatically.

## [1.2.1] - 2026-12-13

### Fixed
- Fixed in-app updater failing with "Could not mount the downloaded .dmg" inside App Sandbox by using the release `.zip` with `ditto` + `codesign` verification and `NSOpenPanel` confirmation for `/Applications`.

## [1.2.0] - 2026-12-13

### Added
- **Save as File…** (`⌘S`) in Clipboard History to save copied images (PNG, JPEG, TIFF) or files directly via `NSSavePanel`.

## [1.1.1] - 2026-12-13

### Fixed
- Added an `/Applications` symlink inside the release `.dmg` so dragging `Tamarind.app` to Applications works as expected.
- Added macOS Gatekeeper ("Apple could not verify…" → **System Settings → Privacy & Security → Open Anyway**) instructions to `README.md` and `site/index.html`.

## [1.1.0] - 2026-12-13

### Added
- Opt-in **Link Previews** (`LinkPresentation`, off by default) for copied `http`/`https` links in Clipboard History.
- **Update Channel** picker (defaults to **Stable**) and in-app `.dmg` updater with live progress bar that cleans up the `.dmg` after installation.
- **About** tab in Settings with version info, GNU AGPL-3.0 / brand notice, **GitHub Sponsors**, **Buy Me a Coffee**, **Help & FAQ**, **Privacy**, and **Send Feedback…** (`feedback` label).
- **Emoji Primary Action** setting (Paste to Active App vs Copy to Clipboard).
- Conditional Developer ID signing & notarization in `.github/workflows/release.yml`, automated `.dmg` + `.zip` packaging, docs-to-wiki sync, and mobile hamburger navigation on `site/index.html`.

### Fixed
- Emoji grid keyboard scrolling (`ScrollViewReader` row tracking).
- `⌘A`, `⌘C`, `⌘V`, `⌘X`, `⌘Z` editing shortcuts in launcher search fields.
- Radial per-emoji hue glow behind each emoji instead of tinting the full cell.
- Settings `TabView` top padding overlap.

## [1.0.0] - 2026-12-12

### Added
- **Clipboard History** (`⌥⌘V`): searchable list and preview, pinning (`⌘.`), renaming (`⌘E`), type filtering (`⌘P`), bulk delete (`⇧⌘X`), plain-text paste (`⇧⌘V`), Paste Sequentially, and on-device OCR text recognition in images.
- **Emoji & Symbols** (`⌃⌘E`): 8-column grid, pinning, frequently used, skin tones (`⌥⌘V`), custom keywords (`⌘E`), and paste-and-reopen (`⇧⌘↵`).
- **Privacy & Sandbox**: App Sandbox, automatic exclusion of concealed/transient password manager copies, and configurable Disabled Applications.
- Automated unit tests (`TamarindTests`), CI/release/Pages workflows, and `docs/` architecture & release guides.
