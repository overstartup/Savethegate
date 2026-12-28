"""The twelve living islands of the road map, one for each stage.
blender -b --factory-startup -P islands.py -- OUT_FOLDER SIZE FRAMES [stage ...]   (absolute paths; tools/islands.sh does it all)
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from island_kit import *
import island_kit as kit

R90 = math.pi / 2


def rift(): # 0: a drowned temple among corals
    sand = mat('2fb0b4', scale=5, top='6fe0cc'); rock = mat('17506e', vary=0.4); stone = mat('8fd6d0', vary=0.3, top='4fb8a0'); I = Island(sand, rock, seed=3)
    for i, x in enumerate((-0.75, -0.25, 0.25, 0.75)): column((x, 0.62, 0), 1.35, 0.105, stone, i == 0)
    box((0.27, 0.62, 1.42), (1.35, 0.34, 0.16), stone); thing([(-0.42, 0.45, 1.58), (0.96, 0.45, 1.58), (0.27, 0.45, 1.95), (-0.42, 0.79, 1.58), (0.96, 0.79, 1.58), (0.27, 0.79, 1.95)], [(0, 1, 2), (5, 4, 3), (0, 2, 5, 3), (1, 4, 5, 2), (0, 3, 4, 1)], stone)
    box((0.1, 0.5, 0.0), (2.0, 0.75, 0.08), stone); box((0.1, 0.42, 0.0), (2.3, 0.95, 0.04), stone); ball((0.27, 0.44, 1.71), 0.09, pulse(mat('9ff6ff', glow=3), 2, 5), n=12)
    def coral(at, h, color, seed):
        g = random.Random(seed); p = hold(at); m = mat(color, 0.5, vary=0.2, edge=0.6)
        def limb(a, way, long, r, deep):
            b = a + way * long; rope([a, (a + b) / 2 + Vector((0, 0, long * 0.12)), b], r, r * 0.8, m, 6, p, 7); ball(tuple(b), r * 1.15, mat('ffe3d6', glow=0.3) if deep == 0 else m, p, n=8)
            if deep:
                for i in range(3): limb(b, (way + Vector((g.uniform(-1, 1), g.uniform(-0.5, 0.5), g.uniform(0, 0.6)))).normalized(), long * 0.72, r * 0.72, deep - 1)
        for i in range(3): limb(Vector((0, 0, -0.03)), Vector(((i - 1) * 0.7, g.uniform(-0.3, 0.3), 1)).normalized(), h * 0.36, h * 0.07, 2)
        sway(p, 0.04)
    coral(I.at(190, 0.8), 0.85, 'ff5d7e', 1); coral(I.at(232, 0.80), 0.55, 'ff9a3c', 2); coral(I.at(338, 0.80), 0.72, 'c86bff', 3); coral(I.at(10, 0.86), 0.62, 'ff5d7e', 4); coral(I.at(140, 0.85), 0.8, 'ffb340', 6)
    def anemone(at, r, color, tip):
        p = hold(at); ball((0, 0, 0), r * 0.5, mat(color), p, 0.6)
        for i in range(16):
            w = TAU * i * 0.382; q = 0.3 + 0.7 * i / 16; h = hold((r * 0.35 * q * math.cos(w), r * 0.35 * q * math.sin(w), r * 0.2), p); rope([(0, 0, 0), (r * 0.25 * q * math.cos(w), r * 0.25 * q * math.sin(w), r * 0.45), (r * 0.75 * q * math.cos(w), r * 0.75 * q * math.sin(w), r * (0.95 - 0.35 * q))], r * 0.09, r * 0.05, mat(color, 0.4, 0.15), 8, h, 7)
            ball((r * 0.75 * q * math.cos(w), r * 0.75 * q * math.sin(w), r * (0.95 - 0.35 * q)), r * 0.085, mat(tip, glow=1.2), h, n=8); sway(h, 0.18, 1, i / 16)
    anemone(I.at(285, 0.62), 0.38, 'a24dff', 'ffd0ff'); anemone(I.at(212, 0.52), 0.30, 'ff4fa0', 'ffe0c0'); anemone(I.at(318, 0.60), 0.26, '3d7bff', 'bff2ff')
    shell = mat('f7c6d8', 0.35, edge=0.6); p = hold(I.at(258, 0.66)); a = lathe([(0.0, 0), (0.18, 0.03), (0.26, 0.11), (0.27, 0.13), (0.0, 0.06)], shell, n=22, parent=p); lid = hold((0, 0.2, 0.12), p); b = lathe([(0.27, 0), (0.24, 0.08), (0.14, 0.14), (0.0, 0.16)], shell, (0, -0.2, 0), 22, parent=lid); every(lambda t: setattr(lid.rotation_euler, 'x', -0.75 - 0.25 * wave(t))); ball((0, -0.02, 0.17), 0.085, mat('fff6e0', 0.15, glow=1.6), p)
    for w, h in ((165, 1.1), (172, 0.9), (30, 1.2), (38, 0.95), (118, 1.0)):
        x, y, _ = I.at(w, 0.9)
        for k in range(2): p = hold((x + 0.1 * k, y, 0)); rope([(0, 0, 0), (0.09, 0, h * 0.35), (-0.07, 0, h * 0.7), (0.05, 0, h * (1 - 0.2 * k))], 0.05, 0.012, mat('4fd06a', 0.5), 12, p, 6).scale = (1, 0.4, 1); sway(p, 0.13, 1, k * 0.2 + w * 0.01)
    model('pirates/Chest_Gold', I.at(300, 0.36), 0.42, 0.3)
    def jelly(at, r, color, f):
        p = hold(at); bell = hold((0, 0, 0), p); lathe([(r * 0.75, -0.05 * r), (r, 0.05 * r), (r * 0.92, r * 0.42), (r * 0.62, r * 0.78), (0.004, r * 0.92)], mat(color, 0.2, 0.9, vary=0.15, clear=0.82), n=22, parent=bell); ball((0, 0, r * 0.35), r * 0.36, mat('fff0ff', glow=2.0), bell, n=12)
        for i in range(8): w = TAU * i / 8; h = hold((r * 0.65 * math.cos(w), r * 0.65 * math.sin(w), 0), p); rope([(0, 0, 0.02), (0.10 * r, 0, -0.6 * r), (-0.12 * r, 0, -1.2 * r), (0.05 * r, 0, -(1.6 + 0.3 * (i % 3)) * r)], r * 0.07, r * 0.02, mat(color, glow=1.0), 10, h, 6); sway(h, 0.2, 1, f + i / 8)
        def go(t): s = wave(t, 1, f); bell.scale = (1 + 0.12 * s,) * 2 + (1 - 0.12 * s,); p.location.z = at[2] + 0.12 * wave(t, 1, f - 0.2)
        every(go)
    jelly((-1.30, 0.3, 1.75), 0.30, 'ff9df0', 0.0); jelly((1.55, 0.2, 1.65), 0.20, '8fd8ff', 0.4)
    around(fish('ff9a2a', 'ffd050', 0.21), 5, (0.1, 0.1, 0.80), 1.6, 0.08); around(fish('3f8fff', 'ffe050', 0.15), 4, (0.2, 0.3, 2.1), 1.0, 0.08, back=True)
    drift(16, lambda g: (g.uniform(-1.6, 1.6), g.uniform(-0.8, 0.8), 0.05), 2.1, 0.035, mat('dffbff', 0.1, 0.8, clear=0.75))
    return dict(key=(0.85, 1.0, 1.0), fill=(0.45, 0.75, 1.0))


def glacial(): # 1: castle of ice
    snow = mat('eef8ff', 0.6, vary=0.06, edge=0.2); rock = mat('5fb4ea', 0.25, glow=0, vary=0.35, top='f4fbff', edge=0.7); I = Island(snow, rock, seed=8, drip=0.28); wall = mat('a9dcff', 0.3, vary=0.2, edge=0.7); roof = mat('2f7fe0', 0.25, vary=0.25, top='ffffff', edge=0.6)
    for x, y, r, h in ((0, 0.72, 0.27, 1.25), (-0.46, 0.56, 0.17, 0.85), (0.46, 0.56, 0.17, 0.85), (-0.82, 0.42, 0.12, 0.55), (0.82, 0.42, 0.12, 0.55), (-0.22, 0.42, 0.10, 1.0), (0.22, 0.42, 0.10, 1.0)): tower((x, y, 0), r, h, wall, roof, light='fff0a8', flag='ff4f6e' if x == 0 else None, tall=1.15)
    box((0, 0.36, 0), (0.62, 0.3, 0.5), wall); window((0, 0.19, 0.0), 0.22, 0.36, 'fff0a8')
    for i in range(3): box((0, 0.12 - 0.09 * i, 0), (0.42 + 0.1 * i, 0.12, 0.10 - 0.03 * i), snow)
    for s in (-1, 1): box((s * 0.65, 0.40, 0), (0.42, 0.12, 0.34), wall)
    bunch(I.at(168, 0.82), 0.95, ['7fd0ff', 'b8ecff', '5aa8ff'], 7, 1); bunch(I.at(12, 0.84), 0.8, ['8fdcff', 'c8f2ff', '6ab8ff'], 6, 2); bunch(I.at(215, 0.84), 0.42, ['9fe4ff', 'd8f8ff'], 5, 3, 0.16)
    pond(I.at(285, 0.52), 0.52, pool_mat('1c86d8', '62c8f8', 'e8fbff', 2.6), rock, stones=18, seed=2)
    for w, k, h in ((195, 0.62, 0.62), (150, 0.62, 0.7), (345, 0.66, 0.66), (330, 0.88, 0.45), (40, 0.75, 0.75), (235, 0.62, 0.38)): pine(I.at(w, k), h, '2f8f86', 'f6fcff')
    model('monsters/Yeti', I.at(318, 0.50), 0.62, 0.25, 'Idle', 1)
    p = hold(I.at(238, 0.80)); ball((0, 0, 0.11), 0.14, snow, p); ball((0, 0, 0.32), 0.10, snow, p); ball((0, 0, 0.46), 0.075, snow, p); o = lathe([(0.02, 0), (0.003, 0.12)], mat('ff8a2a'), (0, -0.07, 0.46), 8, parent=p); o.rotation_euler.x = R90; [ball((s * 0.03, -0.068, 0.49), 0.012, mat('101820'), p, n=8) for s in (-1, 1)]; ringy((0, 0, 0.39), 0.075, 0.025, mat('ff4f5e'), p)
    for i in range(17): # icicles under the edge
        x, y, _ = I.at(188 + i * 10, 1.0); g = 0.18 + 0.22 * abs(math.sin(i * 2.3)); lathe([(0.004, -g), (0.035, -0.02)], mat('d6f4ff', 0.1, 0.25, edge=0.8), (x, y, -0.1), 7)
    drift(34, lambda g: (g.uniform(-2.1, 2.1), g.uniform(-1.1, 1.0), 2.3), -2.4, 0.027, mat('ffffff', glow=1.0), side=0.2)
    return dict(key=(1.0, 0.97, 0.92), fill=(0.55, 0.78, 1.0), sky=0.6, power=3.0)


def oasis(): # 2: a palace of gold at the water
    sand = mat('f4c878', scale=6, vary=0.12); rock = mat('d9803c', vary=0.35, top='f2b868'); I = Island(sand, rock, seed=12, drip=0.1); wall = mat('f3cf94', vary=0.14); gold = mat('ffc234', 0.22, metal=0.55, vary=0.1, edge=0.8); blue = mat('1fa6b8', 0.3, vary=0.15, edge=0.6)
    box((0, 0.66, 0), (1.25, 0.6, 0.62), wall); drum((0, 0.62, 0.6), 0.40, 0.40, 0.22, wall, 20, lip=0.03); lathe([(0.40, 0), (0.48, 0.14), (0.46, 0.30), (0.33, 0.47), (0.15, 0.60), (0.04, 0.70), (0.003, 0.9)], gold, (0, 0.62, 0.82), 30); ball((0, 0.62, 1.56), 0.05, gold)
    for i in range(5): window((-0.46 + 0.23 * i, 0.345, 0.08), 0.13 if i != 2 else 0.2, 0.26 if i != 2 else 0.42, '1b6f8c' if i % 2 else 'ffd070', glow=0.5 if i % 2 else 2.0)
    for i in range(12): box((-0.58 + 0.105 * i, 0.38, 0.62), (0.055, 0.05, 0.07), wall)
    for x, y, r, h, m in ((-0.80, 0.50, 0.15, 1.1, blue), (0.80, 0.50, 0.15, 1.1, blue), (-1.12, 0.30, 0.17, 0.5, gold), (1.12, 0.30, 0.17, 0.5, gold)): tower((x, y, 0), r, h, wall, m, 'dome', flag='e8433a' if h > 1 else None, light='ffd070')
    pond(I.at(272, 0.42), 0.62, pool_mat('0c8fb0', '3fd8d8', 'e4ffff', 3.0), mat('e0a860'), stones=20, seed=4)
    for w, k, h, a in ((205, 0.66, 0.95, 'Palm_Tree'), (335, 0.68, 1.0, 'Palm_Tree2'), (248, 0.84, 0.72, 'Palm_Tree3'), (178, 0.86, 0.95, 'Palm_Tree2'), (4, 0.88, 0.9, 'Palm_Tree'), (300, 0.86, 0.62, 'Palm_Tree3')): sway(model('pirates/' + a, I.at(w, k), h, w * 0.1), 0.045)
    def tent(at, r, a, b): p = hold(at); n = 12; V = [(r * math.cos(TAU * i / n), r * math.sin(TAU * i / n), r * 0.55) for i in range(n)]; [thing([V[i], V[(i + 1) % n], (0, 0, r * 1.5)], [(0, 1, 2)], mat(a if i % 2 else b, vary=0.08), parent=p) for i in range(n)]; [drum((v[0] * 0.92, v[1] * 0.92, 0), 0.014, 0.014, r * 0.56, mat('8a5a2c'), 6, p) for v in V[::3]]; box((0, 0, 0), (r * 0.8, r * 0.5, 0.1), mat('b0392e'), parent=p); banner((0, 0, r * 1.45), 0.2, b, p, 0.2)
    tent(I.at(225, 0.80), 0.24, 'f8f0e0', 'e2463f'); tent(I.at(322, 0.88), 0.21, 'f8f0e0', '2f8fd8')
    model('monsters/Cactoro', I.at(350, 0.62), 0.46, 0.3, 'Dance', 2)
    rug = hold((0, 0, 0)); n = 14; V = [(i / (n - 1) * 0.62 - 0.31, j * 0.36 - 0.18, 0) for j in (0, 1) for i in range(n)]; o = thing(V, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], mat('d8344a', vary=0.1), smooth=True, parent=rug); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = 0.02; V2 = [(x * 0.8, y * 0.6, 0.012) for x, y, z in V]; o2 = thing(V2, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], mat('ffc848', vary=0.1), smooth=True, parent=rug); model('pirates/Chest_Gold', (0, 0, 0.02), 0.25, 0, parent=rug)
    def fly(t):
        rug.location = (-1.35 + 0.1 * wave(t), -0.1, 1.55 + 0.1 * wave(t, 1, 0.25)); rug.rotation_euler = (0.05 * wave(t), 0.1 * wave(t, 1, 0.4), 0.25)
        for q in (o, o2):
            for v in q.data.vertices: v.co.z = (0.012 if q is o2 else 0) + 0.035 * wave(t, 2, -v.co.x * 1.6)
            q.data.update()
    every(fly); around(bird('ffffff', 'e8eef4', 0.10), 4, (0.35, 0.4, 1.95), 1.1, 0.07)
    drift(10, lambda g: (g.uniform(-1.6, 1.6), g.uniform(-0.9, 0.6), 0.1), 1.0, 0.018, mat('fff0b0', glow=2.5))
    return dict(key=(1.0, 0.92, 0.75), fill=(0.75, 0.80, 1.0), sky=0.6)


def falls(I, rock, x=-0.2, src=(0.15, 0.75), water=None, wide=(0.16, 0.42), foam='ffffff', down=1.55):
    """A river winds over the island and falls from its front edge."""
    water = water or flow_mat((0.30, '1f8fe0'), (0.50, '58d0ff'), (0.62, 'ffffff')); y = I.at(270)[1]
    ribbon([(src[0], src[1], 0.05), (src[0] + 0.28, src[1] * 0.45, 0.05), (x - 0.25, -0.1, 0.05), (x + 0.10, y * 0.6, 0.05), (x, y * 1.02, 0.05), (x, y * 1.10, -0.10), (x, y * 1.13, -0.5), (x, y * 1.15, -down)], wide, water, 60)
    m = mat(foam, 1.0, 0.7, vary=0.05, clear=0.8)
    drift(14, lambda g: (x + g.uniform(-0.22, 0.22), y * 1.2 + g.uniform(-0.05, 0.1), -down - 0.05), 0.30, 0.085, m, 5, 1, 0.05)
    drift(6, lambda g: (x + g.uniform(-0.18, 0.18), y * 1.1, -0.06), 0.12, 0.04, m, 6, 1, 0.03)


def crystals(): # 3: gems as high as trees, a clear river
    grass = mat('35c49a', scale=6, vary=0.25, top='7ff0b8'); rock = mat('2f6f86', vary=0.35, top='3fae96'); I = Island(grass, rock, seed=21, drip=0.25)
    bunch(I.at(155, 0.62), 1.75, ['ff5fc0', 'ff9ad8', '9a7bff'], 7, 5, 0.42); bunch(I.at(85, 0.55), 1.55, ['35e0d0', '8ff8e8', '4fb0ff'], 6, 6, 0.36); bunch(I.at(18, 0.68), 1.6, ['ffd23f', 'ffe98a', 'ff9f4a'], 7, 7, 0.40)
    bunch(I.at(205, 0.84), 0.75, ['4fd8ff', 'a8f4ff'], 6, 8, 0.24); bunch(I.at(338, 0.82), 0.8, ['8fff7a', 'd0ffb0'], 6, 9, 0.24); bunch(I.at(300, 0.86), 0.36, ['ff7ac8', 'ffc0e8'], 5, 10, 0.14)
    falls(I, rock)
    for i, (w, k) in enumerate(((235, 0.80), (250, 0.55), (318, 0.52), (172, 0.55), (350, 0.45))): shroom(I.at(w, k), 0.30 + 0.05 * (i % 3), ['ff5f6e', '4fa8ff', 'ff9a3f'][i % 3], glow=0.25)
    for i in range(12): x, y, z = I.at(195 + i * 13, 0.92); [thing([(-0.02, 0, 0), (0.02, 0, 0), (0.04 * s, 0, 0.16)], [(0, 1, 2)], mat('5fe89a'), (x + 0.03 * s, y, 0.0)) for s in (-1, 0, 1)]
    for i in range(9): w = 200 + i * 18; x, y, _ = I.at(w, 0.9 - 0.03 * (i % 3)); crystal((x, y, -0.28 - 0.32 * (i % 3)), 0.30, 0.055, ['ff6fc8', '4fe8e0', 'ffd850'][i % 3], (0.9 * math.cos(math.radians(w)), 0.9))
    around(flutter('ffe45a'), 3, (-0.5, -0.1, 0.95), 0.9, 0.18); around(flutter('ff8fe0', 0.11), 3, (0.7, -0.1, 0.75), 0.6, 0.15, back=True)
    model('monsters/Bunny', I.at(228, 0.52), 0.34, 0.3, 'Dance', 2)
    drift(18, lambda g: (g.uniform(-1.7, 1.7), g.uniform(-0.8, 0.8), 0.2), 1.9, 0.022, mat('ffffff', glow=3.0))
    return dict(key=(1.0, 0.96, 0.9), fill=(0.6, 0.85, 1.0))


def draconic(): # 4: volcano and dragon
    ash = mat('4a3038', scale=5, vary=0.35); rock = mat('5a2f34', vary=0.45, top='6a4048', edge=0.5); I = Island(ash, rock, seed=30, drip=0.05); lava = flow_mat((0.30, 'b81000'), (0.46, 'ff5a00'), (0.66, 'ffd850'), glow=1.0, scale=(5.0, 1.5)); fall = flow_mat((0.30, 'b81000'), (0.46, 'ff5a00'), (0.66, 'ffd850'), glow=1.0, scale=(5.0, 1.5), clear=True); hot = mat('ff7a1a', glow=3.0, vary=0.4, scale=5)
    g = random.Random(3); n = 26; V = []
    for j, (r, z) in enumerate(((1.0, -0.02), (0.78, 0.35), (0.56, 0.78), (0.38, 1.2), (0.27, 1.55), (0.20, 1.52), (0.16, 1.40))):
        for i in range(n): q = r * (1 + (0.16 if i % 2 else -0.08) * (j < 5) + g.uniform(-0.05, 0.05)); V.append((q * math.cos(TAU * i / n), 0.40 + q * 0.62 * math.sin(TAU * i / n), z + (0.05 * g.random() if j == 4 else 0)))
    thing(V, [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(6) for i in range(n)], rock); ball((0, 0.40, 1.42), 0.19, hot, squash=0.3)
    ribbon([(0.0, 0.25, 1.56), (0.05, 0.12, 1.25), (-0.06, -0.02, 0.80), (0.10, -0.16, 0.36), (0.0, -0.32, 0.06), (0.28, -0.62, 0.05), (0.18, -1.24, 0.05), (0.18, -1.36, -0.1), (0.18, -1.40, -0.6), (0.18, -1.42, -1.7)], (0.15, 0.46), fall, 70, bulge=0.05)
    ribbon([(-0.12, 0.28, 1.52), (-0.30, 0.10, 1.05), (-0.48, -0.10, 0.42), (-0.85, -0.38, 0.05), (-1.25, -0.62, 0.05)], (0.10, 0.22), lava, 40, bulge=0.05); pond((-1.22, -0.55, 0.0), 0.34, pool_mat('c01800', 'ff6a10', 'ffd860', 4.0, 0.8), rock, stones=11, seed=5)
    for w, k, h in ((170, 0.85, 0.75), (150, 0.9, 0.95), (12, 0.85, 0.85), (30, 0.9, 1.05), (352, 0.93, 0.45), (196, 0.95, 0.42), (235, 0.9, 0.3), (330, 0.95, 0.36)): o = lathe([(h * 0.26, -0.05), (h * 0.18, h * 0.4), (h * 0.09, h * 0.75), (0.004, h)], rock, I.at(w, k), 7, False); o.rotation_euler = (0.1, 0.18 * math.cos(math.radians(w)), w)
    dark = mat('4d4450', vary=0.25, edge=0.6); red = mat('b0281e', vary=0.2); tower(I.at(335, 0.62), 0.19, 0.62, dark, red, 'wall', light='ff8a2a', flag='ff4a2a', windows=1); tower((1.38, 0.0, 0), 0.14, 0.42, dark, red, light='ff8a2a', windows=1); box((1.15, -0.15, 0), (0.36, 0.1, 0.3), dark, -0.5)
    def jet(i):
        o = ball((0, 0, 0), 0.05 + 0.02 * (i % 3), hot, n=8); w = i * 2.4; f = i / 12
        def go(t): s = (t * 2 + f) % 1; o.location = (0.55 * s * math.cos(w), 0.4 + 0.3 * s * math.sin(w), 1.5 + 1.9 * s - 2.3 * s * s); o.scale = ((1 - s) ** 0.5 + 0.001,) * 3
        every(go)
    [jet(i) for i in range(12)]; smoke((0.0, 0.5, 1.65), 0.85, 0.20, '8a7078', 6, (0.65, 0), 0.05)
    d = bob(model('monsters/Dragon_Evolved', (-1.15, -0.1, 1.05), 1.05, 0.55, 'Fast_Flying', 2, paint='c8280a'), 0.10)
    drift(20, lambda g: (g.uniform(-1.7, 1.7), g.uniform(-0.9, 0.6), 0.0), 1.8, 0.022, mat('ffb040', glow=5.0), side=0.2)
    return dict(key=(1.0, 0.85, 0.72), fill=(0.75, 0.6, 0.95), sky=0.6)


def aviary(): # 5: glass domes and birds of gold
    tile = mat('fff0cc', vary=0.08, scale=4); rock = mat('c9a46a', vary=0.3, top='8fc86a'); I = Island(mat('8fd06a', scale=6, top='b4ea84'), rock, seed=41, drip=0.22); gold = mat('ffbe32', 0.22, metal=0.55, vary=0.1, edge=0.8); marble = mat('fff6e2', 0.4, vary=0.06); glass = mat('7fe8dc', 0.25, 0.08, vary=0.1, clear=0.38, edge=0.9)
    def dome(at, r, h):
        p = hold(at); drum((0, 0, 0), r * 1.12, r * 1.12, 0.09, marble, 28, p, 0.02); drum((0, 0, h - 0.05), r * 1.06, r * 1.06, 0.07, gold, 28, p); lathe([(r * 0.98, 0.08), (r * 0.98, h)], glass, n=28, parent=p); lathe([(r * math.cos(a) + 0.002, h + r * 1.05 * math.sin(a)) for a in [R90 * i / 10 for i in range(11)]], glass, n=28, parent=p)
        for i in range(10):
            w = TAU * i / 10; c, s = math.cos(w), math.sin(w); rope([(r * c, r * s, 0.06), (r * c, r * s, h)], 0.018, 0.018, gold, 4, p, 6); rope([(r * math.cos(a) * c * 1.01, r * math.cos(a) * s * 1.01, h + r * 1.06 * math.sin(a)) for a in [R90 * j / 6 for j in range(7)]], 0.016, 0.012, gold, 14, p, 6)
        ringy((0, 0, h + r * 0.62), r * 0.82, 0.014, gold, p); ball((0, 0, h + r * 1.13), r * 0.13, gold, p); lathe([(0.02, 0), (0.003, r * 0.35)], gold, (0, 0, h + r * 1.2), 8, parent=p); return p
    drum((0, 0.45, 0), 0.92, 0.88, 0.12, tile, 32, lip=0.02); dome((0, 0.45, 0.1), 0.62, 0.72); dome((-1.18, 0.18, 0), 0.30, 0.42); dome((1.18, 0.18, 0), 0.30, 0.42)
    leafy((0, 0.45, 0.18), 1.05, ['4fc25a', '8fe06a', '35a85a'], seed=2); leafy((-1.18, 0.18, 0.08), 0.55, ['ff8fb0', 'ffb8cc'], seed=3); leafy((1.18, 0.18, 0.08), 0.55, ['ffc84a', 'ffe08a'], seed=4)
    lathe([(0.17, 0), (0.17, 0.04)], marble, (0, -0.20, 1.02), 24).rotation_euler.x = R90; o = ringy((0, -0.24, 1.02), 0.17, 0.028, gold); o.rotation_euler.x = R90
    for long, k in ((0.13, 1), (0.085, 0)): h = hold((0, -0.265, 1.02)); box((0, 0, 0), (0.022, 0.014, long), mat('5a2f12'), parent=h, bevel=0); every(lambda t, h=h, k=k: setattr(h.rotation_euler, 'y', TAU * t * k + 0.9))
    for x in (-0.62, 0.62): column((x, -0.42, 0), 0.62, 0.06, marble); gold_bird = hold((x, -0.42, 0.72)); bird('ffc83a', 'ffdf7a', 0.17, 'ff8a2a', 1)(gold_bird); gold_bird.rotation_euler.z = math.pi + x * 0.6
    drum((0, -0.62, 0), 0.32, 0.32, 0.12, marble, 28, lip=0.02); pond((0, -0.62, 0.08), 0.27, pool_mat('1c9fd0', '6fe0f4', 'ffffff', 6), flat=1.0); drum((0, -0.62, 0.1), 0.035, 0.05, 0.26, gold, 12); lathe([(0.03, 0), (0.15, 0.05), (0.16, 0.07), (0.0, 0.05)], gold, (0, -0.62, 0.34), 20)
    for i in range(18):
        o = ball((0, 0, 0), 0.025, mat('c8f6ff', glow=0.9), n=8); w = TAU * i / 6
        def go(t, o=o, w=w, f=(i // 6) / 3): s = (t * 3 + f) % 1; o.location = (0.24 * s * math.cos(w), -0.62 + 0.24 * s * math.sin(w), 0.40 + 0.55 * s - 0.85 * s * s)
        every(go)
    for i in range(13): x, y, _ = I.at(195 + i * 12.5, 0.95); drum((x, y, 0), 0.022, 0.022, 0.17, gold, 8); ball((x, y, 0.19), 0.032, gold, n=10)
    rope([(*I.at(195 + i * 12.5, 0.95)[:2], 0.15) for i in range(13)], 0.014, 0.014, gold, 40)
    for w, k, h, c in ((158, 0.93, 0.7, ['4fb85a', '7fd86a']), (22, 0.93, 0.7, ['4fb85a', '7fd86a']), (238, 0.72, 0.32, ['ff6f8f', 'ffa0b4']), (302, 0.72, 0.32, ['ff6f8f', 'ffa0b4'])): leafy(I.at(w, k), h, c, seed=int(w))
    around(bird('2fa8f0', 'ffd24a', 0.17), 3, (0, 0.3, 1.45), 1.5, 0.12); around(bird('f0503c', 'ffb03a', 0.14), 4, (0.1, 0.4, 2.0), 0.9, 0.1, back=True)
    model('monsters/Birb', I.at(320, 0.66), 0.34, 0.3, 'Dance', 2); model('monsters/Chicken', I.at(222, 0.60), 0.30, -0.3, 'Dance', 1)
    return dict(key=(1.0, 0.95, 0.82), fill=(0.65, 0.82, 1.0), sky=0.65)


def shadows(): # 6: the dark wood: witch's hut, ghosts, violet gems
    moss = mat('4a4f8c', scale=6, vary=0.3, top='6f74c8'); rock = mat('3a2f66', vary=0.4, top='5058a0', edge=0.5); I = Island(moss, rock, seed=50, drip=0.3); leaves = ['7a4fe0', 'a070ff', '5a3fc0', 'c890ff']; moon = mat('ffe9a0', glow=0.55, vary=0.3, scale=5)
    ball((1.05, 1.3, 1.72), 0.36, moon, n=28)
    for w, k, h, s in ((160, 0.72, 1.9, 1), (30, 0.72, 1.75, 2), (100, 0.75, 1.6, 3), (190, 0.93, 1.05, 4), (352, 0.93, 1.0, 5)): bare_tree(I.at(w, k), h, '4a3560', s, leaves)
    hut = hold((0.05, 0.25, 0)); hut.rotation_euler.y = -0.05; lathe([(0.36, -0.03), (0.33, 0.32), (0.37, 0.52)], mat('8a6a5a', vary=0.3), n=9, smooth=False, parent=hut); roof = mat('4f2f8a', vary=0.3, edge=0.7); lathe([(0.56, 0.44), (0.40, 0.66), (0.22, 0.92), (0.12, 1.16)], roof, n=11, smooth=False, parent=hut); rope([(0, 0, 1.1), (0.04, 0, 1.3), (0.20, 0, 1.38)], 0.12, 0.012, roof, 9, hut); door((0.05, 0.25, 0), 0.34, 0.36); o = window((0.24, 0.0, 0.26), 0.12, 0.17, 'ffd04a', 0.5); drum((-0.26, 0.1, 0.6), 0.06, 0.07, 0.38, mat('6a5a6a'), 8, hut); smoke((-0.24, 0.35, 1.02), 0.65, 0.085, 'b8a0e8', 6, (-0.25, 0), 0.3)
    pot = hold(I.at(300, 0.52)); lathe([(0.10, 0.03), (0.17, 0.10), (0.18, 0.19), (0.14, 0.27), (0.17, 0.30)], mat('2c2c3c', 0.4, edge=0.6), n=18, parent=pot); ball((0, 0, 0.27), 0.14, pulse(mat('7dff5a', glow=1.6), 1.2, 2.6), pot, 0.25); x, y, z = I.at(300, 0.52); drift(8, lambda g: (x + g.uniform(-0.09, 0.09), y, 0.28), 0.5, 0.032, mat('a4ff70', glow=1.8), 3, 1, 0.05)
    bunch(I.at(222, 0.78), 0.72, ['b060ff', 'e0a8ff', '7a70ff'], 7, 5, 0.22); bunch(I.at(330, 0.84), 0.62, ['ff70d8', 'c080ff'], 6, 6, 0.2); bunch(I.at(262, 0.88), 0.28, ['80a0ff', 'd0b0ff'], 5, 7, 0.12)
    for i, (w, k) in enumerate(((205, 0.62), (243, 0.60), (345, 0.60), (315, 0.70))): shroom(I.at(w, k), 0.26 + 0.05 * (i % 2), '5ae0ff', glow=0.9, stem='d0d8ff', spots='ffffff')
    for i, (w, k) in enumerate(((248, 0.84), (290, 0.84), (212, 0.95), (338, 0.98))):
        x, y, _ = I.at(w, k); rope([(x, y, 0), (x, y, 0.4), (x + 0.03, y, 0.46), (x + 0.11, y, 0.44)], 0.018, 0.014, mat('2c2438'), 10); q = hold((x + 0.11, y, 0.43)); ball((0, 0, -0.08), 0.055, pulse(mat('ffb83a', glow=3 + i * 0.01), 2, 4.5, 1, i / 4), q, 1.2, 10); sway(q, 0.3, 1, i / 4)
    bob(model('monsters/Ghost', (-0.92, -0.35, 0.40), 0.55, 0.3, 'Flying_Idle', 1), 0.09); bob(model('monsters/Ghost_Skull', (1.28, -0.1, 0.65), 0.42, -0.4, 'Flying_Idle', 1), 0.09, 1, 0.5)
    around(bird('2a2440', '3c3260', 0.12, 'ffb040', 4), 5, (0.1, 0.5, 1.95), 1.35, 0.12); drift(18, lambda g: (g.uniform(-1.7, 1.7), g.uniform(-0.9, 0.6), 0.1), 1.0, 0.026, mat('d8b0ff', glow=3.5), 8, 1, 0.25)
    for i in range(4): m = mat('b8a8ff', 1, 0.25, clear=0.22); o = ball((0, -0.5 - 0.1 * i, 0.08), 0.5, m, squash=0.22, n=20); every(lambda t, o=o, i=i: setattr(o.location, 'x', -1.2 + 0.8 * i + 0.15 * wave(t, 1, i / 4)))
    return dict(key=(0.86, 0.85, 1.0), fill=(0.60, 0.55, 1.0), power=3.4, sky=0.95)


def gardens(): # 7: marble terraces under the stars
    marble = mat('f6f2ff', 0.4, vary=0.08); grass = mat('6fcfae', scale=6, top='a4f0cc'); rock = mat('a9b2e0', vary=0.25, top='88dcc0'); I = Island(grass, rock, seed=61, drip=0.25); gold = mat('ffcc4a', 0.22, metal=0.55, vary=0.1, edge=0.8); star = pool_mat('0c1c78', '3560e8', 'dff0ff', 5.0, 0.6)
    drum((0, 0.5, 0), 0.95, 0.95, 0.14, marble, 36, lip=0.02); drum((0, 0.5, 0.14), 0.75, 0.75, 0.12, marble, 36, lip=0.02)
    for i in range(8): w = TAU * i / 8 + 0.39; column((0.56 * math.cos(w), 0.5 + 0.56 * math.sin(w), 0.26), 0.72, 0.05, marble)
    drum((0, 0.5, 1.05), 0.68, 0.68, 0.09, marble, 36, lip=0.02); lathe([(0.60, 0), (0.58, 0.20), (0.46, 0.40), (0.25, 0.54), (0.004, 0.60)], mat('4f7fe8', 0.25, vary=0.15, edge=0.7), (0, 0.5, 1.13), 36); ringy((0, 0.5, 1.15), 0.61, 0.022, gold); ball((0, 0.5, 1.78), 0.07, gold)
    for k, (r, turn) in enumerate(((0.30, 1), (0.24, -1), (0.18, 1))): h = hold((0, 0.35, 0.68)); o = ringy((0, 0, 0), r, 0.014, gold, h); every(lambda t, h=h, k=k, turn=turn: setattr(h, 'rotation_euler', (R90 * 0.8 + 0.3 * wave(t, 1, k / 3), turn * math.pi * t, 0.3 * k)))
    ball((0, 0.35, 0.68), 0.10, pulse(mat('fff0a0', glow=3.01), 2.2, 4.5), n=16)
    for i in range(6): box((0, -0.36 - 0.095 * i, 0), (0.50 + 0.03 * i, 0.11, 0.24 - 0.04 * i), marble)
    pond(I.at(215, 0.66), 0.40, star, marble, stones=16, seed=1); pond(I.at(325, 0.66), 0.40, star, marble, stones=16, seed=2)
    water = flow_mat((0.30, '2a50e0'), (0.5, '6fb0ff'), (0.62, 'ffffff'), glow=0.5)
    for s in (-1, 1): x = s * 1.12; y = I.at(270 + s * 34)[1]; ribbon([(x, y * 0.80, 0.055), (x + s * 0.02, y * 1.08, 0.05), (x + s * 0.03, y * 1.22, -0.1), (x + s * 0.03, y * 1.25, -0.5), (x + s * 0.03, y * 1.27, -1.0)], (0.18, 0.26), water, 30); drift(7, lambda g, x=x, y=y, s=s: (x + s * 0.03 + g.uniform(-0.12, 0.12), y * 1.3, -1.05), 0.2, 0.06, mat('f0f6ff', 1, 0.7, clear=0.8), 4, 1, 0.04)
    leafy(I.at(163, 0.86), 1.35, ['8fa8ff', 'b8c8ff', '6f86f0', 'ffb8e8'], 'a08a9a', 3); leafy(I.at(17, 0.86), 1.25, ['ffb0dc', 'ffd0ec', 'ff8fc8'], 'a08a9a', 4, bend=-0.15)
    for i, w in enumerate((195, 238, 252, 288, 302, 345)): x, y, _ = I.at(w, 0.90); [ball((x + 0.09 * math.cos(j * 2.1), y + 0.05 * math.sin(j * 2.1), 0.09), 0.045, mat(['ff8fd0', 'ffe070', '9ab0ff'][(i + j) % 3], glow=0.4), n=8) for j in range(3)]
    for i, (x, z, r) in enumerate(((-1.75, 1.25, 0.24), (1.72, 1.45, 0.22), (1.35, 2.05, 0.15))): p = hold((x, 0.3, z)); drum((0, 0, 0), r, r * 1.06, 0.05, grass, 14, p); lathe([(0.01, -r * 1.3), (r * 0.6, -r * 0.5), (r, 0)], rock, n=9, smooth=False, parent=p); bob(p, 0.08, 1, i / 3); leafy((0, 0, 0.03), r * 1.9, ['ffb8e0', 'b8c8ff'], seed=i + 9).parent = p
    model('monsters/Alpaking', I.at(262, 0.42), 0.42, 0.25, 'Flying_Idle', 1)
    def star5(p, r=0.10): V = [((r if i % 2 == 0 else r * 0.45) * math.sin(math.pi * i / 5), 0, (r if i % 2 == 0 else r * 0.45) * math.cos(math.pi * i / 5)) for i in range(10)]; o = thing(V, [tuple(range(10))], mat('ffe668', glow=2.6), parent=p); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = 0.04; every(lambda t: setattr(o.rotation_euler, 'z', -p.rotation_euler.z))
    around(star5, 6, (0, 0.4, 1.35), 1.35, 0.15); drift(18, lambda g: (g.uniform(-1.8, 1.8), g.uniform(-0.8, 0.8), 0.2), 1.9, 0.02, mat('ffffff', glow=4.0), 3)
    return dict(key=(1.0, 0.95, 0.95), fill=(0.62, 0.70, 1.0), sky=0.65)


def clockwork(): # 8: gears, steam and airships
    brass = mat('e0a040', 0.3, metal=0.45, vary=0.18, edge=0.8); copper = mat('d0683a', 0.32, metal=0.4, vary=0.2, edge=0.8); iron = mat('5a5560', 0.45, metal=0.3, vary=0.25, edge=0.6); plank = mat('a8693a', vary=0.25, scale=8); rock = mat('6a4a40', vary=0.4, top='8a6040'); I = Island(mat('b87a48', scale=9, vary=0.25), rock, seed=71, drip=0.08); brick = mat('b85a3c', vary=0.25, scale=8); cream = mat('fff4d8', vary=0.05, glow=0.35)
    for i in range(26): w = i * 360 / 26; x, y, _ = I.at(w, 0.99); box((x, y, -0.06), (0.14, 0.14, 0.10), iron, math.radians(w)); ball((x, y, 0.06), 0.03, brass, n=8)
    box((0, 0.62, 0), (0.62, 0.55, 1.45), brick); [box((s * 0.30, 0.36, 0), (0.09, 0.09, 1.48), brass) for s in (-1, 1)]; box((0, 0.62, 1.45), (0.78, 0.7, 0.10), brass); lathe([(0.50, 0), (0.34, 0.30), (0.10, 0.62), (0.004, 0.95)], copper, (0, 0.62, 1.55), 4, False).rotation_euler.z = math.pi / 4
    o = lathe([(0.23, 0), (0.23, 0.03)], cream, (0, 0.335, 1.12), 30); o.rotation_euler.x = R90; o = ringy((0, 0.31, 1.12), 0.235, 0.032, brass); o.rotation_euler.x = R90
    for i in range(12): w = TAU * i / 12; ball((0.185 * math.sin(w), 0.295, 1.12 + 0.185 * math.cos(w)), 0.014, mat('4a2410'), n=6)
    for long, k in ((0.17, 1), (0.11, 0)): h = hold((0, 0.285, 1.12)); box((0, 0, -0.02), (0.026, 0.014, long), mat('4a2410'), parent=h, bevel=0); every(lambda t, h=h, k=k: setattr(h.rotation_euler, 'y', TAU * t * k + 1.1))
    window((0, 0.335, 0.52), 0.18, 0.3); door((0, 0.62, 0), 0.29, 0.40)
    gear((-0.88, 0.30, 0.62), 0.52, 14, brass, 0.12); gear((-0.33, 0.18, 0.30), 0.27, 7, copper, 0.10, speed=-1, start_at=0.2); gear((0.95, 0.28, 0.46), 0.42, 12, copper, 0.12, speed=1); gear((0.52, 0.15, 0.20), 0.20, 6, brass, 0.10, speed=-1, start_at=0.3); gear((1.30, 0.05, 0.22), 0.20, 6, iron, 0.10, speed=-1)
    b = lathe([(0.004, -0.42), (0.20, -0.38), (0.25, -0.28), (0.25, 0.28), (0.20, 0.38), (0.004, 0.42)], copper, (-0.95, -0.38, 0.30), 26); b.rotation_euler.y = R90; [setattr(ringy((-0.95 + x, -0.38, 0.30), 0.255, 0.022, brass), 'rotation_euler', (0, R90, 0)) for x in (-0.24, 0, 0.24)]; [box((-0.95 + x, -0.38, 0), (0.08, 0.36, 0.12), iron) for x in (-0.22, 0.22)]; ball((-0.52, -0.42, 0.30), 0.085, pulse(mat('ff8a2a', glow=3.02), 2, 5, 2), n=12)
    rope([(-1.28, -0.35, 0.42), (-1.42, -0.2, 0.66), (-1.30, 0.1, 0.75), (-1.32, 0.3, 0.3)], 0.05, 0.05, brass, 18); rope([(-0.62, -0.35, 0.46), (-0.45, -0.2, 0.72), (-0.36, 0.1, 0.74), (-0.32, 0.36, 0.72)], 0.04, 0.04, copper, 18)
    for x, y, h, f in ((-0.52, 0.72, 1.35, 0), (0.56, 0.72, 1.15, 0.5), (1.30, 0.38, 0.95, 0.2)): drum((x, y, 0), 0.10, 0.075, h, brick, 14); drum((x, y, h - 0.03), 0.10, 0.10, 0.08, iron, 14); smoke((x, y, h + 0.08), 0.75, 0.10, 'f4ece4', 6, (0.22, 0), 0.35)
    for i in range(3): # pistons
        x = 0.55 + 0.26 * i; drum((x, -0.52, 0), 0.09, 0.09, 0.26, iron, 14, lip=0.015); q = hold((x, -0.52, 0.2)); drum((0, 0, 0), 0.04, 0.04, 0.26, mat('d8dce4', 0.2, metal=0.6), 10, q); drum((0, 0, 0.26), 0.085, 0.085, 0.06, brass, 14, q); every(lambda t, q=q, i=i: setattr(q.location, 'z', 0.12 + 0.10 * wave(t, 2, i / 3)))
    furnace = hold((0, -0.55, 0)); drum((0, 0, 0), 0.22, 0.19, 0.42, iron, 8, furnace, 0.02); lathe([(0.19, 0), (0.08, 0.14), (0.07, 0.30)], copper, (0, 0, 0.42), 14, parent=furnace); window((0, -0.77, 0.10), 0.18, 0.2, 'ff9a30', glow=4); smoke((0, -0.55, 0.74), 0.6, 0.07, 'fff4e8', 5, (-0.1, 0), 0.4)
    def ship(p):
        q = hold((0, 0, 0), p); q.rotation_euler.z = R90; hull = lathe([(0.004, -0.44), (0.10, -0.38), (0.19, -0.18), (0.21, 0.02), (0.18, 0.22), (0.09, 0.38), (0.004, 0.44)], mat('f0dcb0', 0.5, vary=0.12), n=20, parent=q); hull.rotation_euler.y = R90
        for x in (-0.2, 0.02, 0.22): o = ringy((x, 0, 0), 0.195 + 0.012 * (x == 0.02), 0.014, brass, q); o.rotation_euler.y = R90
        box((0, 0, -0.34), (0.36, 0.13, 0.10), plank, parent=q); [rope([(x, 0, -0.18), (x * 0.8, 0, -0.26)], 0.012, 0.012, iron, 3, q, 5) for x in (-0.18, 0, 0.18)]
        for a in (0, R90): o = box((-0.42, 0, 0), (0.18, 0.02, 0.18), mat('d0443a'), parent=q); o.rotation_euler.x = a; o.location = (-0.42, 0, -0.09) if a == 0 else (-0.42, 0.09, 0)
        fan = hold((-0.24, 0, -0.29), q); [setattr(box((0, 0, -0.10), (0.012, 0.035, 0.20), brass, parent=fan, bevel=0), 'rotation_euler', (a, 0, 0)) for a in (0, R90)]; every(lambda t: setattr(fan.rotation_euler, 'x', TAU * 4 * t))
    around(ship, 3, (0, 0.35, 1.75), 1.45, 0.08, lean=0.0, back=True)
    model('monsters/Armabee', I.at(228, 0.84), 0.34, 0.2, 'Flying_Idle', 2)
    return dict(key=(1.0, 0.9, 0.75), fill=(0.65, 0.75, 1.0), sky=0.7)


def spectral(): # 9: a jungle of glowing mushrooms
    moss = mat('1f8f86', scale=6, vary=0.3, top='3fd0a8'); rock = mat('4a2f78', vary=0.4, top='2fa890', edge=0.5); I = Island(moss, rock, seed=81, drip=0.35)
    shroom(I.at(95, 0.55), 1.95, '2f9ff0', glow=0.55, wide=0.40, stem='bfe8ff', spots='e8ffff'); shroom(I.at(158, 0.70), 1.35, 'c040e8', glow=0.45, wide=0.40, lean=-0.08); shroom(I.at(25, 0.70), 1.45, 'ff4fa8', glow=0.45, wide=0.38, lean=0.08)
    shroom((-0.42, 0.0, 0), 0.66, 'ff5a5a', wide=0.55, house=True); shroom((0.62, -0.08, 0), 0.72, 'ff9a2f', wide=0.52, house=True); shroom(I.at(200, 0.72), 0.5, '9a50ff', wide=0.55, house=True)
    pond(I.at(275, 0.58), 0.40, pool_mat('0a6f8f', '30f0c8', 'eafff4', 4.0, 0.9), mat('5a4f8a', vary=0.3), stones=15, seed=3)
    for i, (w, h, c) in enumerate(((176, 1.15, 1), (142, 1.5, -1), (8, 1.2, -1), (40, 1.55, 1), (120, 1.75, 1))): # curled ferns
        x, y, _ = I.at(w, 0.90); p = hold((x, y, 0)); L = [(0, 0, 0), (0.08 * c, 0, h * 0.4), (0.0, 0, h * 0.75)] + [((0.14 + (0.15 - 0.022 * j) * -math.cos(j * 0.9)) * c, 0, h * 0.82 + (0.15 - 0.022 * j) * math.sin(j * 0.9)) for j in range(6)]; rope(L, 0.055, 0.02, mat(['28c890', '7a5fe0'][i % 2], glow=0.15), 34, p, 8); sway(p, 0.06)
        for j in range(5): q = curve(L, 34)[4 + j * 3]; [thing([(0, 0, 0), (s * 0.13, 0, 0.09), (s * 0.24, 0, 0.02), (s * 0.12, 0, -0.03)], [(0, 1, 2, 3)], mat('48e0a0', glow=0.2), tuple(q), parent=p) for s in (-1, 1)]
    for i, (w, k, h) in enumerate(((228, 0.86, 0.30), (240, 0.90, 0.22), (305, 0.88, 0.32), (316, 0.80, 0.24), (345, 0.86, 0.36), (215, 0.55, 0.22), (187, 0.93, 0.28))): shroom(I.at(w, k), h, ['40f0e0', 'ff60c0', 'b8ff50'][i % 3], glow=1.1, stem='e0fff8', spots='ffffff')
    def flower(at, r, c): p = hold(at); rope([(0, 0, 0), (0.02, 0, r * 0.8)], 0.02, 0.02, mat('28a870'), 4, p); [setattr(ball((0, 0, 0), r * 0.42, mat(c, glow=0.35), p, 0.35, 10), 'location', (r * 0.45 * math.cos(TAU * i / 6), r * 0.45 * math.sin(TAU * i / 6), r * 0.9 + 0.04 * (i % 2))) for i in range(6)]; ball((0, 0, r * 1.0), r * 0.26, mat('fff080', glow=2.0), p, n=10); sway(p, 0.1)
    flower(I.at(256, 0.88), 0.22, 'ff50d0'); flower(I.at(330, 0.62), 0.20, '8070ff'); flower(I.at(222, 0.68), 0.18, '50b0ff')
    for i in range(9): w = 195 + 19 * i; x, y, _ = I.at(w, 1.02); g = 0.5 + 0.5 * abs(math.sin(i * 1.9)); p = hold((x, y, -0.1)); rope([(0, 0, 0), (0.05, -0.03, -g * 0.4), (-0.05, 0.02, -g * 0.7), (0.04, 0.0, -g)], 0.028, 0.012, mat('2fb890'), 14, p, 6); ball((0.04, 0, -g), 0.04, pulse(mat('8fffd8', glow=2.5 + i * 0.001), 1.2, 3.6, 1, i / 9), p, n=8); sway(p, 0.1, 1, i / 9)
    model('monsters/Mushnub_Evolved', I.at(296, 0.86), 0.44, 0.2, 'Dance', 2); model('monsters/Mushroom_King', I.at(5, 0.60), 0.62, -0.35, 'Dance', 1); model('monsters/Frog', I.at(246, 0.74), 0.26, 0.2, 'Jump', 1)
    around(flutter('5affea', 0.12), 4, (-0.1, 0.0, 1.15), 1.35, 0.2); drift(26, lambda g: (g.uniform(-1.7, 1.7), g.uniform(-0.8, 0.8), 0.1), 1.9, 0.028, mat('b0fff0', glow=3.5), 6, 1, 0.25)
    return dict(key=(0.9, 0.95, 1.0), fill=(0.6, 0.62, 1.0), sky=0.85, power=3.2)


def king(): # 10: the castle in the mountain
    snowy = mat('8f93a4', vary=0.3, top='f4f8ff', edge=0.6); grass = mat('7fb45a', scale=6, top='a8d470'); rock = mat('858a9c', vary=0.35, top='9ac06a', edge=0.5); I = Island(grass, rock, seed=91, drip=0.15); wall = mat('c4c6d2', vary=0.2, scale=6); roof = mat('2f5fc8', vary=0.2, edge=0.6); gold = mat('ffc234', 0.22, metal=0.55, vary=0.1, edge=0.8)
    for x, y, h, r, s in ((-1.05, 0.72, 1.75, 0.55, 1), (1.05, 0.72, 1.6, 0.55, 2), (0, 0.98, 2.1, 0.7, 3), (-1.5, 0.35, 0.95, 0.36, 4), (1.5, 0.35, 0.85, 0.36, 5)):
        g = random.Random(s); n = 9; V = [(r * q * g.uniform(0.85, 1.15) * math.cos(TAU * i / n), r * q * 0.7 * g.uniform(0.85, 1.15) * math.sin(TAU * i / n), z * h) for q, z in ((1, -0.02), (0.74, 0.3), (0.45, 0.62), (0.2, 0.86)) for i in range(n)] + [(0, 0, h)]; thing(V, [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(3) for i in range(n)] + [(3 * n + i, 3 * n + (i + 1) % n, 4 * n) for i in range(n)], snowy, (x, y, 0))
    box((0, 0.42, 0), (1.15, 0.6, 0.72), wall); drum((0, 0.42, 0.7), 0.42, 0.40, 0.36, wall, 20, lip=0.025); lathe([(0.44, 0), (0.46, 0.10), (0.38, 0.30), (0.20, 0.44), (0.004, 0.50)], roof, (0, 0.42, 1.06), 28)
    ringy((0, 0.42, 1.12), 0.46, 0.035, gold); [setattr(lathe([(0.055, 0), (0.05, 0.10), (0.004, 0.27)], gold, (0.46 * math.cos(TAU * i / 8 + 0.39), 0.42 + 0.46 * math.sin(TAU * i / 8 + 0.39), 1.12), 8), 'scale', (1, 1, 1)) for i in range(8)]; [ball((0.49 * math.cos(TAU * i / 8), 0.42 + 0.49 * math.sin(TAU * i / 8), 1.12), 0.035, mat(['ff4a5a', '4ad0ff'][i % 2], 0.1, 1.2), n=10) for i in range(8)]
    for i in range(5): window((-0.28 + 0.14 * i, 0.06, 0.80), 0.07, 0.17)
    for i in range(10): box((-0.52 + 0.116 * i, 0.13, 0.72), (0.065, 0.06, 0.08), wall)
    for x, y, r, h in ((-0.66, 0.16, 0.19, 1.0), (0.66, 0.16, 0.19, 1.0)): tower((x, y, 0), r, h, wall, roof, flag='e8433a', n=14)
    for x, y, r, h in ((-1.18, -0.22, 0.17, 0.62), (1.18, -0.22, 0.17, 0.62)): tower((x, y, 0), r, h, wall, roof, 'wall', windows=1, flag='ffb42e')
    for s in (-1, 1): box((s * 0.72, -0.40, 0), (0.76, 0.12, 0.40), wall, -s * 0.12); [box((s * (0.42 + 0.15 * i), -0.42 + 0.018 * i, 0.40), (0.08, 0.13, 0.08), wall, -s * 0.12) for i in range(5)]
    for s in (-1, 1): tower((s * 0.27, -0.48, 0), 0.125, 0.62, wall, roof, windows=1, n=12)
    box((0, -0.48, 0.40), (0.44, 0.14, 0.16), wall); lathe([(0.17, 0), (0.17, 0.05)], mat('6b4020', scale=9), (0, -0.52, 0.22), 20).rotation_euler.x = R90; box((0, -0.545, 0), (0.34, 0.05, 0.22), mat('6b4020', scale=9)); box((0, -0.575, 0.10), (0.36, 0.02, 0.03), gold); ringy((0, -0.585, 0.22), 0.05, 0.014, gold, turn=(R90, 0, 0)); lathe([(0.10, 0), (0.12, 0.09), (0.06, 0.06), (0.0, 0.05)], gold, (0, -0.55, 0.56), 5)
    for i in range(5): box((0, -0.68 - 0.1 * i, 0), (0.30 + 0.05 * i, 0.10, 0.03), mat('d8cfb8', scale=8), 0.04 * (-1) ** i)
    for s in (-1, 1): # fires beside the gate
        x = s * 0.48; drum((x, -0.72, 0), 0.025, 0.02, 0.30, mat('4a4450'), 8); lathe([(0.03, 0), (0.08, 0.06), (0.0, 0.05)], mat('4a4450'), (x, -0.72, 0.28), 12)
        for k in range(3): f = lathe([(0.05, 0), (0.06, 0.05), (0.03, 0.13), (0.003, 0.22)], mat(['ff5a1a', 'ff9a2a', 'ffe070'][k], glow=2.6 + k), (x, -0.72 - 0.01 * k, 0.33), 10); f.scale = (1 - 0.26 * k,) * 3; every(lambda t, f=f, k=k, s=s: setattr(f, 'scale', ((1 - 0.26 * k) * (1 + 0.10 * wave(t, 4, k / 3 + s * 0.2)), 1 - 0.26 * k, (1 - 0.26 * k) * (1 + 0.28 * wave(t, 3, k / 3)))))
    falls(I, rock, -0.98, (-1.42, 0.05), wide=(0.12, 0.22), down=1.05)
    for w, k, h in ((182, 0.86, 0.6), (352, 0.88, 0.62), (340, 0.95, 0.45), (318, 0.9, 0.4), (306, 0.95, 0.36), (0, 0.75, 0.5)): pine(I.at(w, k), h, '3f8f4a')
    model('monsters/Orc', I.at(292, 0.78), 0.42, 0.15, 'Dance', 2); bob(model('monsters/Goleling_Evolved', I.at(335, 0.72, 0.1), 0.42, -0.3, 'Flying_Idle', 1), 0.05)
    around(bird('8a5a34', 'f0e8dc', 0.16), 3, (0, 0.5, 1.95), 1.4, 0.12)
    return dict(key=(1.0, 0.95, 0.85), fill=(0.65, 0.78, 1.0))


def deepwood(): # 11: roots, moss and the bones of a dragon
    moss = mat('4f9a35', scale=6, vary=0.3, top='8fd04a'); rock = mat('5a4a34', vary=0.4, top='5fa83a'); I = Island(moss, rock, seed=101, drip=0.4); wood = mat('7a5432', vary=0.35, scale=5, top='6fb040'); bone = mat('f4e8c8', 0.55, vary=0.12); green = ['3f9a35', '6fc23f', '2f7f3a', '9ad84a']
    # the old tree
    rope([(-0.75, 0.62, -0.05), (-0.62, 0.58, 0.6), (-0.70, 0.55, 1.15), (-0.5, 0.5, 1.6)], 0.32, 0.15, wood, 16, rough=0.12, k=12)
    for a in ([(-0.66, 0.55, 1.0), (-1.05, 0.45, 1.3), (-1.4, 0.35, 1.42)], [(-0.6, 0.5, 1.3), (-0.2, 0.42, 1.65), (0.25, 0.4, 1.75)], [(-0.5, 0.5, 1.5), (-0.55, 0.5, 1.85), (-0.7, 0.45, 2.05)]): rope(a, 0.12, 0.05, wood, 10, rough=0.1)
    for i, (x, y, z, r) in enumerate(((-1.45, 0.3, 1.5, 0.30), (-1.1, 0.4, 1.72, 0.34), (-0.7, 0.4, 2.0, 0.40), (-0.25, 0.4, 1.95, 0.36), (0.25, 0.38, 1.82, 0.32), (-1.25, 0.15, 1.35, 0.22), (-0.45, 0.2, 1.7, 0.28), (0.5, 0.35, 1.65, 0.22))): sway(chunk((x, y, z), r, mat(green[i % 4], vary=0.35, scale=6), i + 3, 0.75), 0.08)
    for i in range(7): w = math.radians(150 + 40 * i); rope([(-0.72, 0.6, 0.3), (-0.72 + 0.38 * math.cos(w), 0.6 + 0.28 * math.sin(w), 0.10), (-0.72 + 0.75 * math.cos(w), 0.6 + 0.5 * math.sin(w), 0.02), (-0.72 + 0.95 * math.cos(w), 0.6 + 0.62 * math.sin(w), -0.06)], 0.12, 0.03, wood, 12, rough=0.1)
    window((-0.63, 0.24, 0.42), 0.14, 0.20, 'ffd04a'); door((-0.66, 0.55, 0), 0.32, 0.34)
    # ribs and skull
    spine = [(-0.35, 0.05, 0.42), (0.15, 0.12, 0.80), (0.70, 0.15, 0.86), (1.20, 0.12, 0.55), (1.62, 0.1, 0.05)]; C = curve(spine, 15); rope(spine, 0.06, 0.03, bone, 22)
    for i, p in enumerate(C):
        ball(tuple(p), 0.075 - 0.002 * i, bone, n=10); lathe([(0.03, 0), (0.004, 0.12)], bone, (p.x, p.y, p.z + 0.04), 6)
        if 1 < i < 12 and i % 2 == 0:
            for s in (-1, 1): big = 0.42 * math.sin(math.pi * (i + 1) / 15) + 0.08; rope([tuple(p), (p.x + 0.02, p.y + s * big, p.z - 0.10), (p.x, p.y + s * big * 1.05, p.z * 0.45), (p.x - 0.05, p.y + s * big * 0.55, 0.0)], 0.045, 0.018, bone, 14)
    skull = hold((-0.55, -0.32, 0.20)); skull.rotation_euler = (0.1, 0, -0.35); ball((0, 0, 0.12), 0.24, bone, skull, 0.85); s2 = ball((0, -0.24, 0.02), 0.16, bone, skull, 0.65); s2.scale = (0.85, 1.5, 1); [ball((s * 0.10, -0.17, 0.16), 0.065, mat('20180f'), skull, n=10) for s in (-1, 1)]; [ball((s * 0.10, -0.205, 0.16), 0.032, pulse(mat('7dff4a', glow=4.0), 2, 6), skull, n=8) for s in (-1, 1)]; [rope([(s * 0.14, 0.08, 0.26), (s * 0.28, 0.2, 0.42), (s * 0.36, 0.16, 0.62)], 0.05, 0.008, bone, 10, skull) for s in (-1, 1)]; [lathe([(0.004, -0.09), (0.022, 0)], bone, (0.04 * k - 0.1, -0.44 + 0.02 * abs(k - 2.5), -0.05), 6, parent=skull) for k in range(6)]
    pond(I.at(292, 0.60), 0.36, pool_mat('1c6a3a', '58c860', 'e8ffb0', 4.0, 0.35), mat('7a7a5a', top='6fb040'), stones=14, seed=6); [setattr(drum((x, y, 0.05), 0.07, 0.07, 0.012, mat('3fae4a'), 12), 'name', 'lily') for x, y in ((0.32, -0.62), (0.55, -0.72), (0.20, -0.78))]; ball((0.55, -0.72, 0.09), 0.04, mat('ffa0d0', glow=0.6), n=8)
    leafy(I.at(20, 0.86), 1.15, green, '6a4a2c', 5); leafy(I.at(345, 0.90), 0.62, green[1:], '6a4a2c', 6); bare_tree(I.at(196, 0.90), 0.95, '6a4a2c', 9, green)
    for i, (w, k) in enumerate(((215, 0.90), (228, 0.62), (325, 0.72), (338, 0.62), (258, 0.90))): shroom(I.at(w, k), 0.24 + 0.05 * (i % 3), ['e04a3a', 'e8a040'][i % 2])
    for i in range(34): x, y, z = I.at(188 + i * 5.1, 0.80 + 0.17 * ((i * 7) % 5) / 5); p = hold((x, y, 0)); [thing([(-0.018, 0, 0), (0.018, 0, 0), (0.06 * s, 0, 0.17 + 0.05 * (i % 2))], [(0, 1, 2)], mat(['6fd040', '4fa838'][i % 2]), parent=p) for s in (-1, 0, 1)]; sway(p, 0.18, 1, i * 0.08)
    for i in range(13): w = 186 + 14 * i; x, y, _ = I.at(w, 1.02); g = 0.55 + 0.65 * abs(math.sin(i * 2.7)); p = hold((x, y, -0.08)); rope([(0, 0, 0), (0.06, -0.04, -g * 0.4), (-0.05, 0.03, -g * 0.7), (0.05, 0.02, -g)], 0.035 if i % 2 else 0.05, 0.010, wood if i % 3 == 0 else mat('5fa83a'), 14, p, 7, 0.1); sway(p, 0.07, 1, i / 13)
    model('monsters/Frog', I.at(313, 0.86), 0.30, 0.1, 'Jump', 1); around(flutter('8fe8ff', 0.10), 3, (0.5, -0.2, 0.85), 0.85, 0.15)
    drift(24, lambda g: (g.uniform(-1.7, 1.7), g.uniform(-0.9, 0.6), 0.1), 1.3, 0.024, mat('e8ff6a', glow=4.5), 4, 1, 0.28)
    return dict(key=(1.0, 0.96, 0.8), fill=(0.62, 0.82, 0.9))


ALL = [rift, glacial, oasis, crystals, draconic, aviary, shadows, gardens, clockwork, spectral, king, deepwood]

if __name__ == '__main__':
    out, size, frames, *which = sys.argv[sys.argv.index('--') + 1:]
    import bpy
    for i in map(int, which or range(12)):
        start(); studio(int(size), **ALL[i]())
        for f in range(int(frames)):
            pose(f / int(frames)); bpy.context.scene.render.filepath = f'{out}/{i}/{f:02}.png'; bpy.ops.render.render(write_still=True)
        print('DONE', i, ALL[i].__name__, flush=True)
