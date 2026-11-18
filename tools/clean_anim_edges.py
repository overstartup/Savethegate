"""Clean the baked enemy frames so the silhouettes read crisp instead of foggy.

The AI frames were exported with a wide feathered alpha ramp (4-6% of pixels sit
at alpha 1-10) whose colour is washed-out grey, not the sprite's own colour. At
the ~96px gameplay size that ramp turns into a pale haze ring around every
enemy - the "dirty / old" look.

What this does per frame:
  1. cull the invisible haze (alpha < LOW -> 0) and stretch the remaining ramp
     (LOW..HIGH -> 0..255), so the edge is a 1-2px antialiased line;
  2. bleed the nearest solid colour into the edge band, so no grey fringe is
     left on a dark background;
  3. re-save lossless WebP (lossy re-encoding would soften alpha again).

Usage:
  python tools/clean_anim_edges.py                 # sea cast (stage 1)
  python tools/clean_anim_edges.py crab jelly      # pick sets
  python tools/clean_anim_edges.py --all           # every baked set
  python tools/clean_anim_edges.py --dry-run       # report only
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ANIM = os.path.join(ROOT, "game", "assets", "sprites", "anim")
BACKUP = os.path.join(ROOT, "art_backup", "anim_edges_raw")

SEA = ["crab", "jelly", "lanternfin", "pirate", "turtle", "kraken"]

LOW = 36      # alpha at or below this is invisible haze -> 0
HIGH = 208    # alpha at or above this is solid -> 255
BLEED_PASSES = 6


def cleaner_alpha(a):
    a = a.astype(np.float32)
    out = (a - LOW) * 255.0 / (HIGH - LOW)
    return np.clip(out, 0, 255).astype(np.uint8)


def bleed_colour(rgb, alpha):
    """Copy the nearest solid colour into the semi-transparent edge band."""
    solid = alpha >= 254
    if not solid.any():
        return rgb
    colour = rgb.astype(np.float32).copy()
    known = solid.copy()
    for _ in range(BLEED_PASSES):
        # average the known neighbours one step outward
        acc = np.zeros_like(colour)
        cnt = np.zeros(known.shape, np.float32)
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)):
            k = np.roll(known, (dy, dx), axis=(0, 1))
            c = np.roll(colour, (dy, dx), axis=(0, 1))
            acc += c * k[:, :, None]
            cnt += k
        grow = (~known) & (alpha > 0) & (cnt > 0)
        colour[grow] = (acc[grow] / cnt[grow][:, None])
        known |= grow
        if known.all():
            break
    return np.clip(colour, 0, 255).astype(np.uint8)


def clean_frame(path, dry_run=False):
    im = Image.open(path).convert("RGBA")
    a = np.array(im)
    rgb, alpha = a[:, :, :3], a[:, :, 3]
    new_alpha = cleaner_alpha(alpha)
    new_rgb = bleed_colour(rgb, new_alpha)
    out = np.dstack([new_rgb, new_alpha])
    stats = {
        "before_soft": int(((alpha > 0) & (alpha < 128)).sum()),
        "after_soft": int(((new_alpha > 0) & (new_alpha < 128)).sum()),
        "culled": int(((alpha > 0) & (new_alpha == 0)).sum()),
        "px": int(alpha.size),
    }
    if not dry_run:
        os.makedirs(BACKUP, exist_ok=True)
        bak = os.path.join(BACKUP, os.path.basename(path))
        if not os.path.exists(bak):
            Image.fromarray(a).save(bak)
        Image.fromarray(out).save(path, "WEBP", lossless=True, method=6)
    return stats


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    dry = "--dry-run" in sys.argv
    if "--all" in sys.argv:
        names = sorted({f.split("_")[0] for f in os.listdir(ANIM) if f.endswith(".webp")})
    else:
        names = args or SEA

    total = {"before_soft": 0, "after_soft": 0, "culled": 0, "px": 0}
    for name in names:
        files = sorted(
            (f for f in os.listdir(ANIM) if f.startswith(name + "_") and f.endswith(".webp")),
            key=lambda f: int(f.rsplit("_", 1)[1].split(".")[0]),
        )
        agg = {"before_soft": 0, "after_soft": 0, "culled": 0, "px": 0}
        for f in files:
            s = clean_frame(os.path.join(ANIM, f), dry)
            for k in agg:
                agg[k] += s[k]
        for k in total:
            total[k] += agg[k]
        pct = agg["culled"] / max(agg["px"], 1) * 100
        print(f"{name:11s} {len(files):2d} frames  haze culled {pct:5.2f}% of pixels"
              f"  soft band {agg['before_soft']} -> {agg['after_soft']} px")
    pct = total["culled"] / max(total["px"], 1) * 100
    print(f"{'ALL':11s} haze culled {pct:5.2f}%  soft band {total['before_soft']} -> {total['after_soft']}")
    if dry:
        print("(dry run - nothing written)")


if __name__ == "__main__":
    main()
