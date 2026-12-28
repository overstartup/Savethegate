"""Stage 1, Abyssal Rift: the six enemies after the drawings in game/assets/sprites/anim, and the sea floor's props."""
import json, os, sys
from clay import *

HERE = os.path.dirname(os.path.abspath(__file__))
MAN = {k: list(p) for k, p in json.load(open(f'{HERE}/../assets/heroes/rest.json')).items()}


def crab():
    B = {'root': [None, [0, .62, 0]]}
    for s, x in (('l', 1), ('r', -1)):
        B[f'eye_{s}'] = ['root', [.15 * x, .82, .34]]; B[f'arm_{s}'] = ['root', [.42 * x, .66, .3]]
        B[f'claw_{s}'] = [f'arm_{s}', [.82 * x, .78, .52]]; B[f'thumb_{s}'] = [f'claw_{s}', [.76 * x, 1.12, .62]]
        for i, z in enumerate((.22, -.05, -.32)):
            B[f'leg{i}_{s}'] = ['root', [.42 * x, .52, z]]; B[f'shin{i}_{s}'] = [f'leg{i}_{s}', [.86 * x, .66, z * 1.5]]
    c = Clay('crab', B)
    shell = lambda p: mix(rgb('8e1628'), rgb('d3303a'), step(.62, .92, p[:, 1]) * (0.75 + 0.25 * np.sin(p[:, 0] * 16) * np.sin(p[:, 2] * 14)))
    belly = lambda p: mix(rgb('d8562c'), rgb('f58a48'), step(.3, .62, p[:, 1])) * (1 - .3 * (np.abs(np.sin((p[:, 1] - .3 - .25 * p[:, 0] ** 2) * 24)) < .16))[:, None]
    c.lump(.03, .06, 1900)
    c.add(ball((0, .58, .02), (.56, .33, .45)), belly)
    c.add(bumpy(ball((0, .74, -.03), (.62, .19, .48)), .008, 22), shell, shine=.6)
    for x in (.18, .38): c.add(ball((x, .9 - x * .12, -.02 - x * .3), .075), 'e2505a', both=True, shine=.6)
    c.lump(.016, .02, 360)
    c.add(limb((.13, .8, .33), (.17, 1.04, .4), .045, .035), 'c9452f', 'eye_l', both=True)
    c.lump(.016, .01, 500)
    c.add(ball((.175, 1.12, .41), (.085, .115, .085)), lambda p: mix(rgb('1a3c50'), rgb('35d3c9'), step(.03, .05, np.hypot(np.abs(p[:, 0]) - .185, p[:, 1] - 1.12))), 'eye_l', shine=1, glow=.35, both=True)
    big = lambda p: mix(rgb('7c1226'), rgb('dc3338'), step(.75, 1.35, p[:, 1]))
    c.lump(.028, .05, 1500)
    c.add(limb((.42, .64, .28), (.8, .76, .5), .1, .13), 'e06a34', 'arm_l', both=True)
    c.add(ball((.86, 1.02, .58), (.2, .3, .17), turn(z=-8)), big, 'claw_l', shine=.7, both=True)
    c.add(rope([(.93, 1.15, .6), (.95, 1.42, .64), (.8, 1.62, .68), (.62, 1.68, .72)], .18, .02, .8), big, 'claw_l', shine=.7, both=True)
    c.lump(.026, .03, 700)
    c.add(rope([(.76, 1.08, .64), (.6, 1.2, .7), (.58, 1.42, .73)], .12, .018, .8), 'b9242f', 'thumb_l', shine=.7, both=True)
    c.lump(.014, .012, 600)
    for q, r in (((1.045, 1.2, .67), .05), ((1.02, 1.05, .7), .036), ((.94, 1.12, .75), .044), ((1.05, 1.36, .69), .034), ((.96, .95, .73), .03)):
        c.add(ball(q, (r, r * 1.1, r * .75)), 'ffd9d2', 'claw_l', both=True)
    for t, q in enumerate(((.85, 1.34, .66), (.84, 1.44, .67), (.78, 1.54, .69))): c.add(ball(q, .035), 'f2b7a0', 'claw_l', both=True)
    c.lump(.022, .025, 2300)
    for i, z in enumerate((.22, -.05, -.32)):
        k = z * 1.5; f = z * 2.1
        c.add(limb((.4, .5, z), (.86, .66, k), .085, .08), 'e8682f', f'leg{i}_l', both=True)
        c.add(limb((.86, .66, k), (1.04, .34, (k + f) / 2), .085, .07), 'd9482c', f'shin{i}_l', both=True)
        c.add(limb((1.05, .32, (k + f) / 2), (1.12, .015, f), .066, .012), '6d1024', f'shin{i}_l', both=True)
    return c


