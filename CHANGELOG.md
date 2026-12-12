# Changelog

All notable changes to Tamarind are documented in this file.

## [Unreleased]

### Added
- Automated unit tests (`TamarindTests`) for clipboard classification, retention pruning, sequential paste ordering, emoji search/navigation, and hue detection.
- GitHub Actions CI, multi-channel release workflow (`alpha` → `preview` → `beta` → `rc` → `stable`), and GitHub Pages deployment for `site/`.
- `VERSION` file read by `scripts/build-app.sh`.

## [1.0.0] - 2026-12-13

### Added
- **Clipboard History** (`⌥⌘V`): searchable list and preview, pinning (`⌘.`), renaming (`⌘E`), type filtering (`⌘P`), bulk delete (`⇧⌘X`), plain-text paste (`⇧⌘V`), Paste Sequentially, and on-device OCR text recognition in images.
- **Emoji & Symbols** (`⌃⌘E`): 8-column grid with per-emoji color tints, pinning, frequently used, skin tones (`⌥⌘V`), custom keywords (`⌘E`), and paste-and-reopen (`⇧⌘↵`).
- **Privacy & Sandbox**: App Sandbox with zero network entitlements, automatic exclusion of concealed/transient password manager copies, and configurable Disabled Applications.
