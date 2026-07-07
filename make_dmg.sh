#!/bin/bash
# Packages the built app into a distributable .dmg (drag-to-Applications).
# Run ./build.sh first, then ./make_dmg.sh  ->  dist/Glow-Reminder.dmg
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Glow Reminder"
APP="build/$APP_NAME.app"
VOL="Glow Reminder"
OUT="dist/Glow-Reminder.dmg"

[ -d "$APP" ] || { echo "❌ $APP not found — run ./build.sh first"; exit 1; }

mkdir -p dist
rm -f "$OUT"
STAGE="$(mktemp -d)"

echo "📦 Staging…"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"   # drag-to-install target

echo "💿 Building DMG…"
hdiutil create \
    -volname "$VOL" \
    -srcfolder "$STAGE" \
    -fs HFS+ \
    -format UDZO \
    -ov \
    "$OUT" >/dev/null

rm -rf "$STAGE"
SIZE=$(du -h "$OUT" | cut -f1 | tr -d ' ')
echo ""
echo "✅ Built: $OUT ($SIZE)"
echo "   Open it and drag the app into Applications."