def jelly():
    B = {'root': [None, [0, 1.3, 0]], 'bell': ['root', [0, 1.3, 0]]}
    ring = [(i, 2 * np.pi * (i + .5) / 9) for i in range(9)]; arms = [(i, 2 * np.pi * i / 4 + .4) for i in range(4)]
    for kind, places, r, drop in (('t', ring, .4, .24), ('a', arms, .13, .22)):
        for i, a in places:
            for j in range(4): B[f'{kind}{i}_{j}'] = ['root' if j == 0 else f'{kind}{i}_{j - 1}', [r * np.sin(a), 1.12 - j * drop, r * np.cos(a)]]
    c = Clay('jelly', B)
    def skin(p):
        h = p[:, 1]; a = np.arctan2(p[:, 0], p[:, 2]); col = mix(rgb('5a2cc0'), rgb('25b4d0'), step(1.18, 1.62, h))
        heart = step(.12, .0, np.abs(h - 1.36 - .1 * np.cos(a * 4)) - .02) * .85
        vein = step(.12, .02, np.abs(np.sin(a * 4 + h * 5))) * step(1.75, 1.4, h) * .7
        return mix(mix(col, rgb('ee5be8'), heart), rgb('b8fbff'), vein)
    dome = cut(ball((0, 1.22, 0), (.58, .56, .58)), ball((0, 1.02, 0), (.5, .42, .5)))
    c.lump(.032, .05, 2000)
    c.add(dome, skin, 'bell', glow=.12, shine=1)
    for i in range(12):
        a = 2 * np.pi * i / 12; c.add(ball((.52 * np.sin(a), 1.1, .52 * np.cos(a)), (.13, .09, .13)), '8a48e0', 'bell', glow=.12, shine=1)
    c.lump(.02, .02, 500)
    for s in (1, -1): c.add(ball((.19 * s, 1.34, .53), (.075, .105, .05), turn(x=-12, y=20 * s)), 'f4ffff', 'bell', glow=1)
    c.lump(.012, .01, 160)
    for s in (1, -1): c.add(ball((.185 * s, 1.33, .575), (.036, .06, .03)), '1a1050', 'bell', shine=1)
    def chain(kind, i, drop):
        def f(p):
            t = np.clip((1.12 - p[:, 1]) / drop, 0, 3); j = np.minimum(t.astype(int), 2); u = t - j
            w = {f'{kind}{i}_{n}': np.zeros(len(p)) for n in range(4)}
            for n in range(4): w[f'{kind}{i}_{n}'] = np.clip(1 - np.abs(t - n), 0, 1)
            return w
        return f
    c.lump(.02, .015, 3400)
    for i, a in ring:
        s = np.array([np.sin(a), 0, np.cos(a)])
        c.add(rope([s * .4 + v(0, 1.14, 0), s * .47 + v(0, .85, 0), s * .4 + v(0, .55, 0), s * .46 + v(0, .22 + .06 * (i % 3), 0)], .036, .014), lambda p: mix(rgb('e08cff'), rgb('49c9f5'), step(.3, 1.0, p[:, 1])), chain('t', i, .24), glow=.45)
    for i, a in arms:
        s = np.array([np.sin(a), 0, np.cos(a)]); side = np.array([np.cos(a), 0, -np.sin(a)])
        c.add(rope([s * .13 + v(0, 1.2, 0)] + [s * .13 + side * .05 * (-1) ** k + v(0, 1.05 - k * .15, 0) for k in range(6)], .1, .02, 1.3, 24), lambda p: mix(rgb('49d6f5'), rgb('ee5be8'), step(.4, 1.0, p[:, 1])), chain('a', i, .22), glow=.5)
    return c


def lanternfin():
    B = {'root': [None, [0, 1.15, 0]], 'jaw': ['root', [0, 1.02, .1]], 'tail1': ['root', [0, 1.15, -.35]], 'tail2': ['tail1', [0, 1.17, -.65]], 'tailfin': ['tail2', [0, 1.18, -.9]],
         'fin_l': ['root', [.33, 1.15, -.02]], 'fin_r': ['root', [-.33, 1.15, -.02]], 'lure1': ['root', [0, 1.55, .15]], 'lure2': ['lure1', [0, 1.95, .35]]}
    c = Clay('lanternfin', B)
    def skin(p):
        col = mix(rgb('493a78'), rgb('2a93a5'), step(.85, 1.35, p[:, 1])); s = np.sin(p[:, 2] * 38) * np.sin(p[:, 1] * 38 + p[:, 2] * 12)
        return mix(col, rgb('7ff0e2'), (s > .8) * step(1.1, 1.3, p[:, 1]) * .8)
    body = lambda p: {'root': step(-.6, -.25, p[:, 2]), 'tail1': 1 - step(-.6, -.25, p[:, 2])}
    mouth = ball((0, 1.02, .52), (.33, .2, .42), turn(x=-14))
    c.lump(.028, .09, 3000)
    c.add(cut(ball((0, 1.2, .06), (.42, .42, .5)), mouth), skin, body, shine=.6)
    c.add(ball((0, 1.36, .3), (.33, .17, .3), turn(x=-16)), skin, shine=.6)
    c.add(limb((0, 1.18, -.25), (0, 1.17, -.62), .3, .15), skin, body, shine=.6)
    c.add(limb((0, 1.17, -.6), (0, 1.18, -.92), .15, .07), skin, 'tail2', shine=.6)
    c.lump(.026, .06, 1300)
    c.add(cut(ball((0, .93, .28), (.37, .2, .46), turn(x=-8)), ball((0, 1.08, .34), (.3, .17, .42))), lambda p: mix(rgb('5a4a94'), rgb('3a7f9e'), step(.8, 1.0, p[:, 1])), 'jaw', shine=.6)
    c.lump(.028, .02, 260); c.add(ball((0, 1.04, .22), (.28, .1, .34)), 'c0407a', 'jaw')
    c.lump(.014, .008, 1500)
    for i, a in enumerate(np.radians([-68, -48, -29, -10, 10, 29, 48, 68])):
        x, z = .29 * np.sin(a), .3 + .4 * np.cos(a); L = .2 if i % 2 else .14
        c.add(limb((x, 1.23, z - .03), (x * 1.02, 1.23 - L, z + .02), .034, .004), 'f4f0d8'); c.add(limb((x * 1.05, .98, z - .03), (x * 1.08, .98 + L * 1.1, z + .03), .034, .004), 'f4f0d8', 'jaw')
    c.lump(.018, .01, 700); c.add(ball((.3, 1.4, .33), .115), lambda p: mix(rgb('0c2a40'), rgb('b8fff0'), step(.035, .05, np.hypot(p[:, 1] - 1.4, p[:, 2] - .37))), glow=.6, shine=1, both=True)
    c.add(ball((.27, 1.47, .3), (.13, .07, .13), turn(z=-25)), '256f86', both=True)
    c.fin([(0, 1.55, .12), (0, 1.58, -.1), (0, 1.42, -.42)], [(0, 1.85, .1), (0, 1.98, -.25), (0, 1.7, -.65)], '1c8f98', '5ff0dc', 'root', 5, .25)
    c.fin([(.36, 1.27, .02), (.38, 1.15, -.06), (.36, 1.02, -.04)], [(.85, 1.75, -.35), (1.02, 1.35, -.5), (.8, .95, -.45)], '6a4c86', 'c8a4c4', 'fin_l', 5, .08, both=True)
    c.fin([(0, 1.26, -.88), (0, 1.18, -.93), (0, 1.1, -.88)], [(0, 1.62, -1.3), (0, 1.2, -1.28), (0, .78, -1.3)], '34508e', '7ab4d8', 'tailfin', 5, .12)
    c.lump(.016, .01, 500)
    c.add(rope([(0, 1.55, .15), (0, 1.8, .16), (0, 1.97, .38), (0, 1.9, .68)], .04, .02), '3a8ea0', lambda p: {'lure1': 1 - step(1.8, 2.0, p[:, 1] + p[:, 2] * .4), 'lure2': step(1.8, 2.0, p[:, 1] + p[:, 2] * .4)})
    c.lump(.02, .02, 400); c.add(ball((0, 1.8, .74), (.09, .13, .09)), 'fff7a8', 'lure2', glow=1); c.add(ball((0, 1.92, .7), .05), '7ff5e8', 'lure2', glow=1)
    return c


