"""The player's helpers and pick-ups: angel, gun, wall, bomb, shield, gem, coin, crown, boulder, heart, flask."""
import sys
from clay import *


def angel():
    B = {'root': [None, [0, 0, 0]], 'wing_l': ['root', [.2, .06, -.1]], 'wing_r': ['root', [-.2, .06, -.1]], 'halo': ['root', [0, .42, 0]]}
    c = Clay('angel', B)
    c.lump(.018, .06, 1300)
    c.add(ball((0, 0, 0), (.3, .29, .28)), lambda p: mix(rgb('6fc4ee'), rgb('dff8ff'), step(-.25, .2, p[:, 1])), glow=.3, shine=1)
    c.add(limb((0, -.18, -.02), (0, -.5, -.14), .15, .02), '7fd0f2', glow=.35)
    c.add(ball((.21, -.1, .2), .06), 'dff8ff', glow=.3, both=True)
    c.lump(.01, .006, 260); c.add(ball((.1, .03, .265), (.038, .062, .03)), '12284a', both=True, shine=1)
    c.lump(.008, .004, 120); c.add(ball((.112, .058, .292), .014), 'ffffff', both=True, glow=1)
    c.lump(.012, .008, 160); c.add(ball((.18, -.06, .235), (.045, .025, .02)), 'ff9ec4', both=True, glow=.3)
    c.lump(.016, .02, 900)
    for i, (y, n) in enumerate(((.42, .82), (.22, .86), (.02, .74), (-.14, .54))):
        c.add(limb((.2, .08 - i * .03, -.1), (n, y, -.24), .075, .035), lambda p: mix(rgb('8fdcfa'), rgb('ffffff'), step(.3, .8, np.abs(p[:, 0]))), 'wing_l', glow=.3, both=True)
    ring = lambda p: np.hypot(np.hypot(p[:, 0], p[:, 2]) - .2, p[:, 1] - .43) - .03
    c.lump(.012, .01, 500); c.add((ring, v(-.24, .39, -.24), v(.24, .47, .24)), 'ffe27a', 'halo', glow=.9)
    return c


WOOD = lambda p: mix(rgb('7a4a24'), rgb('b8763c'), .5 + .5 * np.sin(p[:, 0] * 60 + 3 * np.sin(p[:, 2] * 9)))
def gun_base():
    c = Clay('gun_base')
    c.lump(.02, .015, 900)
    c.add(block((0, .3, -.02), (.2, .08, .5), .03), WOOD)
    c.add(block((.2, .46, .04), (.05, .17, .3), .03), WOOD, both=True)
    c.lump(.018, .012, 2000)
    for z, r in ((.32, .26), (-.36, .2)):
        c.add(tube((.34, r, z), r, .05, .02, turn(z=90), hole=r * .66), '8a5428', both=True)
        c.add(tube((.34, r, z), r * .3, .08, .02, turn(z=90)), 'd9a441', both=True, shine=1)
        for a in range(3): c.add(block((.34, r, z), (.03, r * .8, .03), .01, turn(x=60 * a)), '9c6433', both=True)
    return c


def gun():
    iron = lambda p: mix(rgb('3d4654'), rgb('8b97a8'), step(-.2, .2, p[:, 1]))
    c = Clay('gun')
    c.lump(.018, .03, 2000)
    c.add(cut(limb((0, 0, -.42), (0, 0, .78), .21, .15), limb((0, 0, .3), (0, 0, 1.2), .1, .1)), iron, shine=1)
    c.add(ball((0, 0, -.62), .085), iron, shine=1)
    c.lump(.016, .01, 1200)
    for z, r in ((-.3, .225), (.05, .21), (.4, .19)): c.add(tube((0, 0, z), r, .035, .015, turn(x=90)), 'd9a441', shine=1)
    c.add(tube((0, 0, .8), .21, .06, .02, turn(x=90), hole=.11), 'e8b64e', shine=1)
    c.add(limb((.14, 0, 0), (.27, 0, 0), .055, .055), 'd9a441', shine=1, both=True)
    c.lump(.014, .01, 200); c.add(ball((0, .2, -.3), .05), 'ffb03a', glow=1)
    return c


