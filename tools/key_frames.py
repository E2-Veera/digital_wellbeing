#!/usr/bin/env python3
"""
Turns opaque frames (with a baked-in transparency checkerboard OR a solid-color
background) into clean transparent PNGs, PRESERVING the character's real motion
(e.g. walking in from the right, then drinking) — no per-frame recentering.

Pipeline:
  1. Background removal — "background-like" = light + low-saturation checkerboard /
     white; keep only the border-connected region; keep the largest blob (the
     character). Light/white parts INSIDE the character are preserved.
  2. Pick a FIXED viewport around the character's settled (standing) position,
     wide enough to reveal the walk-in from the right. Because the viewport is the
     same for every frame, the character's true movement is preserved.
  3. Trim only the dead lead-in where the character is entirely outside the
     viewport (still off to the right) and the clipped tail/head frames.
  4. Defringe (no halo) + feather (soft edges), crop to the viewport, downscale.

Usage: key_frames.py <rawDir> <outDir> [maxHeight=460]
"""
import sys, os, glob
import numpy as np
from PIL import Image
from scipy import ndimage

raw_dir, out_dir = sys.argv[1], sys.argv[2]
MAX_H = int(sys.argv[3]) if len(sys.argv) > 3 else 460
os.makedirs(out_dir, exist_ok=True)
for old in glob.glob(os.path.join(out_dir, "frame_*.png")):
    os.remove(old)

files = sorted(glob.glob(os.path.join(raw_dir, "raw_*.png")))
if not files:
    print("no raw frames found"); sys.exit(1)


def foreground(rgb):
    r, g, b = rgb[..., 0].astype(int), rgb[..., 1].astype(int), rgb[..., 2].astype(int)
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    bg_like = (mx >= 170) & ((mx - mn) <= 30)     # background (grey/white, low-sat)
    lbl, n = ndimage.label(bg_like)

    bg = np.zeros_like(bg_like)
    if n:
        border_ids = set(np.concatenate(
            [lbl[0, :], lbl[-1, :], lbl[:, 0], lbl[:, -1]]).tolist()) - {0}
        # the real background's brightness, sampled from the border regions
        border_mask = np.isin(lbl, list(border_ids)) if border_ids else np.zeros_like(bg_like)
        bg_median = float(np.median(mx[border_mask])) if border_mask.any() else 210.0
        for L in range(1, n + 1):
            comp = lbl == L
            if L in border_ids:
                bg |= comp
                continue
            size = int(comp.sum())
            if size < 60:
                continue
            mxc = mx[comp]
            grey = float(np.count_nonzero((mxc >= 170) & (mxc <= 225))) / size
            white = float(np.count_nonzero(mxc >= 242)) / size
            med = float(np.median(mxc))
            # An ENCLOSED region (e.g. between the legs) is background if it is a
            # classic grey+white checkerboard, OR a grey area matching the real
            # background's brightness. Bright/white interior objects (a logo, the
            # water tumbler) are white-dominant and are KEPT.
            is_bg = (grey > 0.25 and white > 0.25) or \
                    (white < 0.4 and abs(med - bg_median) <= 22)
            if is_bg:
                bg |= comp

    fg = ~bg
    fg = ndimage.binary_closing(fg, iterations=1)
    fg = ndimage.binary_opening(fg, iterations=1)
    lbl2, n2 = ndimage.label(fg)
    if n2 > 1:
        sizes = np.bincount(lbl2.ravel()); sizes[0] = 0
        fg = lbl2 == sizes.argmax()
    fg = ndimage.binary_fill_holes(fg)
    # `closing`/`fill_holes` can re-seal the background between the legs into the
    # silhouette — carve out ALL detected background (border + enclosed) so it
    # stays transparent. Genuine interior objects aren't in `bg`, so they stay.
    fg &= ~bg
    return fg


# ---- pass 1: geometry ----
geom = []   # idx, x0,x1,y0,y1, cx
for i, f in enumerate(files):
    rgb = np.asarray(Image.open(f).convert("RGB"))
    H, W = rgb.shape[:2]
    fg = foreground(rgb)
    ys, xs = np.where(fg)
    if not len(xs):
        continue
    geom.append((i, int(xs.min()), int(xs.max()), int(ys.min()),
                 int(ys.max()), float(xs.mean())))