def turtle():
    B = {'root': [None, [0, .8, 0]], 'neck': ['root', [0, .8, .6]], 'head': ['neck', [0, .92, .95]], 'jaw': ['head', [0, .82, 1.0]], 'tail': ['root', [0, .62, -.75]]}
    for s, x in (('l', 1), ('r', -1)):
        for i, z in enumerate((.5, -.5)): B[f'leg{i}_{s}'] = ['root', [.5 * x, .66, z]]; B[f'shin{i}_{s}'] = [f'leg{i}_{s}', [.8 * x, .46, z * 1.12 + .04]]
    c = Clay('turtle', B); r = np.random.default_rng(4)
    seeds = np.array([[0, 0]] + [[.36 * np.sin(a), .4 * np.cos(a)] for a in np.arange(6) * np.pi / 3] + [[.72 * np.sin(a), .8 * np.cos(a)] for a in np.arange(10) * np.pi / 5 + .3])
    def cell(p):
        d = np.sort(np.linalg.norm(p[:, None, [0, 2]] - seeds[None], axis=2), 1); return d[:, 1] - d[:, 0]
    dome = ball((0, .82, -.02), (.82, .56, .9))
    plates = (lambda p: dome[0](p) - .05 * step(.0, .09, cell(p))), dome[1] - .06, dome[2] + .06
    skin = lambda p: mix(rgb('1e6a58'), rgb('4bb88a'), step(.2, 1.0, p[:, 1]) * .7 + .3 * (np.sin(p[:, 0] * 40) * np.sin(p[:, 1] * 37) * np.sin(p[:, 2] * 41) > .2))
    c.lump(.034, .02, 3600); c.add(cut(plates, block((0, .2, 0), (2, .5, 2))), lambda p: mix(rgb('20332f'), rgb('4e7568'), step(.0, .1, cell(p)) * step(.6, 1.35, p[:, 1])), shine=.5)
    ring = lambda p: np.hypot(np.hypot(p[:, 0] / .92, p[:, 2]) - .93, (p[:, 1] - .73) * 1.0) - .095
    c.lump(.032, .02, 1200); c.add((ring, v(-1.05, .55, -1.12), v(1.05, .9, 1.12)), lambda p: mix(rgb('8a7a52'), rgb('d8c68c'), step(.66, .82, p[:, 1])) * (1 - .4 * (np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 8)) < .1))[:, None], shine=.5)
    c.lump(.04, .04, 700); c.add(ball((0, .62, 0), (.74, .24, .82)), 'c9b880')
    coral = lambda base: (lambda p: mix(rgb('a83232'), rgb('ff8a62'), np.clip((p[:, 1] - base) / .38, 0, 1)))
    c.lump(.024, .05, 2600)
    for x, z, h in ((0, .1, .5), (0, -.38, .6), (.34, -.12, .42), (.32, .4, .32), (.36, -.55, .4), (0, .55, .3), (.62, .12, .3), (.64, -.35, .3)):
        y = .82 + .56 * np.sqrt(max(1 - (x / .82) ** 2 - ((z + .02) / .9) ** 2, 0)) - .03
        tip = v(x * 1.35, y + h, z * 1.2 - .08); a = v(x, y, z)
        both = x > 0
        c.add(limb(a, tip, .12 if h > .35 else .09, .008), coral(y), shine=.5, both=both)
        if h > .35: c.add(limb(a + (tip - a) * .3, a + (tip - a) * .3 + v(.16, .2, .05), .06, .008), coral(y), shine=.5, both=both)
    c.lump(.03, .08, 2200)
    c.add(limb((0, .74, .55), (0, .92, .98), .27, .22), skin, lambda p: {'root': 1 - step(.55, .8, p[:, 2]), 'neck': step(.55, .8, p[:, 2])})
    c.add(ball((0, 1.0, 1.12), (.25, .21, .3)), skin, 'head'); c.add(ball((0, .97, 1.36), (.15, .13, .17)), skin, 'head')
    c.add(limb((0, .95, 1.46), (0, .84, 1.53), .07, .012), 'd8c68c', 'head')
    c.add(limb((.1, 1.12, 1.33), (.2, 1.17, 1.08), .05, .07), skin, 'head', both=True)
    c.lump(.026, .05, 600); c.add(ball((0, .83, 1.2), (.19, .075, .25), turn(x=8)), lambda p: mix(rgb('c9b880'), rgb('8c2a44'), step(.84, .87, p[:, 1])), 'jaw')
    c.lump(.016, .01, 360); c.add(ball((.17, 1.05, 1.31), (.05, .045, .06)), '9dfff0', 'head', glow=1, both=True)
    c.lump(.016, .012, 600)
    for x, y, z in ((.2, 1.17, 1.0), (.12, 1.21, 1.12), (.25, 1.02, 1.02)): c.add(limb((x, y - .03, z), (x * 1.35, y + .13, z - .08), .045, .005), 'f0704e', 'head', both=True)
    c.lump(.03, .07, 4200)
    for i, z in enumerate((.5, -.5)):
        k = z * 1.12 + .04; f = z * 1.12 + .1
        c.add(limb((.46, .64, z), (.8, .48, k), .22, .19), skin, f'leg{i}_l', both=True); c.add(limb((.8, .48, k), (.86, .16, f), .2, .16), skin, f'shin{i}_l', both=True)
        c.add(ball((.87, .09, f + .07), (.19, .1, .22)), skin, f'shin{i}_l', both=True)
    c.add(rope([(0, .62, -.7), (0, .5, -1.0), (0, .55, -1.3)], .17, .02), skin, 'tail')
    c.lump(.016, .012, 1300)
    for i, z in enumerate((.5, -.5)):
        f = z * 1.12 + .1
        for x in (.76, .87, .98): c.add(limb((x, .08, f + .22), (x + (x - .87) * .3, .015, f + .37), .045, .006), 'f2e6bc', f'shin{i}_l', both=True)
        c.add(limb((.93, .5, f - .04), (1.12, .68, f - .1), .07, .008), 'e8603f', f'shin{i}_l', both=True)
    return c


