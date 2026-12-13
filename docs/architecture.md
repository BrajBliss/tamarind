# Architecture & Data Flow

Tamarind is a non-activating macOS 27+ (Apple silicon `arm64`) menu-bar app with two keyboard-driven launchers: **Clipboard History** (`⌥⌘V`) and **Emoji & Symbols** (`⌃⌘E`).

## Module Map

```mermaid
flowchart TD
    App["AppDelegate & main.swift"] --> HotKey["Core/HotKey.swift (Carbon)"]
    App --> Panel["Core/Panel.swift (Floating NSPanel)"]
    App --> Help["UI/Help.swift (FAQ, Privacy, Tooltips)"]
    App --> Settings["UI/SettingsView.swift"]

    Panel --> ClipModel["Clipboard/ClipboardModel.swift"]
    Panel --> EmojiModel["Emoji/EmojiModel.swift"]

    ClipModel --> ClipStore["Clipboard/ClipboardStore.swift"]
    ClipModel --> PasteSeq["Clipboard/PasteSequence.swift"]
    ClipStore --> Vision["On-Device Vision OCR"]
    ClipStore --> Disk["Sandbox Container (history.json + blobs)"]

    EmojiModel --> EmojiStore["Emoji/EmojiStore.swift"]
    EmojiModel --> EmojiData["Emoji/EmojiData.swift (emoji.json)"]
    EmojiModel --> EmojiHue["Emoji/EmojiHue.swift"]

    ClipModel --> Paster["Core/Paster.swift"]
    EmojiModel --> Paster
    PasteSeq --> Paster
    Paster --> CGEvent["NSPasteboard + CGEvent (⌘V)"]
```

## Clipboard Capture & Paste Sequence

```mermaid
sequenceDiagram
    participant User
    participant FrontApp as Frontmost App
    participant Store as ClipboardStore
    participant Panel as Tamarind Panel
    participant Paster

    FrontApp->>Store: Pasteboard changeCount updates (0.4s poll)
    Store->>Store: Check ownMarker, concealed/transient types, disabledApps
    Store->>Store: Classify (text, link, email, color, image, file) & save
    opt Image with Text Recognition enabled
        Store->>Store: Run on-device Vision OCR
    end

    User->>Panel: Press ⌥⌘V
    Panel-->>FrontApp: Stay non-activating (keep FrontApp focused)
    User->>Panel: Search & press ↵
    Panel->>Paster: Write item + ownMarker to NSPasteboard
    Paster->>FrontApp: Post ⌘V via CGEvent (requires Accessibility)
```

## Emoji Picker Flow

```mermaid
sequenceDiagram
    participant User
    participant Model as EmojiModel
    participant Store as EmojiStore
    participant Hue as EmojiHue
    participant Paster

    User->>Model: Press ⌃⌘E
    Model->>Store: Load pinned & frequently used
    Model->>Hue: Compute cached per-emoji tint (nil for grey/black)
    User->>Model: Type query / navigate 8-column grid
    User->>Model: Press ↵ (or ⌥⌘V for skin tone, ⇧⌘↵ to keep open)
    Model->>Paster: Write emoji & post ⌘V
    Model->>Store: Record usage count
```

## Sandbox & Privacy Boundaries

- **Entitlements:** `com.apple.security.app-sandbox`, `com.apple.security.files.user-selected.read-write`, and `com.apple.security.network.client` (used only when the user opts into Link Previews or Updates).
- **Network:** Offline by default; zero telemetry/logs. When **Link Previews** is enabled in Settings, `LinkPresentation` (`LPMetadataProvider`) fetches only the page title and icon for previewed `http`/`https` links.
- **Data location:** `~/Library/Containers/app.tamarind/Data/Library/Application Support/Tamarind/` (`history.json` with `0600` permissions + blobs) and container `UserDefaults`.
- **Excluded items:** Concealed/transient/auto-generated pasteboard types (`org.nspasteboard.*`, `com.agilebits.onepassword`), disabled apps (`Passwords`, `Keychain Access`), and Universal Clipboard items unless enabled.
