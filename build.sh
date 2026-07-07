#!/bin/bash
# Builds "Glow Reminder.app" from source. No Xcode GUI needed — just run:
#   ./build.sh
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="Glow Reminder"
BUNDLE_ID="com.glowreminder.app"
BUILD_DIR="build"
APP="$BUILD_DIR/$APP_NAME.app"
MACOS="$APP/Contents/MacOS"
RES="$APP/Contents/Resources"

echo "🧹 Cleaning previous build…"
rm -rf "$APP"
mkdir -p "$MACOS" "$RES"

echo "🛠  Compiling Swift…"
swiftc -swift-version 5 -O \
    -framework Cocoa \
    -o "$MACOS/GlowReminder" \
    app/main.swift

echo "🎨 Copying resources…"
cp Resources/avatar.gif "$RES/avatar.gif"
for slot in water eye; do
    if [ -d "Resources/avatar_${slot}" ]; then
        cp -R "Resources/avatar_${slot}" "$RES/avatar_${slot}"
        echo "   bundled ${slot}: $(ls Resources/avatar_${slot}/frame_*.png 2>/dev/null | wc -l | tr -d ' ') frames"
    fi
done
# icons (generate if missing)
if [ ! -f Resources/AppIcon.icns ] || [ ! -f Resources/menubar_icon.png ]; then
    python3 tools/make_icon.py || echo "  (icon generation skipped)"
fi
[ -f Resources/menubar_icon.png ] && cp Resources/menubar_icon.png "$RES/menubar_icon.png"
[ -f Resources/AppIcon.icns ] && cp Resources/AppIcon.icns "$RES/AppIcon.icns"

echo "📄 Writing Info.plist…"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$APP_NAME</string>
    <key>CFBundleDisplayName</key><string>$APP_NAME</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleVersion</key><string>1.0</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleExecutable</key><string>GlowReminder</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>LSMinimumSystemVersion</key><string>12.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSHumanReadableCopyright</key><string>Glow Reminder</string>
</dict>
</plist>
PLIST

# Ad-hoc code signature so macOS is happier launching it locally.
echo "🔏 Ad-hoc signing…"
codesign --force --deep --sign - "$APP" 2>/dev/null || echo "  (codesign skipped)"

echo ""
echo "✅ Built: $APP"
echo "   Double-click it, or run: open \"$APP\""