def man(name):
    return Clay(name, {k: [None, p] for k, p in MAN.items() if not any(s in k for s in ('index', 'middle', 'ring', 'pinky', 'thumb', 'leaf'))})


def fist(c, col, r, side='l'):
    """A closed hand around the weapon's grip."""
    x = .8 if side == 'l' else -.8
    c.add(ball((x, 1.44, -.055), (r * 1.15, r, r)), col, f'hand_{side}')
    for k in range(4): c.add(ball((x + (.05 if x > 0 else -.05), 1.4, -.055 + (k - 1.5) * r * .5), (r * .5, r * .42, r * .3)), col, f'hand_{side}')


def pirate():
    c = man('pirate'); bone = lambda p: mix(rgb('b9b48c'), rgb('f3eed2'), step(-.4, .5, np.sin(p[:, 0] * 30) * np.sin(p[:, 1] * 26)))
    coat = lambda p: mix(rgb('235450'), rgb('46948a'), step(.6, 1.5, p[:, 1])); trim = 'b99a4c'
    legs = lambda p: {'thigh_l': step(-.06, .06, p[:, 0]) * step(1.0, .72, p[:, 1]), 'thigh_r': step(.06, -.06, p[:, 0]) * step(1.0, .72, p[:, 1]), 'pelvis': 1 - step(1.0, .72, p[:, 1])}
    skull = cut(ball((0, 1.75, .02), (.155, .17, .17)), ball((.062, 1.74, .175), (.05, .056, .07)), ball((-.062, 1.74, .175), (.05, .056, .07)), ball((0, 1.675, .2), (.022, .035, .05)))
    c.lump(.014, .025, 1700); c.add(skull, bone, 'Head'); c.add(ball((0, 1.62, .07), (.1, .06, .1)), bone, 'Head')
    c.add(ball((.1, 1.69, .11), (.045, .03, .05)), bone, 'Head', both=True)
    c.lump(.012, .004, 500)
    for x in (-.06, -.03, 0, .03, .06): c.add(block((x, 1.625, .165 - x * x * 5), (.013, .03, .012), .006), 'fffbe6', 'Head')
    c.lump(.014, .004, 200); c.add(ball((.062, 1.74, .125), .026), '7dffd0', 'Head', glow=1, both=True)
    hat = lambda p: mix(rgb('252b3a'), rgb('4c566e'), step(1.8, 2.05, p[:, 1]))
    c.lump(.02, .03, 1500); c.add(ball((0, 1.93, -.04), (.18, .14, .18), turn(x=-24)), hat, 'Head')
    def brim(p):
        q = (p - [0, 1.9, -.03]) @ turn(x=-24); a = np.arctan2(q[:, 0], q[:, 2]); R = np.hypot(q[:, 0], q[:, 2]); lift = .13 * step(.16, .33, R) * (.55 + .45 * np.cos(a * 3 + np.pi)); 
        return np.maximum(np.abs(q[:, 1] - lift) - .022, R - .33 - .03 * np.cos(3 * a + np.pi)) * .7
    c.add((brim, v(-.4, 1.65, -.45), v(.4, 2.25, .4)), lambda p: mix(hat(p), rgb(trim), step(.3, .325, np.hypot(p[:, 0], p[:, 2]))), 'Head')
    c.lump(.012, .01, 300); c.add(ball((0, 1.98, .135), (.045, .045, .02)), 'e8e2c4', 'Head'); c.add(limb((-.07, 1.94, .15), (.07, 2.02, .12), .012, .012), 'e8e2c4', 'Head')
    c.lump(.016, .01, 600)
    for x, z, k in ((.12, -.1, 0), (-.13, -.08, 1), (.02, -.15, 2), (-.16, .02, 3)): c.add(rope([(x, 1.8, z), (x * 1.25, 1.62, z - .03), (x * 1.5, 1.45, z)], .035, .008), '4f7f34', 'Head')
    c.lump(.018, .02, 1000)
    c.add(limb((0, 1.0, -.03), (0, 1.55, -.03), .045, .04), bone, {'spine_01': .5, 'spine_03': .5})
    for y, w in ((1.18, .11), (1.25, .13), (1.32, .14), (1.39, .13)): c.add(rope([(0, y - .03, .13), (w * .8, y, .1), (w * 1.1, y + .03, -.02), (.02, y + .04, -.07)], .022, .018), bone, 'spine_03', both=True)
    c.lump(.026, .04, 3600)
    body = cut(ball((0, 1.27, -.04), (.25, .32, .19)), ball((0, 1.28, .16), (.1, .3, .2)))
    c.add(body, coat, lambda p: {'spine_01': step(1.25, 1.1, p[:, 1]), 'spine_03': 1 - step(1.25, 1.1, p[:, 1])})
    c.add(limb((.19, 1.46, -.05), (.45, 1.455, -.07), .11, .085), coat, 'upperarm_l', both=True); c.add(limb((.45, 1.455, -.07), (.62, 1.455, -.068), .08, .105), coat, 'lowerarm_l', both=True)
    def skirt(p):
        t = np.clip((1.06 - p[:, 1]) / .58, 0, 1); a = np.arctan2(p[:, 0], p[:, 2]); R = np.hypot(p[:, 0], (p[:, 2] + .03) * 1.15); w = .2 + .17 * t + .02 * np.sin(a * 7) * t
        low = .5 + .05 * np.sin(a * 11) + .03 * np.sin(a * 23)
        return np.maximum.reduce([np.abs(R - w) - .022, low - p[:, 1], p[:, 1] - 1.08, .1 + .13 * t - np.where(p[:, 2] > 0, np.abs(p[:, 0]), 9)]) * .75
    c.add((skirt, v(-.45, .4, -.45), v(.45, 1.1, .45)), coat, legs)
    c.lump(.018, .015, 1000)
    c.add(limb((.6, 1.455, -.068), (.66, 1.455, -.066), .112, .118), 'b99a4c', 'lowerarm_l', both=True); c.add(rope([(.06, 1.56, .1), (.13, 1.4, .17), (.12, 1.2, .16)], .03, .02), trim, 'spine_03', both=True)
    c.add(tube((0, 1.05, -.03), .215, .035, .015), '5a3420', 'pelvis'); c.add(block((0, 1.05, .19), (.05, .045, .02), .01), 'e0b84c', 'pelvis')
    c.lump(.02, .03, 700); c.add(ball((.25, 1.53, -.05), (.13, .06, .12)), 'c8c4a0', 'upperarm_l', both=True)
    for k in range(5): a = k * 1.256; c.add(limb((-.27, 1.6, -.02), (-.27 + .12 * np.sin(a), 1.585, -.02 + .12 * np.cos(a)), .042, .014), 'a04fe0', 'upperarm_r')
    c.lump(.016, .015, 700); fist(c, bone, .05, 'l'); fist(c, bone, .05, 'r'); c.add(limb((.66, 1.455, -.066), (.77, 1.445, -.06), .026, .03), bone, 'hand_l', both=True)
    pants = lambda p: mix(rgb('4a4034'), rgb('84705a'), step(.4, .95, p[:, 1]))
    c.lump(.022, .03, 1500); c.add(ball((0, .97, -.04), (.17, .12, .13)), pants, 'pelvis')
    c.add(limb((.11, .96, -.036), (.114, .56, -.036), .095, .085), pants, 'thigh_l', both=True); c.add(limb((.114, .56, -.036), (.114, .43, -.05), .08, .095), pants, 'calf_l', both=True)
    c.lump(.016, .015, 600); c.add(limb((.114, .44, -.05), (.114, .1, -.08), .03, .034), bone, 'calf_l'); c.add(ball((.114, .05, -.01), (.05, .04, .13)), bone, 'foot_l')
    c.lump(.02, .03, 800); c.add(limb((-.114, .4, -.05), (-.114, .1, -.085), .085, .07), '6a4026', 'calf_r'); c.add(ball((-.114, .06, 0), (.075, .06, .15)), '53301c', 'foot_r'); c.add(limb((-.114, .42, -.05), (-.114, .36, -.055), .11, .1), '8a5834', 'calf_r')
    steel = lambda p: mix(rgb('9fb0b4'), rgb('b0623c'), step(.1, .6, np.sin(p[:, 2] * 19) * np.sin(p[:, 0] * 41 + p[:, 2] * 9)))
    def blade(p): # a cutlass along +z from the right hand
        z = p[:, 2] - .08; t = np.clip(z / .85, 0, 1); mid = -.81 - .2 * t ** 2; w = (.055 + .06 * np.sin(np.clip(t, 0, 1) * 2.6)) * np.clip((1 - t) * 6, 0, 1) + .002
        return np.maximum.reduce([np.abs(p[:, 0] - mid) - w, np.abs(p[:, 1] - 1.423) - .016, -z, z - .85]) * .8
    c.lump(.014, .01, 700); c.add((blade, v(-1.2, 1.38, .05), v(-.65, 1.47, .98)), steel, 'hand_r', shine=.9)
    c.lump(.014, .02, 600); c.add(limb((-.81, 1.423, -.2), (-.81, 1.423, .07), .024, .024), '4a2a1a', 'hand_r'); c.add(ball((-.81, 1.423, .07), (.1, .07, .03)), 'c06a4a', 'hand_r', shine=.8); c.add(rope([(-.9, 1.423, .07), (-.95, 1.423, -.07), (-.83, 1.423, -.2)], .022, .022), 'c06a4a', 'hand_r', shine=.8)
    iron = lambda p: mix(rgb('3c4450'), rgb('a05a3e'), step(.3, .7, np.sin(p[:, 1] * 31) * np.sin(p[:, 2] * 27)))
    c.lump(.018, .02, 1000); c.add(limb((.81, 1.423, -.42), (.81, 1.423, .38), .03, .035), iron, 'hand_l', shine=.7); c.add(limb((.62, 1.423, -.3), (1.0, 1.423, -.3), .028, .028), iron, 'hand_l', shine=.7)
    c.add(rope([(.48, 1.423, .1), (.6, 1.423, .33), (.81, 1.423, .42), (1.02, 1.423, .33), (1.14, 1.423, .1)], .035, .035), iron, 'hand_l', shine=.7)
    for x in (.48, 1.14): c.add(limb((x, 1.423, .17), (x + (.04 if x > .8 else -.04), 1.423, .0), .06, .006), iron, 'hand_l', shine=.7)
    return c


