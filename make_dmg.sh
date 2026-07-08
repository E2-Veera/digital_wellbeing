#!/bin/bash
# Packages the app into a STYLED .dmg — custom background, big icons, and a
# drag-to-Applications layout. Run ./build.sh first, then ./make_dmg.sh.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Glow Reminder"
VOL="Glow Reminder"
APP="build/$APP_NAME.app"
OUT="dist/Glow-Reminder.dmg"
BG1="Resources/dmg_bg.png"
BG2="Resources/dmg_bg@2x.png"
TIFF="dist/_dmg_bg.tiff"
TMP_DMG="dist/_glow_rw.dmg"

[ -d "$APP" ] || { echo "❌ $APP not found — run ./build.sh first"; exit 1; }
mkdir -p dist

# grab the live Applications-folder icon so it's always visible in the window
# (Finder can render a symlink's icon blank), then build the background.
swift - "Resources/_apps_icon.png" <<'SWIFT' 2>/dev/null || true
import Cocoa
let icon = NSWorkspace.shared.icon(forFile: "/Applications")
icon.size = NSSize(width: 256, height: 256)
if let tiff = icon.tiffRepresentation,
   let rep = NSBitmapImageRep(data: tiff),
   let png = rep.representation(using: .png, properties: [:]) {
    try? png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
}
SWIFT

# background: build a HiDPI (1x+2x) TIFF so Finder sizes it correctly & crisply
python3 tools/make_dmg_bg.py
rm -f "Resources/_apps_icon.png"
tiffutil -cathidpicheck "$BG1" "$BG2" -out "$TIFF" >/dev/null 2>&1

echo "📦 Preparing a writable image…"
rm -f "$OUT" "$TMP_DMG"
# size = app size + slack
SIZE_MB=$(( $(du -sm "$APP" | cut -f1) + 60 ))
hdiutil create -size "${SIZE_MB}m" -volname "$VOL" -fs HFS+ -ov "$TMP_DMG" >/dev/null

# unmount any stale copy, then mount ours
hdiutil detach "/Volumes/$VOL" >/dev/null 2>&1 || true
DEV=$(hdiutil attach "$TMP_DMG" -readwrite -noverify -noautoopen \
      | grep -E '^/dev/' | head -1 | awk '{print $1}')
MNT="/Volumes/$VOL"

echo "🎨 Adding app, Applications shortcut, background…"
cp -R "$APP" "$MNT/$APP_NAME.app"
ln -s /Applications "$MNT/Applications"
mkdir -p "$MNT/.background"
cp "$TIFF" "$MNT/.background/bg.tiff"

echo "🪟 Styling the window (Finder)…"
STYLED=1
osascript <<APPLESCRIPT || STYLED=0
tell application "Finder"
  tell disk "$VOL"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {300, 140, 900, 540}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 128
    set text size of opts to 12
    set background picture of opts to file ".background:bg.tiff"
    set position of item "$APP_NAME.app" of container window to {150, 235}
    set position of item "Applications" of container window to {450, 235}
    update without registering applications
    delay 1
    close
  end tell
end tell
APPLESCRIPT

sync
hdiutil detach "$DEV" >/dev/null 2>&1 || hdiutil detach "$MNT" >/dev/null 2>&1 || true

echo "💿 Compressing…"
hdiutil convert "$TMP_DMG" -format UDZO -imagekey zlib-level=9 -ov -o "$OUT" >/dev/null
rm -f "$TMP_DMG" "$TIFF"

SIZE=$(du -h "$OUT" | cut -f1 | tr -d ' ')
echo ""
if [ "$STYLED" = "1" ]; then
    echo "✅ Styled DMG ready: $OUT ($SIZE)"
else
    echo "⚠️  DMG built ($OUT, $SIZE) but Finder styling was skipped."
    echo "   (Grant Terminal permission to control Finder: System Settings →"
    echo "    Privacy & Security → Automation, then re-run ./make_dmg.sh.)"
fi
