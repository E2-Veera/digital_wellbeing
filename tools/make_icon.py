#!/usr/bin/env python3
"""
Builds the two icons the app needs from assets/app_icon.png (black line art):
  • Resources/menubar_icon.png  — the black symbol, trimmed & padded. Loaded as a
    *template* image so macOS renders it WHITE on the dark menu bar.
  • Resources/AppIcon.icns      — the black symbol on a white rounded tile, the
    Finder/Dock app icon.
"""
import os, subprocess, tempfile
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "app_icon.png")            # black — app/dock tile
SRC_LIGHT = os.path.join(ROOT, "assets", "app_icon_light.png")  # white — menu bar
RES = os.path.join(ROOT, "Resources")
os.makedirs(RES, exist_ok=True)

src = Image.open(SRC).convert("RGBA")
bbox = src.getbbox()
art = src.crop(bbox) if bbox else src

# menu-bar art: prefer the white version (shown non-template so it stays bright)
if os.path.exists(SRC_LIGHT):
    _l = Image.open(SRC_LIGHT).convert("RGBA")
    _b = _l.getbbox()
    art_menu = _l.crop(_b) if _b else _l
else:
    art_menu = art


def fit(img, box, frac):
    """Return img scaled to occupy `frac` of a box-sized square, centered."""
    target = int(box * frac)
    w, h = img.size
    s = min(target / w, target / h)
    img2 = img.resize((max(1, round(w * s)), max(1, round(h * s))), Image.LANCZOS)
    canvas = Image.new("RGBA", (box, box), (0, 0, 0, 0))
    canvas.alpha_composite(img2, ((box - img2.width) // 2, (box - img2.height) // 2))
    return canvas


# --- menu bar icon: white art, padded square, transparent bg (non-template) ---
mb = fit(art_menu, 72, 0.90)
mb.save(os.path.join(RES, "menubar_icon.png"))
print("wrote Resources/menubar_icon.png (from light art)")

# --- app icon master: black symbol on white rounded tile ---
def rounded_tile(size):
    tile = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mask = Image.new("L", (size, size), 0)
    from PIL import ImageDraw
    d = ImageDraw.Draw(mask)
    r = int(size * 0.225)                      # squircle-ish corner radius
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=r, fill=255)
    white = Image.new("RGBA", (size, size), (255, 255, 255, 255))
    tile.paste(white, (0, 0), mask)
    sym = fit(art, size, 0.60)                 # black symbol centered
    tile.alpha_composite(sym)
    # re-apply mask so the symbol never spills past the rounded corners
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(tile, (0, 0), mask)
    return out


master = rounded_tile(1024)

with tempfile.TemporaryDirectory() as tmp:
    iconset = os.path.join(tmp, "AppIcon.iconset")
    os.makedirs(iconset)
    specs = [(16, ""), (16, "@2x"), (32, ""), (32, "@2x"),
             (128, ""), (128, "@2x"), (256, ""), (256, "@2x"),
             (512, ""), (512, "@2x")]
    for base, suffix in specs:
        px = base * (2 if suffix else 1)
        master.resize((px, px), Image.LANCZOS).save(
            os.path.join(iconset, f"icon_{base}x{base}{suffix}.png"))
    out = os.path.join(RES, "AppIcon.icns")
    subprocess.run(["iconutil", "-c", "icns", iconset, "-o", out], check=True)
    print("wrote Resources/AppIcon.icns")