def kraken():
    c = man('kraken'); skin = lambda p: mix(rgb('16606e'), rgb('3cd0c0'), step(-.2, .7, np.sin(p[:, 0] * 11 + 1) * np.sin(p[:, 1] * 9) * np.sin(p[:, 2] * 10 + 1)))
    steel = lambda p: mix(rgb('1f6670'), rgb('48b8b0'), step(-.5, .6, np.sin(p[:, 0] * 14) + np.sin(p[:, 1] * 17))); gold = 'f0b83c'
    head = lambda p: mix(rgb('1d5c86'), rgb('3cc4c8'), step(1.55, 1.98, p[:, 1]) * .8 + .2 * (np.sin(p[:, 0] * 45) * np.sin(p[:, 1] * 45) * np.sin(p[:, 2] * 45) > .3))
    # head: a big octopus skull with a beard of arms
    c.lump(.022, .07, 3600)
    c.add(ball((0, 1.86, -.02), (.25, .27, .26)), head, 'Head', shine=.6); c.add(ball((.12, 1.7, .14), (.1, .07, .08)), head, 'Head', both=True)
    c.add(limb((.04, 1.835, .235), (.2, 1.9, .17), .036, .045), '123a55', 'Head', both=True)
    for i, (x, l, o) in enumerate(((.0, .52, .1), (.075, .56, .09), (.15, .5, .05), (.215, .38, .0))):
        c.add(rope([(x, 1.66, .15), (x * 1.4, 1.52, .29 - o * .1), (x * 1.75 + .02 * (i % 2), 1.7 - l * .7, .31 + o * .2), (x * 1.6 - .04, 1.7 - l, .27 + o)], .062, .018), head, lambda p: {'Head': step(1.3, 1.55, p[:, 1]), 'spine_03': 1 - step(1.3, 1.55, p[:, 1])}, shine=.6, both=x > 0)
    c.add(rope([(.2, 1.92, -.1), (.42, 1.98, -.12), (.52, 1.8, -.08), (.44, 1.64, -.03), (.38, 1.72, .0)], .085, .02), head, 'Head', shine=.6, both=True)
    c.lump(.016, .01, 300); c.add(ball((.115, 1.785, .235), (.062, .042, .045), turn(z=18)), 'ffe95a', 'Head', glow=1, both=True)
    crown = lambda p: mix(rgb('171226'), rgb('5a4a78'), step(1.95, 2.35, p[:, 1]))
    c.lump(.02, .03, 1700); c.add(tube((0, 1.96, -.02), .275, .05, .02, turn(x=-8), .225), crown, 'Head', shine=.7)
    c.add(limb((0, 1.95, .24), (0, 2.32, .2), .06, .006), crown, 'Head', shine=.7)
    c.add(rope([(.18, 1.98, .16), (.3, 2.12, .15), (.27, 2.34, .1)], .06, .008), crown, 'Head', shine=.7, both=True); c.add(rope([(.27, 1.98, -.05), (.36, 2.1, -.08), (.33, 2.25, -.12)], .045, .006), crown, 'Head', shine=.7, both=True)
    c.lump(.014, .01, 160); c.add(ball((0, 1.98, .275), (.035, .055, .025)), 'ffd23c', 'Head', glow=.9)
    # body
    torso = lambda p: {'pelvis': step(1.12, .98, p[:, 1]), 'spine_01': step(1.35, 1.15, p[:, 1]) * (1 - step(1.12, .98, p[:, 1])), 'spine_03': step(1.15, 1.35, p[:, 1])}
    c.lump(.03, .08, 2400); c.add(ball((0, 1.38, -.04), (.36, .27, .25)), steel, torso, shine=.6); c.add(ball((0, 1.12, -.01), (.29, .2, .24)), steel, torso, shine=.6); c.add(ball((0, .98, -.02), (.25, .13, .2)), '2a4a5c', 'pelvis')
    c.lump(.028, .06, 3000)
    c.add(limb((.24, 1.46, -.06), (.46, 1.455, -.07), .16, .13), skin, 'upperarm_l', both=True); c.add(limb((.46, 1.455, -.07), (.66, 1.455, -.066), .13, .115), skin, 'lowerarm_l', both=True)
    c.lump(.028, .06, 1500, apart=True); c.add(limb((.13, .97, -.036), (.12, .56, -.036), .135, .11), '2f5a6e', 'thigh_l', both=True); c.add(limb((.115, .54, -.036), (.114, .2, -.07), .11, .09), '28505f', 'calf_l', both=True)
    c.lump(.024, .04, 1300, apart=True); c.add(ball((.13, .08, .02), (.11, .08, .19)), '24404e', 'foot_l', both=True); c.add(ball((.115, .53, .06), (.1, .1, .07)), steel, 'calf_l', shine=.7, both=True); c.add(limb((.114, .38, -.05), (.114, .32, -.055), .13, .125), '3fae98', 'calf_l', both=True)
    c.lump(.022, .025, 1800); c.add(ball((.33, 1.54, -.06), (.21, .14, .21)), steel, 'upperarm_l', shine=.7, both=True); c.add(limb((.52, 1.455, -.07), (.66, 1.455, -.066), .15, .145), steel, 'lowerarm_l', shine=.7, both=True)
    c.add(tube((0, 1.04, -.02), .275, .045, .02), '6a4a2a', 'pelvis'); c.add(tube((0, 1.24, -.02), .3, .02, .015), gold, 'spine_01', shine=.9); c.add(ball((0, 1.04, .26), (.075, .075, .03)), gold, 'pelvis', shine=.9)
    c.lump(.02, .015, 900); c.add(block((0, .84, .2), (.12, .19, .022), .015, turn(x=-6)), steel, 'pelvis', shine=.7); c.add(block((0, .84, .222), (.06, .12, .012), .008, turn(x=-6)), '5ff0d8', 'pelvis', glow=.5)
    for x in (.24,): c.add(block((x, .84, .06), (.03, .16, .13), .015, turn(z=12)), steel, 'thigh_l', shine=.7, both=True)
    rock = lambda p: mix(rgb('c04a2c'), rgb('ff9a5c'), step(1.55, 1.9, p[:, 1]))
    c.lump(.018, .01, 1700)
    for x, z, h, l in ((.3, -.04, .32, 0), (.38, .03, .26, .05), (.24, -.12, .24, -.03), (.4, -.12, .22, .07), (.32, .08, .2, .02)): c.add(limb((x, 1.6, z), (x + l + .03, 1.62 + h, z * 1.3), .062, .012), rock, 'upperarm_l', shine=.8, glow=.12, both=True)
    for k in range(4): a = -1.2 + k * .8; c.add(limb((.6, 1.455 + .13 * np.cos(a), -.068 + .13 * np.sin(a)), (.68 + .03 * k, 1.455 + .27 * np.cos(a), -.068 + .27 * np.sin(a)), .045, .008), '7ff2dc', 'lowerarm_l', shine=.8, glow=.25, both=True)
    c.lump(.02, .02, 900); fist(c, skin, .1, 'l'); fist(c, skin, .1, 'r')
    def cape(p):
        t = np.clip((1.5 - p[:, 1]) / 1.1, 0, 1); z = -.28 - .16 * t + .035 * np.sin(p[:, 0] * 17) * t; low = .42 + .05 * np.sin(p[:, 0] * 31)
        return np.maximum.reduce([np.abs(p[:, 2] - z) - .02, np.abs(p[:, 0]) - .3 - .12 * t, low - p[:, 1], p[:, 1] - 1.55]) * .8
    c.lump(.028, .02, 900); c.add((cape, v(-.5, .3, -.55), v(.5, 1.6, -.2)), lambda p: mix(rgb('3fae98'), rgb('1f6058'), step(.45, .75, p[:, 1])), torso)
    # golden hammer along +z from the right hand
    wood = '2f6f74'; face = lambda p: mix(rgb('c07a18'), rgb('ffd755'), step(-.6, .5, np.sin(p[:, 0] * 22) * np.sin(p[:, 1] * 30)))
    c.lump(.018, .02, 500); c.add(limb((-.81, 1.423, -.35), (-.81, 1.423, .75), .035, .035), wood, 'hand_r', shine=.7); c.add(ball((-.81, 1.423, -.37), .06), gold, 'hand_r', shine=.9)
    c.lump(.024, .015, 1500); c.add(tube((-.81, 1.423, .78), .17, .24, .03, turn(z=90)), face, 'hand_r', shine=1); 
    for x in (-1.03, -.59): c.add(tube((x, 1.423, .78), .2, .045, .02, turn(z=90)), gold, 'hand_r', shine=1)
    return c