def wall():
    c = Clay('wall'); r = np.random.default_rng(3)
    c.lump(.03, .012, 3000)
    for row in range(3):
        n = 5 if row % 2 else 4; w = 1.9 / n
        for i in range(n):
            x = -.95 + w * (i + .5); tone = r.uniform(.8, 1.12)
            c.add(bumpy(block((x, .19 + row * .34, r.uniform(-.02, .02)), (w * .49, .165, .24), .05), .006, 18, row * 9 + i),
                  (lambda t: lambda p: np.clip(mix(rgb('6e5236'), rgb('c89a62'), step(0, 1, p[:, 1])) * t, 0, 1))(tone), shine=.3)
    c.lump(.022, .015, 1200)
    for i in range(6):
        x = -.8 + i * .32
        c.add(limb((x, 1.02, 0), (x + .02 * (-1) ** i, 1.42, .04), .1, .008), lambda p: mix(rgb('8b7a58'), rgb('fff0cc'), step(1.05, 1.4, p[:, 1])), shine=.8)
        if i % 2: c.add(limb((x, .5, .2), (x, .6, .52), .085, .008), lambda p: mix(rgb('8b7a58'), rgb('fff0cc'), step(.22, .5, p[:, 2])), shine=.8)
    return c


def bomb():
    c = Clay('bomb')
    c.lump(.022, .02, 900); c.add(ball((0, 0, 0), .36), lambda p: mix(rgb('17141f'), rgb('4a4560'), step(-.3, .35, p[:, 1])), shine=1)
    c.add(tube((0, .36, 0), .12, .06, .02), '6b6480', shine=1)
    c.lump(.014, .01, 300); c.add(rope([(0, .4, 0), (.03, .55, 0), (.14, .62, 0), (.2, .7, 0)], .03, .025), 'd8b070')
    c.lump(.014, .01, 160); c.add(ball((.21, .73, 0), .07), 'ffd23d', glow=1)
    return c


def shield():
    def f(p, grow=0.0, thick=.07):
        x, y = np.abs(p[:, 0]), p[:, 1]; wide = .42 * np.sqrt(np.clip((y + .55) / .75, 0, 1)); wide = np.where(y > .2, .42, wide)
        return np.maximum.reduce([(x - wide - grow) * .8, y - .5 - .06 * np.cos(x * 7) - grow, -.55 - y - grow, np.abs(p[:, 2] + .5 * x * x) - thick])
    c = Clay('shield'); lo, hi = v(-.6, -.7, -.35), v(.6, .7, .15)
    c.lump(.018, .01, 1500)
    c.add((lambda p: f(p, .06, .05), lo, hi), 'c9f1ff', glow=.35, shine=1)
    c.add((lambda p: f(p, -.02, .085), lo, hi), lambda p: mix(rgb('1f6fb0'), rgb('58b8ee'), step(-.5, .5, p[:, 1])), shine=1, glow=.15)
    c.lump(.014, .01, 500); c.add(block((0, .02, .1), (.045, .36, .03), .02), 'eafaff', glow=.4); c.add(block((0, .14, .07), (.27, .045, .04), .02), 'eafaff', glow=.4)
    return c


def gem():
    c = Clay('gem'); f = lambda p: (np.abs(p[:, 0]) + np.abs(p[:, 2]) + np.abs(p[:, 1]) * .62 - .2) * .6
    c.lump(.014, .001, 240); c.add((f, v(-.22, -.34, -.22), v(.22, .34, .22)), lambda p: mix(rgb('3a8cff'), rgb('c9f6ff'), step(-.3, .3, p[:, 1])), glow=.6, shine=1)
    return c


