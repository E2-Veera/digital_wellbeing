#!/usr/bin/env python3
"""Generates the DMG window background at 1x and 2x. make_dmg.sh combines them
into a HiDPI .tiff so Finder shows it at the right point size, Retina-crisp.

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
    d.rounded_rectangle([6 * S, 6 * S, W - 6 * S, H - 6 * S], radius=14 * S,
                        outline=(51, 199, 102, 60), width=max(1, S))

    def ctext(cx, cy, text, font, fill):
        l, t, r, b = d.textbbox((0, 0), text, font=font)
        d.text((cx - (r - l) / 2, cy - (b - t) / 2), text, font=font, fill=fill)

    ctext(W / 2, 52 * S, "Glow Reminder", mono(30 * S), NEON)
    ctext(W / 2, 92 * S, "drink water · rest your eyes", mono(13 * S), DIM)

    ay = 205 * S                            # arrow between the two icon slots
    x1, x2 = 235 * S, 365 * S
    d.line([(x1, ay), (x2 - 8 * S, ay)], fill=NEON, width=3 * S)
    d.polygon([(x2, ay), (x2 - 16 * S, ay - 10 * S), (x2 - 16 * S, ay + 10 * S)], fill=NEON)

    ctext(W / 2, 340 * S, "drag  Glow Reminder  →  Applications  to install",
          mono(14 * S), DIM)
    return img


render(1).save(os.path.join(RES, "dmg_bg.png"))
render(2).save(os.path.join(RES, "dmg_bg@2x.png"))
print("wrote Resources/dmg_bg.png (600x400) and dmg_bg@2x.png (1200x800)")