# ---- the sea floor

def column(name, height, broken):
    c = Clay(name); stone = lambda p: mix(rgb('2f6570'), rgb('86c4c0'), step(-.6, .8, np.sin(p[:, 0] * 4 + p[:, 1] * 3) + .5 * np.sin(p[:, 1] * 9 + p[:, 2] * 6)))
    def shaft(p):
        a = np.arctan2(p[:, 0], p[:, 2]); R = np.hypot(p[:, 0], p[:, 2]); top = height + (.25 * np.sin(p[:, 0] * 5 + 1) + .2 * np.sin(p[:, 2] * 6) if broken else 0)
        return np.maximum(R - .42 + .035 * np.abs(np.sin(a * 7)) + .03 * p[:, 1] / 4, np.maximum(p[:, 1] - top, .3 - p[:, 1])) * .85
    c.lump(.06, .02, 900); c.add((shaft, v(-.5, .25, -.5), v(.5, height + .5, .5)), stone)
    c.lump(.05, .02, 400); c.add(block((0, .12, 0), (.62, .12, .62), .04), stone); c.add(tube((0, .3, 0), .53, .09, .05), stone)
    if not broken: c.lump(.05, .02, 400); c.add(tube((0, height, 0), .5, .1, .05), stone); c.add(block((0, height + .2, 0), (.62, .13, .62), .04), stone)
    return c


