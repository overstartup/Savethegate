"""Make themed enemy sets by recolouring the painted ones.

Each set lists its source, the source frames and colour rules. A rule is
(hue from, hue to, new hue, saturation x, brightness x) in degrees; the first
rule that covers a pixel's hue wins, 'grey' covers near-grey pixels.
Writes game/assets/sprites/anim/<name>_<i>.webp, i = 0,1,2... It only reads the
source sets, so it is safe to run again.

Usage: python tools/walk_frames.py, then python tools/recolor_enemies.py
"""
import io
import os
import time

import numpy as np
from PIL import Image
from scipy import ndimage

A = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "game", "assets", "sprites", "anim")
ALL8 = range(8)
BAKED = range(20, 32)  # walk frames made by tools/walk_frames.py


def all_to(h, s=1.0, v=1.0, grey=None):
    rules = [(0, 360, h, s, v)]
    return rules, grey


SETS = {
    # Crystallized Forest
    "mushling": ("slime", ALL8, ([], None)),
    "moth": ("imp", BAKED, ([], None)),
    "treant": ("skeleton", BAKED, ([], None)),
    "crystalgolem": ("troll", BAKED, ([], None)),
    "eldertreant": ("ogreBoss", BAKED, all_to(160, 0.95, 1.15)),
    # Draconic Peaks
    "kobold": ("goblin", BAKED, all_to(16, 1.15, 1.15)),
    "magma": ("slime", ALL8, all_to(24, 1.6, 1.05)),
    "firebat": ("imp", BAKED, all_to(8, 1.5, 1.1)),
    "emberknight": ("skeleton", BAKED, ([(120, 220, 22, 1.7, 1.15)], (14, 0.35, 0.95))),
    "drake": ("scorpion", BAKED, ([(60, 200, 40, 1.0, 1.2), (0, 60, 14, 1.3, 1.35)], None)),
    "dragon": ("ogreBoss", BAKED, all_to(12, 1.15, 1.2)),
    # Abyssal Forest
    "gloomling": ("goblin", BAKED, all_to(318, 0.85, 1.3)),
    "wisp": ("slime", ALL8, all_to(272, 1.0, 1.0)),
    "raven": ("vulture", BAKED, ([(0, 360, 205, 0.9, 1.3)], None)),
    "witch": ("wraith", BAKED, all_to(285, 0.95, 1.15)),
    "bramble": ("troll", BAKED, ([(200, 340, 165, 1.0, 1.1), (0, 200, 278, 1.1, 1.0)], (278, 0.4, 1.0))),
    "shadowstag": ("ogreBoss", BAKED, ([], None)),
    # Crown of the Mountain King
    "ram": ("frostling", BAKED, ([(100, 260, 34, 0.95, 1.05)], None)),
    "boulder": ("snowblob", range(0, 16, 2), ([(100, 260, 34, 0.35, 0.85)], None)),
    "pebble": ("snowblob", range(0, 16, 2), ([(100, 260, 210, 0.3, 0.95)], None)),
    "eagle": ("vulture", BAKED, ([(0, 360, 38, 1.05, 1.2)], None)),
    "guard": ("skeleton", BAKED, ([(120, 220, 42, 1.5, 1.1)], (215, 0.25, 1.1))),
    "ogre": ("troll", BAKED, ([(200, 340, 40, 1.4, 1.15), (0, 200, 24, 0.45, 1.05)], None)),
    "mountainking": ("frostgiant", BAKED, ([(150, 192, 42, 0.95, 1.1), (192, 260, 222, 0.75, 1.0)], None)),
    # Gilded Aviary
    "finch": ("imp", BAKED, all_to(44, 1.35, 1.1)),
    "egg": ("slime", ALL8, all_to(42, 1.25, 1.05)),
    "chick": ("slime", ALL8, all_to(42, 1.25, 1.05)),
    "toucan": ("vulture", BAKED, ([(0, 28, 190, 1.0, 1.15), (28, 360, 30, 1.1, 1.25)], None)),
    "owl": ("wraith", BAKED, all_to(36, 0.85, 1.1)),
    "griffin": ("sphinx", BAKED, ([(150, 260, 5, 0.9, 0.95), (0, 150, 30, 0.75, 0.9)], None)),
    "phoenix": ("vulture", BAKED, ([(0, 360, 20, 1.5, 1.75)], None)),
    # Aetherial Gardens
    "starsprite": ("goblin", BAKED, all_to(228, 0.8, 1.25)),
    "bloom": ("jelly", range(0, 16, 2), ([(150, 235, 45, 0.75, 1.0), (235, 340, 262, 1.0, 1.0)], None)),
    "comet": ("icebat", BAKED, all_to(240, 0.75, 1.0)),
    "astral": ("skeleton", BAKED, ([(120, 220, 48, 1.2, 1.2)], (235, 0.55, 1.1))),
    "moongolem": ("troll", BAKED, ([(200, 340, 48, 1.1, 1.2), (0, 200, 228, 0.9, 1.15)], None)),
    "seraph": ("sphinx", BAKED, ([(150, 260, 255, 0.85, 1.15), (0, 150, 228, 0.35, 1.1)], None)),
    # Spectral Jungle
    "shroomkin": ("frostling", BAKED, ([(100, 260, 285, 1.1, 1.0)], None)),
    "sporeling": ("snowblob", range(0, 16, 2), ([(100, 260, 290, 0.95, 0.95)], None)),
    "glowmoth": ("icebat", BAKED, all_to(312, 0.8, 1.0)),
    "tiki": ("mummy", BAKED, ([(100, 220, 170, 1.2, 1.2), (0, 100, 275, 0.75, 1.05)], None)),
    "shroomgiant": ("turtle", BAKED, ([(70, 220, 275, 0.95, 1.1), (0, 70, 172, 0.9, 1.15)], None)),
    # The Deepwood
    "boar": ("goblin", BAKED, all_to(82, 0.85, 1.05)),
    "puff": ("slime", ALL8, all_to(95, 1.15, 0.9)),
    "spore": ("slime", ALL8, all_to(62, 1.3, 0.95)),
    "dragonfly": ("imp", BAKED, all_to(110, 0.95, 1.1)),
    "bonecrawler": ("skeleton", BAKED, ([(120, 220, 95, 1.3, 1.1)], (48, 0.3, 1.2))),
    "mossbear": ("yeti", BAKED, ([(150, 260, 100, 0.95, 0.85)], None)),
}


