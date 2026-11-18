"""Measure enemy animation-frame consistency.

For every baked set (game/assets/sprites/anim/<name>_<i>.webp) report:
  - frame count and canvas size,
  - content coverage (how much of the canvas the body occupies),
  - brightness / colour flicker: mean per-channel shift from the set median,
  - pose duplication: frames that are pixel-identical after colour matching
    (a set that needs 16 frames but only has 8 unique poses can strobe).

Run:  python tools/audit_anim_frames.py [--frames 16] [--name frostling]
"""
import argparse
import os
import re
from collections import defaultdict

from PIL import Image, ImageChops, ImageStat

ANIM = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'sprites', 'anim')
FRAME = re.compile(r'([a-zA-Z]+)_(\d+)\.webp')
ALPHA_MIN = 40


def body_mask(im):
    return im.getchannel('A').point(lambda v: 255 if v >= ALPHA_MIN else 0)


def stats(im):
    """Mean RGB over the visible body and the fraction of canvas it covers."""
    mask = body_mask(im)
    total = mask.histogram()[255]
    if not total:
        return None
    mean = ImageStat.Stat(im.convert('RGB'), mask=mask).mean
    cover = total / (im.width * im.height)
    return mean, cover


def luminance(mean):
    return 0.2126 * mean[0] + 0.7152 * mean[1] + 0.0722 * mean[2]


def colour_flat(im, size=(64, 64)):
    """Body only, normalised to a common size, on white - comparable by eye."""
    bg = Image.new('RGBA', im.size, (255, 255, 255, 255))
    flat = Image.alpha_composite(bg, im).convert('RGB').resize(size, Image.LANCZOS)
    return flat


def diff(a, b):
    return sum(ImageStat.Stat(ImageChops.difference(a, b)).mean) / 3


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--frames', type=int, default=0, help='only inspect sets with this frame count')
    ap.add_argument('--name', default='', help='only inspect one set')
    args = ap.parse_args()

    sets = defaultdict(list)
    for f in os.listdir(ANIM):
        m = FRAME.fullmatch(f)
        if m:
            sets[m.group(1)].append(f)

    print(f'{"set":14s} {"n":>3s} {"size":>9s} {"cover":>6s} {"dLum":>6s} {"dRGB":>6s} {"dupes":>6s}')
    rows = []
    for name in sorted(sets):
        if args.name and name != args.name:
            continue
        files = sorted(sets[name], key=lambda f: int(FRAME.fullmatch(f).group(2)))
        frames = [Image.open(os.path.join(ANIM, f)).convert('RGBA') for f in files]
        if args.frames and len(frames) != args.frames:
            continue
        st = [stats(im) for im in frames]
        if not any(st):
            continue
        means = [s[0] for s in st if s]
        lum = [luminance(m) for m in means]
        med_l = sorted(lum)[len(lum) // 2]
        d_lum = sum(abs(v - med_l) for v in lum) / len(lum)
        med_rgb = [sorted(m[c] for m in means)[len(means) // 2] for c in range(3)]
        d_rgb = sum(sum(abs(m[c] - med_rgb[c]) for c in range(3)) / 3 for m in means) / len(means)
        cover = sum(s[1] for s in st if s) / len(st)

        # Duplicate poses: compare colour-flattened frames, allowing brightness
        # drift by matching each frame's mean before the diff.
        flats = [colour_flat(im) for im in frames]
        matched = []
        for i, a in enumerate(flats):
            sa = ImageStat.Stat(a).mean
            best, best_i = 1e9, -1
            for j, b in enumerate(flats):
                if j == i:
                    continue
                sb = ImageStat.Stat(b).mean
                b2 = b.point(lambda v, off=sa[0] - sb[0]: max(0, min(255, v + off)))
                d = diff(a, b2)
                if d < best:
                    best, best_i = d, j
            if best < 6:
                matched.append(best_i)
        dupes = len(matched)

        size = f'{frames[0].width}x{frames[0].height}'
        print(f'{name:14s} {len(frames):3d} {size:>9s} {cover:6.0%} {d_lum:6.1f} {d_rgb:6.1f} {dupes:6d}')
        rows.append((name, len(frames), d_lum, d_rgb, dupes))

    flick = [r for r in rows if r[2] > 3]
    if flick:
        print('\nFlicker sets (dLum > 3):')
        for name, n, dl, dr, dp in sorted(flick, key=lambda r: -r[2]):
            print(f'  {name:14s} n={n:2d}  dLum={dl:5.1f}  dRGB={dr:5.1f}  near-dupes={dp}')
    print(f'\nsets={len(rows)}  flickering={len(flick)}')


if __name__ == '__main__':
    main()
