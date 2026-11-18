"""Stop the 16-frame enemy sets from strobing.

The baked sets for stages 1-2 were generated frame by frame by an image model,
so each frame arrived with its own overall brightness / colour cast. On a loop
that reads as a strobe: the creature flashes every other frame even though the
pose barely moves. The 8-frame sets are stable; the 16-frame ones are not.

This pass measures the visible body of every frame (alpha >= 40), takes the
set's median mean and standard deviation per RGB channel, and pulls each frame
towards that median with an affine per-channel correction. Geometry, alpha and
line work are untouched - only the global colour balance moves, so poses and
detail survive.

Run:  python tools/stabilize_anim_frames.py            # fix + report
      python tools/stabilize_anim_frames.py --check     # report only
      python tools/stabilize_anim_frames.py --strength 1 --names frostling,yeti
"""
import argparse
import os
import re
import statistics
from collections import defaultdict

from PIL import Image, ImageStat

ANIM = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'sprites', 'anim')
FRAME = re.compile(r'([a-zA-Z]+)_(\d+)\.webp')
ALPHA_MIN = 40
THRESHOLD = 3.0          # mean luminance shift above this counts as flicker
SCALE_MIN, SCALE_MAX = 0.80, 1.25   # never over-correct a single channel
QUALITY = 90


def body_mask(im):
    return im.getchannel('A').point(lambda v: 255 if v >= ALPHA_MIN else 0)


def body_stats(im):
    mask = body_mask(im)
    if not mask.histogram()[255]:
        return None
    st = ImageStat.Stat(im.convert('RGB'), mask=mask)
    return st.mean, st.stddev


def luminance(mean):
    return 0.2126 * mean[0] + 0.7152 * mean[1] + 0.0722 * mean[2]


def flicker(means):
    lum = [luminance(m) for m in means]
    med = statistics.median(lum)
    return sum(abs(v - med) for v in lum) / len(lum)


def stabilize(im, means, stds):
    """Affine per-channel correction of one frame towards the set medians."""
    r, g, b, a = im.split()
    out = []
    for c, band in enumerate((r, g, b)):
        mean_c, std_c = means[c], stds[c]
        target_mean, target_std = TARGET_MEAN[c], TARGET_STD[c]
        k = 1.0 if std_c < 1e-3 else target_std / std_c
        k = 1.0 + (max(SCALE_MIN, min(SCALE_MAX, k)) - 1.0) * STRENGTH
        m = mean_c + (target_mean - mean_c) * STRENGTH
        table = [max(0, min(255, round((v - mean_c) * k + m))) for v in range(256)]
        out.append(band.point(table))
    return Image.merge('RGBA', (out[0], out[1], out[2], a))


def main():
    global TARGET_MEAN, TARGET_STD, STRENGTH
    ap = argparse.ArgumentParser()
    ap.add_argument('--check', action='store_true', help='measure only, do not write')
    ap.add_argument('--strength', type=float, default=0.9)
    ap.add_argument('--names', default='', help='comma separated set names')
    args = ap.parse_args()
    STRENGTH = args.strength
    only = {n.strip() for n in args.names.split(',') if n.strip()}

    sets = defaultdict(list)
    for f in os.listdir(ANIM):
        m = FRAME.fullmatch(f)
        if m:
            sets[m.group(1)].append(f)

    print(f'{"set":14s} {"n":>3s} {"before":>7s} {"after":>7s}  action')
    changed = 0
    for name in sorted(sets):
        if only and name not in only:
            continue
        if len(sets[name]) != 16:
            continue
        files = sorted(sets[name], key=lambda f: int(FRAME.fullmatch(f).group(2)))
        frames = [Image.open(os.path.join(ANIM, f)).convert('RGBA') for f in files]
        stats = [body_stats(im) for im in frames]
        if not all(stats):
            continue
        means = [s[0] for s in stats]
        stds = [s[1] for s in stats]
        before = flicker(means)
        if before < THRESHOLD:
            continue
        TARGET_MEAN = [statistics.median(m[c] for m in means) for c in range(3)]
        TARGET_STD = [statistics.median(s[c] for s in stds) for c in range(3)]

        if args.check:
            print(f'{name:14s} {len(frames):3d} {before:7.1f} {"-":>7s}  would fix')
            continue

        fixed = [stabilize(im, means[i], stds[i]) for i, im in enumerate(frames)]
        after = flicker([body_stats(im)[0] for im in fixed])
        for f, im in zip(files, fixed):
            im.save(os.path.join(ANIM, f), quality=QUALITY, method=6)
        print(f'{name:14s} {len(frames):3d} {before:7.1f} {after:7.1f}  saved')
        changed += 1

    if not args.check:
        print(f'\nstabilised {changed} sets')


if __name__ == '__main__':
    main()
