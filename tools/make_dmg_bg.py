#!/usr/bin/env python3
"""Generates the DMG window background at 1x and 2x. make_dmg.sh combines them
into a HiDPI .tiff so Finder shows it at the right point size, Retina-crisp.

The real Applications-folder icon (extracted to Resources/_apps_icon.png by
make_dmg.sh) is baked into the right slot so it's always visible — Finder can
render a symlink's live icon as blank. The functional symlink still sits on top
for dragging. The app icon on the LEFT is left to render live (you drag it).

Layout is in POINTS (600x400 window):
  app icon centre (150,205) · Applications centre (450,205) · arrow between them.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "Resources")
os.makedirs(RES, exist_ok=True)

NEON = (51, 199, 102, 255)
DIM = (150, 158, 168, 255)
BG_TOP = (13, 16, 22)
BG_BOT = (9, 11, 15)

_apps_path = os.path.join(RES, "_apps_icon.png")
APPS = Image.open(_apps_path).convert("RGBA") if os.path.exists(_apps_path) else None


def mono(sz):
    for p in ["/System/Library/Fonts/SFNSMono.ttf", "/System/Library/Fonts/Menlo.ttc",
              "/System/Library/Fonts/Monaco.ttf"]:
        try:
            return ImageFont.truetype(p, sz)
        except Exception:
            pass
    return ImageFont.load_default()


def render(S):
    W, H = 600 * S, 400 * S
    img = Image.new("RGBA", (W, H), BG_TOP + (255,))
    d = ImageDraw.Draw(img)
    for y in range(H):                      # vertical gradient
        t = y / H
        c = tuple(int(BG_TOP[i] * (1 - t) + BG_BOT[i] * t) for i in range(3))
        d.line([(0, y), (W, y)], fill=c + (255,))

    def ctext(cx, cy, text, font, fill):
        l, t, r, b = d.textbbox((0, 0), text, font=font)
        d.text((cx - (r - l) / 2, cy - (b - t) / 2), text, font=font, fill=fill)

    ctext(W / 2, 52 * S, "Glow Reminder", mono(30 * S), NEON)
    ctext(W / 2, 92 * S, "drink water · rest your eyes", mono(13 * S), DIM)
    ctext(W / 2, 126 * S, "drag  Glow Reminder  →  Applications  to install",
          mono(14 * S), DIM)

    ay = 235 * S                            # arrow between the two icon slots
    x1, x2 = 235 * S, 365 * S
    d.line([(x1, ay), (x2 - 8 * S, ay)], fill=NEON, width=3 * S)
    d.polygon([(x2, ay), (x2 - 16 * S, ay - 10 * S), (x2 - 16 * S, ay + 10 * S)], fill=NEON)

    # baked Applications folder icon at the right slot (128pt centred on 450,235)
    if APPS is not None:
        sz = 128 * S
        ic = APPS.resize((sz, sz), Image.LANCZOS)
        img.alpha_composite(ic, (450 * S - sz // 2, 235 * S - sz // 2))

    return img


render(1).save(os.path.join(RES, "dmg_bg.png"))
render(2).save(os.path.join(RES, "dmg_bg@2x.png"))
print("wrote Resources/dmg_bg.png (600x400) and dmg_bg@2x.png (1200x800)"
      + ("  [with Applications icon]" if APPS is not None else ""))