# dark art on a dark stage: below 1 lifts the dark tones, black lines stay dark
LIFT = {"drake": 0.62, "emberknight": 0.75, "raven": 0.6, "gloomling": 0.75, "bramble": 0.75, "shadowstag": 0.7}


def recolor(im, rules, grey, lift=1.0):
    a = np.asarray(im.convert("RGBA")).copy()
    hsv = np.asarray(Image.fromarray(a[..., :3]).convert("HSV")).astype(float)
    h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
    H, SS, V = h.copy(), s.copy(), v.copy()
    todo = np.ones(h.shape, bool)
    if grey:
        m = s < 0.22
        H[m], SS[m], V[m] = grey[0], np.maximum(s[m], grey[1] * v[m]), v[m] * grey[2]
        todo &= ~m
    for lo, hi, nh, sx, vx in rules:
        m = todo & (h >= lo) & (h <= hi)
        # keep a little of the old hue variation, so it does not look one-colour
        mid = np.median(h[m & (a[..., 3] > 128)]) if (m & (a[..., 3] > 128)).any() else nh
        d = np.clip((h[m] - mid + 180) % 360 - 180, -45, 45) * 0.45
        H[m], SS[m], V[m] = (nh + d) % 360, s[m] * sx, v[m] * vx
        todo &= ~m
    V = np.clip(V, 0, 1) ** lift
    out = np.stack([H * 255 / 360, np.clip(SS, 0, 1) * 255, np.clip(V, 0, 1) * 255], -1).astype(np.uint8)
    a[..., :3] = np.asarray(Image.fromarray(out, "HSV").convert("RGB"))
    return Image.fromarray(a)


def drop_debris(im):
    """Remove specks that float free of the body (cut-off motion marks)."""
    a = np.asarray(im.convert("RGBA")).copy()
    lab, n = ndimage.label(a[..., 3] > 20, np.ones((3, 3)))
    if n > 1:
        size = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
        small = 1 + np.flatnonzero(size < 0.04 * size.max())
        a[np.isin(lab, small)] = 0
    return Image.fromarray(a)


def save(im, name, quality=88):
    """Write only when the bytes changed; retry while Windows holds the file."""
    buf = io.BytesIO()
    im.save(buf, "WEBP", quality=quality, method=4)
    path = f"{A}/{name}.webp"
    if os.path.exists(path) and open(path, "rb").read() == buf.getvalue():
        return
    for attempt in range(20):
        try:
            with open(path, "wb") as f:
                f.write(buf.getvalue())
            return
        except OSError:
            if attempt == 19:
                raise
            time.sleep(0.25)


if __name__ == "__main__":
    for name, (src, frames, (rules, grey)) in SETS.items():
        assert src not in SETS, f"{src} is itself generated"
        for i, k in enumerate(frames):
            im = Image.open(f"{A}/{src}_{k}.webp")
            if rules or name in LIFT:
                im = recolor(im, rules, grey, LIFT.get(name, 1.0))
            save(im, f"{name}_{i}")
    print(len(SETS), "sets written")
