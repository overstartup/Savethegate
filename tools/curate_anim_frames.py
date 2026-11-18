"""Curate a clean, scale-stable play loop for each baked enemy animation set.

Why this exists
---------------
The 16-frame sets for stages 1-2 were generated pose-by-pose by an image model.
Two things went wrong that the eye reads as "bad, not clean" motion:

  1. Some frames were drawn at a visibly different size, so the creature
     "pumps" bigger and smaller as the loop plays.
  2. Some poses were emitted more than once (exact pixel duplicates), so the
     loop stalls on a single pose for two or three frames in a row.

This tool does not touch the pixels. It measures every frame, then writes
`game/src/data/anim_spec.js` describing, per set:

  frames  - the frame indices to play, in temporal order (outliers and
            duplicate poses removed),
  fps     - playback rate chosen so the cycle lasts the set's target
            duration at the new frame count,
  fit     - per played frame [k, dy]: a size correction k (to cancel the
            leftover per-frame scale pop) and a vertical correction dy as a
            fraction of the drawn sprite height (to keep the feet planted
            while k is applied about the sprite centre).

The game reads that table in main.js (frame pick + fps) and
render/creatures.js (draw-size correction), so the art files stay untouched.

Run:  python tools/curate_anim_frames.py            # write the spec
      python tools/curate_anim_frames.py --check    # report only
"""
import argparse
import json
import os
import re
import statistics

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
ANIM = os.path.join(ROOT, 'game', 'assets', 'sprites', 'anim')
OUT = os.path.join(ROOT, 'game', 'src', 'data', 'anim_spec.js')
FRAME = re.compile(r'([a-zA-Z]+)_(\d+)\.webp')
ALPHA_MIN = 40

# set -> (target cycle duration in seconds, max frames to keep)
# The sea cast is the reference: a scuttling crab must read faster than a
# pulsing jelly, and the kraken boss must read slower than both.
TUNING = {
    'crab': (0.95, 12),
    'jelly': (1.80, 15),
    'urchin': (1.30, 12),
    'lanternfin': (1.10, 14),
    'pirate': (1.20, 14),
    'turtle': (1.45, 14),
    'kraken': (1.20, 12),
}
DEFAULT_TUNING = (1.20, 14)
# The baked 'urchin' set is a jellyfish duplicate (wrong art, and it reads as
# the slime right next to it), so the urchin is drawn procedurally instead and
# gets no frame spec at all.
SKIP = {'urchin'}

OUTLIER = 0.10        # frames whose art height is off by >10% are dropped
DUP_DIST = 3.0        # pixel distance under which two frames are one pose
STRENGTH = 0.85       # soft scale correction: keep a little of the real squash
K_MIN, K_MAX = 0.90, 1.12
FPS_MIN, FPS_MAX = 6, 14


def body_box(im):
    a = im.getchannel('A').point(lambda v: 255 if v >= ALPHA_MIN else 0)
    return a.getbbox()


