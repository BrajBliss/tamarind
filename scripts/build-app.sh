#!/bin/bash
# Builds build/Tamarind.app (release, Apple silicon only, ad-hoc signed). Pass --install to copy it to /Applications.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="$(tr -d '[:space:]' < VERSION)"
BUILD_NUMBER="$(git rev-list --count HEAD 2>/dev/null || echo 1)"

swift build -c release --arch arm64
BIN="$(VERSION="$(tr -d '[:space:]' < VERSION)"
BUILD_NUMBER="$(git rev-list --count HEAD 2>/dev/null || echo 1)"

swift build -c release --arch arm64 --show-bin-path)"
APP="build/Tamarind.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/Tamarind" "$APP/Contents/MacOS/Tamarind"
cp Sources/Tamarind/Resources/emoji.json "$APP/Contents/Resources/emoji.json"
cp Assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Tamarind</string>
    <key>CFBundleDisplayName</key><string>Tamarind</string>
    <key>CFBundleIdentifier</key><string>app.tamarind</string>
    <key>CFBundleExecutable</key><string>Tamarind</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundleVersion</key><string>${BUILD_NUMBER}</string>
    <key>LSMinimumSystemVersion</key><string>27.0</string>
    <key>LSArchitecturePriority</key><array><string>arm64</string></array>
    <key>LSRequiresNativeExecution</key><true/>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

# App Sandbox: network.client is used only when the user opts into Link Previews in Settings.
# files.user-selected.read-only is for apps picked in Settings → Disabled Applications.
cat > build/Tamarind.entitlements <<ENT
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key><true/>
    <key>com.apple.security.files.user-selected.read-only</key><true/>
    <key>com.apple.security.network.client</key><true/>
</dict>
</plist>
ENT

codesign --force --deep --sign - --entitlements build/Tamarind.entitlements "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
    pkill -x Tamarind || true
    rm -rf /Applications/Tamarind.app
    cp -R "$APP" /Applications/
    echo "Installed to /Applications/Tamarind.app"
fi
