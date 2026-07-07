#!/bin/bash
# Turn a video into a transparent avatar for one of the two reminder slots.
#
#   ./make_avatar.sh water  assets/drink_water_animation.mp4
#   ./make_avatar.sh eye    assets/eye_rest_animation.mp4
#   ./make_avatar.sh eye    my_clip.mp4  520      # optional max height (px)
#
# It removes the background (checkerboard or solid), centers & stabilises the
# character, detects when the "action" happens (so the message appears then),
# and installs the frames for that slot so the change shows on the next reminder.
set -euo pipefail
cd "$(dirname "$0")"

SLOT="${1:-}"
VIDEO="${2:-}"
MAXH="${3:-460}"
if [ "$SLOT" != "water" ] && [ "$SLOT" != "eye" ]; then
    echo "usage: ./make_avatar.sh <water|eye> <video file> [maxHeight]"; exit 1
fi
if [ -z "$VIDEO" ] || [ ! -f "$VIDEO" ]; then
    echo "video not found: $VIDEO"; echo "usage: ./make_avatar.sh <water|eye> <video file> [maxHeight]"; exit 1
fi

echo "🐍 Checking Python deps (numpy, scipy, pillow)…"
python3 - <<'PY' 2>/dev/null || python3 -m pip install --quiet numpy scipy pillow
import numpy, scipy, PIL
PY

echo "🛠  Building frame extractor…"
mkdir -p tools/bin
swiftc -O -o tools/bin/extract_frames tools/extract_frames.swift \
    -framework AVFoundation -framework AppKit 2>/dev/null

RAW="$(mktemp -d)"
echo "🎞  Extracting frames @15fps…"
tools/bin/extract_frames "$VIDEO" "$RAW" 15

OUT="Resources/avatar_${SLOT}"
echo "✂️  Removing background + stabilising → $OUT …"
python3 tools/key_frames.py "$RAW" "$OUT" "$MAXH"
rm -rf "$RAW"

# Install for the running app (so you can preview without rebuilding).
SUPPORT="$HOME/Library/Application Support/GlowReminder"
mkdir -p "$SUPPORT"
rm -rf "$SUPPORT/frames_${SLOT}"
cp -R "$OUT" "$SUPPORT/frames_${SLOT}"
echo ""
echo "✅ Done. '${SLOT}' avatar installed to: $SUPPORT/frames_${SLOT}"
echo "   Rebuild to bake it into the shareable app:  ./build.sh"
echo "   (Quit & reopen the app, or trigger that reminder, to see it.)"