def lintel():
    c = Clay('lintel'); stone = lambda p: mix(rgb('2f6570'), rgb('7fbcb8'), step(-.6, .8, np.sin(p[:, 0] * 4) + .5 * np.sin(p[:, 0] * 11)))
    c.lump(.07, .02, 700); c.add(bumpy(block((0, .3, 0), (2.3, .28, .55), .05), .02, 5), stone); c.add(block((0, .66, 0), (2.45, .1, .68), .04), stone); return c


def branch_coral(name, low, high, seed):
    c = Clay(name); r = np.random.default_rng(seed); col = lambda p: mix(rgb(low), rgb(high), step(.1, 1.3, p[:, 1])); c.lump(.035, .05, 1300)
    def grow(a, way, L, w, n):
        b = a + way * L; c.add(limb(a, b, w, w * .75), col, glow=.12, shine=.3)
        if n == 0: return
        for _ in range(3 if n > 1 else 2): d = way + r.normal(size=3) * [.75, .25, .75]; d[1] = abs(d[1]) + .25; grow(b, d / np.linalg.norm(d), L * .72, w * .72, n - 1)
    grow(v(0, -.05, 0), v(0, 1, 0), .42, .13, 3); return c


def tube_coral():
    c = Clay('tubes'); r = np.random.default_rng(3); c.lump(.035, .04, 1500)
    for k in range(9):
        a = k * 2.4; q = .13 * np.sqrt(k); x, z = q * np.sin(a) * 1.5, q * np.cos(a) * 1.5; h = 1.0 - .07 * k + r.random() * .2; R = .13 - .004 * k
        c.add(cut(limb((x * .5, 0, z * .5), (x * 1.25, h, z * 1.25), R * .75, R), limb((x * 1.2, h - .12, z * 1.2), (x * 1.4, h + .25, z * 1.4), R * .62, R * .7)), lambda p, h=h: mix(rgb('5a2a9e'), rgb('f08ae8'), step(h * .4, h + .05, p[:, 1])), glow=.15)
    return c


def anemone():
    c = Clay('anemone'); c.lump(.032, .03, 2400); c.add(ball((0, .16, 0), (.34, .26, .34)), '3b2a7a')
    for ring, n, lean, L in ((0, 6, .35, .55), (1, 11, .85, .6), (2, 14, 1.35, .55)):
        for k in range(n):
            a = 2 * np.pi * (k + ring * .4) / n; s = v(np.sin(a), 0, np.cos(a)); b = v(0, .28, 0) + s * .1 * (ring + 1)
            c.add(rope([b, b + s * L * np.sin(lean) * .5 + v(0, L * np.cos(lean) * .7 + .05, 0), b + s * L * np.sin(lean) + v(0, L * np.cos(lean) * .8, 0)], .05, .026, n=6), lambda p: mix(rgb('5a34c0'), rgb('e07cff'), step(.15, .55, np.linalg.norm(p - [0, .2, 0], axis=1))), glow=.25)
    return c


def brain_coral():
    c = Clay('brain'); maze = lambda p: np.sin(p[:, 0] * 17 + 2 * np.sin(p[:, 2] * 9)) * np.sin(p[:, 2] * 15 + 2 * np.sin(p[:, 0] * 8) + p[:, 1] * 9)
    b = ball((0, .12, 0), (.6, .46, .55)); c.lump(.035, .02, 1300)
    c.add(((lambda p: b[0](p) - .025 * np.tanh(3 * maze(p))), b[1] - .03, b[2] + .03), lambda p: mix(rgb('14606a'), rgb('4fd0b8'), step(-.3, .3, maze(p))), glow=.05); return c


def sea_rock():
    c = Clay('sea_rock'); c.lump(.06, .1, 800); col = lambda p: mix(rgb('1c3b52'), rgb('4b8290'), step(-.1, 1.1, p[:, 1]))
    for q, r in (((0, .3, 0), (.8, .6, .65)), ((.55, .15, .3), (.5, .4, .45)), ((-.45, .5, -.1), (.42, .6, .4))): c.add(bumpy(ball(q, r), .05, 5, int(r[0] * 100)), col)
    return c


def fish():
    c = Clay('fish'); c.lump(.02, .03, 260); c.add(ball((0, 0, 0), (.06, .13, .24)), lambda p: mix(rgb('ff7a1a'), rgb('ffd24a'), step(-.1, .1, p[:, 1])), glow=.2)
    c.fin([(0, .03, -.2), (0, 0, -.22), (0, -.03, -.2)], [(0, .16, -.4), (0, 0, -.36), (0, -.16, -.4)], 'ff7a1a', 'ffe08a', 'root', 2, .2); return c


def gate_shell():
    c = Clay('shell'); a = lambda p: np.arctan2(p[:, 0], p[:, 1] + .02)
    f = lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1]) - .9 + .05 * np.abs(np.sin(a(p) * 7)), np.maximum(np.abs(p[:, 2]) - .16 + .1 * np.hypot(p[:, 0], p[:, 1]) - .03 * np.abs(np.sin(a(p) * 7)), -p[:, 1])) * .7
    c.lump(.04, .02, 900); c.add((f, v(-1, -.1, -.3), v(1, 1, .3)), lambda p: mix(rgb('c85a8a'), rgb('ffd0c8'), np.hypot(p[:, 0], p[:, 1]))); c.add(ball((0, .05, .12), .14), 'fff4ff', glow=.5); return c


