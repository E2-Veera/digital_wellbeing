#!/usr/bin/env python3
"""
Generates a cute animated placeholder avatar (a blinking water-drop character)
as Resources/avatar.gif. This is just a stand-in so the app works out of the box.
Replace it with your own animated GIF via the app's "Change Avatar…" menu.
"""
import math
import os
from PIL import Image, ImageDraw

W = H = 240
FRAMES = 24
OUT = os.path.join(os.path.dirname(__file__), "Resources", "avatar.gif")

BODY = (86, 170, 235, 255)      # water blue
BODY_DK = (58, 138, 205, 255)   # shading
SHINE = (255, 255, 255, 180)
EYE = (40, 55, 75, 255)
CHEEK = (255, 150, 160, 120)
MOUTH = (40, 55, 75, 255)


def frame(i):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    t = i / FRAMES
    bob = math.sin(t * 2 * math.pi) * 7          # gentle up/down bob
    cy = H * 0.55 + bob

    # ---- droplet body (rounded bottom, pointy top) ----
    r = 70
    top_y = cy - r * 1.7
    # body circle
    d.ellipse([W/2 - r, cy - r, W/2 + r, cy + r], fill=BODY)
    # pointed top: triangle blended into circle
    d.polygon([(W/2, top_y), (W/2 - r*0.78, cy - r*0.15),
               (W/2 + r*0.78, cy - r*0.15)], fill=BODY)
    # subtle bottom shading
    d.ellipse([W/2 - r, cy + r*0.35, W/2 + r, cy + r], fill=BODY_DK)
    d.ellipse([W/2 - r, cy - r, W/2 + r, cy + r*0.9],
              outline=None, fill=None)
    # shine highlight
    d.ellipse([W/2 - r*0.55, cy - r*0.5, W/2 - r*0.05, cy], fill=SHINE)

    # ---- face ----
    eye_y = cy - 6
    eye_dx = 24
    # blink on a couple frames of the loop
    blink = (i % FRAMES) in (10, 11)
    if blink:
        for sx in (-1, 1):
            ex = W/2 + sx * eye_dx
            d.line([(ex - 10, eye_y), (ex + 10, eye_y)], fill=EYE, width=5)
    else:
        for sx in (-1, 1):
            ex = W/2 + sx * eye_dx
            d.ellipse([ex - 9, eye_y - 12, ex + 9, eye_y + 12], fill=EYE)
            d.ellipse([ex - 2, eye_y - 9, ex + 6, eye_y - 1], fill=(255, 255, 255, 255))

    # cheeks
    for sx in (-1, 1):
        cx = W/2 + sx * (eye_dx + 20)
        d.ellipse([cx - 11, eye_y + 12, cx + 11, eye_y + 28], fill=CHEEK)

    # smile
    d.arc([W/2 - 20, eye_y + 8, W/2 + 20, eye_y + 40], start=15, end=165,
          fill=MOUTH, width=5)

    return img


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    frames = [frame(i) for i in range(FRAMES)]
    frames[0].save(
        OUT, save_all=True, append_images=frames[1:],
        duration=70, loop=0, disposal=2, transparency=0,
    )
    print("wrote", OUT)


if __name__ == "__main__":
    main()