# settled (standing) stats from the last 45% of frames
tail = geom[int(len(geom) * 0.55):] or geom
settled_cx = float(np.median([g[5] for g in tail]))
ground = int(np.max([g[4] for g in tail]))              # feet line
stand_w = int(np.median([g[2] - g[1] for g in tail]))   # standing width
char_h = int(np.max([g[4] - g[3] for g in geom]))       # tallest pose

# ---- fixed viewport centred on the standing position ----
pad = 18
view_w = int(round(stand_w * 2.0))          # room to reveal the walk-in
view_h = int(char_h + 2 * pad)
vx0 = int(round(settled_cx - view_w / 2))
vy0 = int(ground + pad - view_h)            # feet ~pad above bottom
vx1, vy1 = vx0 + view_w, vy0 + view_h

# keep frames where the character overlaps the viewport (drops dead lead-in)
kept = [g for g in geom if g[1] <= vx1 and g[2] >= vx0]
if not kept:
    kept = geom
print(f"kept {len(kept)}/{len(files)} frames  "
      f"viewport {view_w}x{view_h} @ ({vx0},{vy0})  settled_cx={settled_cx:.0f}")

scale = min(1.0, MAX_H / view_h)
final_w, final_h = max(1, round(view_w * scale)), max(1, round(view_h * scale))

# ---- pass 2: render (and score the chin band to find the drink) ----
tol = 0.05 * W
arrival = next((i for i, g in enumerate(kept)
                if abs(g[5] - settled_cx) <= tol), 0)
drink_score = []
for out_i, g in enumerate(kept):
    idx = g[0]
    rgb = np.asarray(Image.open(files[idx]).convert("RGB"))
    fg = foreground(rgb)
    # cup-side chin band (empty while walking, fills when the cup is raised to
    # the mouth) — a clean "is drinking" signal.
    x0, x1, y0, y1 = g[1], g[2], g[3], g[4]
    bh, bw = y1 - y0, x1 - x0
    band = fg[int(y0 + 0.15 * bh):int(y0 + 0.42 * bh),
              x0:int(x0 + 0.42 * bw)]
    drink_score.append(int(band.sum()))
    alpha = (fg * 255).astype(np.uint8)
    ind = ndimage.distance_transform_edt(~fg, return_distances=False,
                                         return_indices=True)
    filled = rgb[tuple(ind)]
    af = np.clip(ndimage.gaussian_filter(alpha.astype(np.float32), sigma=0.8),
                 0, 255).astype(np.uint8)
    frame = Image.fromarray(np.dstack([filled, af]), "RGBA")

    canvas = Image.new("RGBA", (view_w, view_h), (0, 0, 0, 0))
    canvas.alpha_composite(frame, (-vx0, -vy0))   # same window every frame
    if scale < 1.0:
        canvas = canvas.resize((final_w, final_h), Image.LANCZOS)
    canvas.save(os.path.join(out_dir, f"frame_{out_i:04d}.png"))

with open(os.path.join(out_dir, "fps.txt"), "w") as fh:
    fh.write("15")

# reveal frame = onset of drinking (cup reaches mouth). The app fades the
# message card in here instead of at the very start (during the walk-in).
peak = max(drink_score) if drink_score else 0
# baseline = typical band fill during the walk-in (before arrival)
walk = drink_score[:arrival] if arrival > 3 else drink_score
baseline = float(np.median(walk)) if walk else 0.0
reveal_idx = arrival
# only treat it as a "drink" reveal if the band clearly spikes (a real action);
# otherwise (e.g. an eye-rest clip) reveal at arrival.
if peak > max(1.0, 2.2 * baseline):
    reveal_idx = next((i for i in range(arrival, len(drink_score))
                       if drink_score[i] >= 0.5 * peak), arrival)
with open(os.path.join(out_dir, "reveal.txt"), "w") as fh:
    fh.write(str(reveal_idx))
print(f"wrote {len(kept)} frames  {final_w}x{final_h} -> {out_dir}  "
      f"arrival@{arrival}  reveal(drink)@frame {reveal_idx} (~{reveal_idx/15:.1f}s)")