def signature(im, height=72):
    """Colour-normalised thumbnail used to compare poses."""
    box = body_box(im)
    if not box:
        return None
    crop = im.crop(box)
    w = max(1, round(crop.width * height / crop.height))
    crop = crop.resize((w, height), Image.LANCZOS)
    pad = 110
    canvas = Image.new('RGBA', (pad, pad), (0, 0, 0, 0))
    canvas.alpha_composite(crop, ((pad - w) // 2, pad - height))
    a = np.asarray(canvas).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3:] / 255.0
    mask = alpha[..., 0] > 0.3
    if mask.any():
        for c in range(3):
            v = rgb[..., c][mask]
            sd = v.std() or 1
            rgb[..., c] = (rgb[..., c] - v.mean()) / sd * 40 + 128
    return rgb * alpha


def pose_distance(a, b):
    if a is None or b is None:
        return 999.0
    return float(np.abs(a - b).mean())


def curate(name, files):
    images = [Image.open(os.path.join(ANIM, f)).convert('RGBA') for f in files]
    boxes = [body_box(im) for im in images]
    heights = [(b[3] - b[1]) if b else 0 for b in boxes]
    med = statistics.median([h for h in heights if h])
    keep = [i for i, h in enumerate(heights) if h and abs(h - med) <= med * OUTLIER]

    sigs = {i: signature(images[i]) for i in keep}
    picked = []
    for i in keep:
        if picked and pose_distance(sigs[i], sigs[picked[-1]]) < DUP_DIST:
            continue
        picked.append(i)

    duration, max_frames = TUNING.get(name, DEFAULT_TUNING)
    if len(picked) > max_frames:
        # keep an even spread instead of a truncated loop
        step = len(picked) / max_frames
        picked = [picked[int(k * step)] for k in range(max_frames)]
    if len(picked) > 2 and pose_distance(sigs[picked[-1]], sigs[picked[0]]) < DUP_DIST:
        picked.pop()

    # per-frame size correction, measured on the visible art box
    kept_h = [heights[i] for i in picked]
    target = statistics.median(kept_h)
    fit = []
    for i in picked:
        h = heights[i]
        k = (target / h) ** STRENGTH if h else 1.0
        k = max(K_MIN, min(K_MAX, k))
        # keep the feet on the ground: the sprite is scaled about its centre,
        # so push it back down by the amount the art bottom moved
        height = images[i].height
        bottom = boxes[i][3]
        dy = (bottom - height / 2) * (k - 1) / height
        fit.append([round(k, 3), round(dy, 4)])

    fps = max(FPS_MIN, min(FPS_MAX, round(len(picked) / duration)))
    return picked, fps, fit, heights, med, len(files)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--check', action='store_true')
    ap.add_argument('--names', default='')
    args = ap.parse_args()
    only = {n.strip() for n in args.names.split(',') if n.strip()}

    sets = {}
    for f in os.listdir(ANIM):
        m = FRAME.fullmatch(f)
        if m:
            sets.setdefault(m.group(1), []).append(f)

    spec = {}
    print(f'{"set":12s} {"n":>3s} {"keep":>4s} {"fps":>4s}  frames / drops')
    for name in sorted(sets):
        if only and name not in only:
            continue
        if name in SKIP:
            print(f'{name:12s} {len(sets[name]):3d}  --  skipped (procedural art)')
            continue
        files = sorted(sets[name], key=lambda f: int(FRAME.fullmatch(f).group(2)))
        picked, fps, fit, heights, med, n = curate(name, files)
        if len(picked) < 2:
            print(f'{name:12s} {n:3d}  --  skipped (too few usable frames)')
            continue
        dropped = [i for i in range(n) if i not in picked]
        print(f'{name:12s} {n:3d} {len(picked):4d} {fps:4d}  {picked}')
        if dropped:
            print(f'{"":12s} {"":3s} {"":4s} {"":4s}  drop {dropped}')
        spec[name] = {'frames': picked, 'fps': fps, 'fit': fit}

    if args.check:
        return

    body = []
    for name in sorted(spec):
        s = spec[name]
        fit = ', '.join(f'[{k}, {dy}]' for k, dy in s['fit'])
        body.append(
            f'  {name}: {{ fps: {s["fps"]}, frames: {s["frames"]}, fit: [{fit}] }},'
        )
    text = (
        '// Generated by tools/curate_anim_frames.py - do not hand edit.\n'
        '// Per animation set: which baked frames to play, in temporal order,\n'
        '// how fast, and the per-frame size correction [scale, dyFraction]\n'
        '// that cancels the leftover scale pop of the generated art.\n'
        'export const ANIM_SPEC = {\n' + '\n'.join(body) + '\n};\n'
    )
    with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(text)
    print(f'\nwrote {os.path.relpath(OUT, ROOT)} ({len(spec)} sets)')


if __name__ == '__main__':
    main()
