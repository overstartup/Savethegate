"""Measure the baked sea frames for the defects that read as "old / not clean":
edge halo, off-centre drift, size jitter and colour banding.

Usage: python tools/inspect_anim_frames.py [names...]
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ANIM = os.path.join(ROOT, "game", "assets", "sprites", "anim")

NAMES = sys.argv[1:] or ["crab", "jelly", "pirate", "turtle", "kraken", "lanternfin", "urchin"]


def load(name, i):
    p = os.path.join(ANIM, f"{name}_{i}.webp")
    if not os.path.exists(p):
        return None
    return Image.open(p).convert("RGBA")


for name in NAMES:
    frames = [(i, load(name, i)) for i in range(16)]
    frames = [(i, im) for i, im in frames if im is not None]
    if not frames:
        print(f"{name}: no frames")
        continue
    w, h = frames[0][1].size
    report = {
        "size": f"{w}x{h}",
        "frames": [i for i, _ in frames],
        "bbox": [],
        "opaque_px": [],
        "edge_alpha_low": [],
        "edge_alpha_high": [],
    }
    for i, im in frames:
        a = np.array(im)[:, :, :4]
        alpha = a[:, :, 3]
        mask = alpha > 8
        if not mask.any():
            report["bbox"].append(None)
            continue
        ys, xs = np.nonzero(mask)
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
        report["bbox"].append((int(x0), int(y0), int(x1 - x0 + 1), int(y1 - y0 + 1)))
        report["opaque_px"].append(int((alpha > 200).sum()))
        # edge pixels = inside the silhouette but adjacent to transparency
        er = mask & ~np.roll(mask, 1, 0)
        er |= mask & ~np.roll(mask, -1, 0)
        er |= mask & ~np.roll(mask, 1, 1)
        er |= mask & ~np.roll(mask, -1, 1)
        edge = alpha[er]
        if edge.size:
            report["edge_alpha_low"].append(float(np.percentile(edge, 10)))
            report["edge_alpha_high"].append(float(np.percentile(edge, 90)))

    bb = [b for b in report["bbox"] if b]
    hs = [b[3] for b in bb]
    ws = [b[2] for b in bb]
    cxs = [b[0] + b[2] / 2 for b in bb]
    cys = [b[1] + b[3] / 2 for b in bb]
    print(f"\n=== {name}  {report['size']}  {len(frames)} frames")
    print(f"  height {min(hs)}..{max(hs)} (spread {(max(hs)-min(hs))/max(hs)*100:.1f}%)")
    print(f"  width  {min(ws)}..{max(ws)} (spread {(max(ws)-min(ws))/max(ws)*100:.1f}%)")
    print(f"  centre x {min(cxs):.0f}..{max(cxs):.0f}  y {min(cys):.0f}..{max(cys):.0f}")
    if report["edge_alpha_low"]:
        lo = min(report["edge_alpha_low"])
        hi = max(report["edge_alpha_high"])
        print(f"  edge alpha p10 min {lo:.0f} / p90 max {hi:.0f}  (255 = hard clean edge)")
    print("  per frame:", " ".join(f"{i}:{b[3]}" for (i, _), b in zip(frames, report["bbox"]) if b))