def flower():
    """The big purple anemone of the stage picture: rings of petals round a glowing heart."""
    c = Clay('flower'); c.lump(.05, .06, 260); c.add(ball((0, .16, 0), (.42, .26, .42)), '3a1c78')
    c.lump(.03, .03, 200); c.add(ball((0, .42, 0), (.2, .14, .2)), 'ff6af0', glow=.9)
    c.lump(.034, .012, 3000)
    for ring, (n, out, up, r) in enumerate(((9, .42, .82, .062), (13, .82, .62, .07), (15, 1.08, .3, .07))):
        for i in range(n):
            a = 2 * np.pi * (i + .5 * (ring % 2)) / n + .2 * np.sin(i * 5.1); s = v(np.sin(a), 0, np.cos(a)); k = 1 + .14 * np.sin(i * 2.7 + ring)
            c.add(rope([s * .16 + v(0, .28, 0), s * out * .55 * k + v(0, up * .8, 0), s * out * k + v(0, up, 0), s * (out + .1) * k + v(0, up - .12, 0)], r, r * .7, 1, 7),
                  lambda p: mix(rgb('5a24b8'), rgb('d58cff'), step(.25, 1.05, np.hypot(p[:, 0], p[:, 2]))), glow=.22, shine=.6)
    return c


def feather(name, low, high, seed):
    """Feather coral: a bush of flat curved fronds with pale tips."""
    c = Clay(name); r = np.random.default_rng(seed)
    c.lump(.05, .05, 160); c.add(ball((0, .05, 0), (.3, .16, .3)), low)
    c.lump(.034, .02, 3000)
    for i in range(18):
        a = 2.4 * i; lean = .14 + .036 * i; h = 1.2 - .028 * i; s = v(np.sin(a), 0, np.cos(a)); side = v(np.cos(a), 0, -np.sin(a))
        P = [s * .08, s * lean * .5 + v(0, h * .5, 0), s * lean + v(0, h * .85, 0), s * lean * 1.45 + v(0, h, 0)]
        paint = lambda p: mix(rgb(low), rgb(high), step(.1, 1.0, np.linalg.norm(p, axis=1)))
        c.add(rope(P, .07, .05, 1, 7), paint, shine=.4, glow=.1)
        for t in (.45, .7, .9):
            q = curve(P, 11)[int(t * 10)]
            for w in (1, -1): c.add(limb(q, q + side * w * .17 * (1.2 - t * .5) + s * .05 + v(0, .13, 0), .045, .025), paint, shine=.4, glow=.12)
    return c


def cliff():
    """A pillar of rift rock, flat on top (y=0), torn and dark below."""
    c = Clay('cliff'); r = np.random.default_rng(8)
    skin = lambda p: mix(mix(rgb('0f1a33'), rgb('2f5a70'), step(-6, -.4, p[:, 1]) * (.6 + .4 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + np.sin(p[:, 1] * 1.3)))), rgb('2c8c8a'), step(-.5, -.05, p[:, 1]))
    c.lump(.15, .5, 1500)
    for i in range(7):
        a = 2 * np.pi * i / 7; at = v(1.5 * np.sin(a), 0, 1.5 * np.cos(a)); d = r.uniform(4.5, 7.5)
        c.add(bumpy(limb(at + v(0, -.75, 0), at * .35 + v(0, -d, 0), .85, .22), .09, 2.2, i), skin)
    c.add(bumpy(limb((0, -.9, 0), (0, -7, 0), 1.3, .4), .08, 2), skin)
    f = c.lumps[-1]['parts']
    for q in f: q['shape'] = cut(q['shape'], block((0, 3, 0), (9, 3.05, 9)))
    return c


def vent():
    """A small crater with embers inside."""
    c = Clay('vent'); ring = lambda p: np.hypot(np.hypot(p[:, 0], p[:, 2]) - .72, (p[:, 1] - .02) * 1.3) - .24
    c.lump(.05, .06, 1100); c.add(bumpy((ring, v(-1.05, -.25, -1.05), v(1.05, .3, 1.05)), .035, 6), lambda p: mix(rgb('10203a'), rgb('3f6f80'), step(-.05, .25, p[:, 1])))
    for i in range(6):
        a = i * 1.05 + .3; s = v(np.sin(a), 0, np.cos(a)); c.add(ball(s * .86 + v(0, .05, 0), (.2, .16 + .05 * (i % 3), .2)), '2c5568')
    c.lump(.06, .02, 160); c.add(tube((0, .03, 0), .56, .04), lambda p: mix(rgb('ffb040'), rgb('5a1410'), step(.08, .5, np.hypot(p[:, 0], p[:, 2]) + .09 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7))), glow=.35)
    return c


def slab():
    """Broken temple steps."""
    c = Clay('slab'); c.lump(.05, .015, 900); stone = lambda p: mix(rgb('1f4a58'), rgb('6fb0ac'), step(-.1, .7, p[:, 1]))
    for i, (w, d) in enumerate(((2.3, 1.1), (2.0, .8), (1.7, .5))): c.add(bumpy(block((.1 * i, .11 + .2 * i, -.12 * i), (w, .12, d), .04), .012, 5, i), stone)
    return c


ALL = dict(flower=flower, feather_red=lambda: feather('feather_red', '7a1838', 'ff9a6a', 1), feather_violet=lambda: feather('feather_violet', '3f1a80', 'e07af0', 2), feather_blue=lambda: feather('feather_blue', '14407a', '5ac8f0', 3), cliff=cliff, vent=vent, slab=slab,
           fish=fish, shell=gate_shell, crab=crab, jelly=jelly, lanternfin=lanternfin, pirate=pirate, turtle=turtle, kraken=kraken, column=lambda: column('column', 4.2, False), column_broken=lambda: column('column_broken', 2.1, True),
           lintel=lintel, coral_red=lambda: branch_coral('coral_red', '8a2230', 'ff8a5a', 1), coral_blue=lambda: branch_coral('coral_blue', '1c4a9a', '58d0ff', 5), tubes=tube_coral, anemone=anemone, brain=brain_coral, sea_rock=sea_rock)
if __name__ == '__main__':
    for n in sys.argv[2:] or ALL: ALL[n]().save(sys.argv[1])