def coin():
    c = Clay('coin')
    c.lump(.016, .006, 700); c.add(tube((0, 0, 0), .34, .05, .02, turn(x=90)), 'ffc62e', shine=1, glow=.25)
    ring = lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 1]) - .31) - .035, np.abs(p[:, 2]) - .075)
    c.add((ring, v(-.36, -.36, -.09), v(.36, .36, .09)), 'ffe27a', shine=1, glow=.3)
    def star(p):
        a = np.arctan2(p[:, 0], p[:, 1]); r = np.hypot(p[:, 0], p[:, 1]); k = np.abs(np.mod(a, 2 * np.pi / 5) - np.pi / 5) / (np.pi / 5)
        return np.maximum((r - (.09 + .1 * k)) * .7, np.abs(p[:, 2]) - .08)
    c.add((star, v(-.2, -.2, -.09), v(.2, .2, .09)), 'fff3b0', shine=1, glow=.45)
    return c


def crown():
    c = Clay('crown')
    c.lump(.014, .012, 1100)
    ring = lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - .26) - .03, np.abs(p[:, 1]) - .07)
    c.add((ring, v(-.3, -.08, -.3), v(.3, .08, .3)), 'ffc62e', shine=1, glow=.25)
    for i in range(7):
        a = 2 * np.pi * i / 7; s = v(np.sin(a), 0, np.cos(a)) * .26
        c.add(limb(s, s * 1.12 + v(0, .27, 0), .07, .02), 'ffd84a', shine=1, glow=.25); c.add(ball(s * 1.13 + v(0, .3, 0), .045), 'ff5470' if i % 2 else '5ad4ff', glow=.5, shine=1)
    return c


def boulder():
    c = Clay('boulder'); c.lump(.045, .02, 900)
    c.add(bumpy(ball((0, 0, 0), .78), .05, 5, 2), lambda p: mix(rgb('2c4d57'), rgb('6f9a98'), .5 + .5 * np.sin(p[:, 0] * 9) * np.sin(p[:, 1] * 8) * np.sin(p[:, 2] * 7)))
    for i in range(7):
        q = turn(y=51 * i, x=40 * i) @ v(0, 0, .74); c.add(ball(q, .17), ['e2705a', '8a5ad0', '3fb8a8'][i % 3], shine=.6)
    return c


def heart():
    """Blood for the hero: a red heart with a light on its cheek."""
    def f(p):
        x, y, z = np.abs(p[:, 0]), p[:, 1] + .04, p[:, 2] * 1.35
        lobe = np.linalg.norm(np.stack([x - .17, y - .13, z], 1), axis=1) - .215
        a, b = v(.17, .13, 0), v(0, -.33, 0); q = np.stack([x, y, z], 1); t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        return np.minimum(lobe, np.linalg.norm(q - a - t[:, None] * (b - a), axis=1) - (.205 - .185 * t)) * .7
    c = Clay('heart'); c.lump(.016, .02, 1500)
    c.add((f, v(-.45, -.45, -.25), v(.45, .4, .25)), lambda p: mix(rgb('c8102e'), rgb('ff5a6e'), step(-.35, .3, p[:, 1])), glow=.45, shine=1)
    c.lump(.012, .01, 240); c.add(ball((-.2, .17, .135), (.06, .045, .03)), 'ffe0e4', glow=.8, shine=1)
    return c


def flask():
    """Quick magic: a round bottle, green light inside, gold neck."""
    c = Clay('flask'); c.lump(.016, .02, 1300)
    c.add(ball((0, -.08, 0), .29), lambda p: mix(rgb('4fc21a'), rgb('e6ff8a'), step(-.35, .15, p[:, 1])), glow=.6, shine=1); c.add(limb((0, .1, 0), (0, .3, 0), .1, .09), 'c8f7ff', shine=1, glow=.2)
    c.lump(.014, .01, 500)
    for y, r in ((.2, .13), (.33, .13)): c.add(tube((0, y, 0), r, .03, .012), 'ffc62e', shine=1, glow=.2)
    c.add(tube((0, .41, 0), .08, .06, .02), '9a5a28')
    c.lump(.012, .01, 300)
    for x, y, r in ((-.1, .02, .05), (.08, -.05, .035), (-.02, -.18, .03)): c.add(ball((x, y, .25), r), 'fbffe0', glow=1)
    return c


ALL = [angel, gun_base, gun, wall, bomb, shield, gem, coin, crown, boulder, heart, flask]
if __name__ == '__main__':
    for f in ALL:
        if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]: f().save(sys.argv[1])
