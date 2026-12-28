"""Clay: smooth shapes that melt together, with bones and paint. Used by the creature files next to it.

A Clay model is made of lumps (groups). Parts inside one lump melt together; lumps only touch each other.
Units are meters, y is up, the front is +z. save() hands the result to Blender (finish.py).
"""
import json
import numpy as np
from skimage.measure import marching_cubes


def v(*a): return np.array(a, float)
def rgb(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def mix(a, b, t):
    t = np.asarray(t)[..., None] if np.ndim(t) else t
    return np.asarray(a) * (1 - t) + np.asarray(b) * t
def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def turn(x=0, y=0, z=0):
    """Rotation matrix from degrees, z first, then x, then y."""
    x, y, z = np.radians([x, y, z]); c, s = np.cos, np.sin
    return (np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]) @ np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]])
            @ np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]]))


# ---- distance functions: points (n,3) -> distance (n), with the box they live in

def ball(at, r, rot=None):
    at = np.asarray(at, float); r = np.broadcast_to(np.asarray(r, float), 3); R = np.eye(3) if rot is None else rot
    def f(p):
        q = (p - at) @ R
        k0 = np.linalg.norm(q / r, axis=1); k1 = np.linalg.norm(q / r ** 2, axis=1)
        return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
    return f, at - r.max(), at + r.max()


def limb(a, b, ra, rb):
    """A round stick from a to b, thick ra to rb."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    def f(p):
        t = np.clip(((p - a) @ (b - a)) / max((b - a) @ (b - a), 1e-9), 0, 1)
        return (np.linalg.norm(p - a - t[:, None] * (b - a), axis=1) - (ra + (rb - ra) * t)) * 0.95
    m = max(ra, rb)
    return f, np.minimum(a, b) - m, np.maximum(a, b) + m


def rope(points, r0, r1, power=1.0, n=14):
    """A bent limb through the points (smooth curve), thick r0 at the start and r1 at the end."""
    c = curve(points, n); rs = r0 + (r1 - r0) * np.linspace(0, 1, n) ** power
    sticks = [limb(c[i], c[i + 1], rs[i], rs[i + 1]) for i in range(n - 1)]
    return (lambda p: np.min([s[0](p) for s in sticks], axis=0)), np.min([s[1] for s in sticks], 0), np.max([s[2] for s in sticks], 0)


def curve(points, n):
    """Catmull-Rom curve through the points."""
    P = [np.asarray(q, float) for q in points]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out = []
    for t in np.linspace(0, len(P) - 3 - 1e-9, n):
        i = int(t); u = t - i; a, b, c, d = P[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)


def block(at, half, round=0.02, rot=None):
    at = np.asarray(at, float); half = np.asarray(half, float); R = np.eye(3) if rot is None else rot
    def f(p):
        q = np.abs((p - at) @ R) - half + round
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - round
    m = np.linalg.norm(half)
    return f, at - m, at + m


def tube(at, r, half, round=0.02, rot=None, hole=0.0):
    """A cylinder along y."""
    at = np.asarray(at, float); R = np.eye(3) if rot is None else rot
    def f(p):
        q = (p - at) @ R; d = np.hypot(q[:, 0], q[:, 2]) - r
        if hole: d = np.maximum(d, hole - np.hypot(q[:, 0], q[:, 2]))
        e = np.stack([d + round, np.abs(q[:, 1]) - half + round], 1)
        return np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - round
    m = np.hypot(r, half)
    return f, at - m, at + m


def cut(shape, *others):
    """shape without the others."""
    def f(p):
        d = shape[0](p)
        for o in others: d = np.maximum(d, -o[0](p))
        return d
    return f, shape[1], shape[2]


def bumpy(shape, amount, scale, seed=0):
    """Rough skin: a few sines at odd angles."""
    r = np.random.default_rng(seed); W = r.normal(size=(5, 3)) * scale; O = r.random(5) * 6.3
    return (lambda p: shape[0](p) + amount * np.sin(p @ W.T + O).mean(1) * 2), shape[1] - amount, shape[2] + amount


def mirror_x(shape):
    lo, hi = shape[1].copy(), shape[2].copy(); lo[0], hi[0] = -shape[2][0], -shape[1][0]
    return (lambda p: shape[0](p * [-1, 1, 1])), lo, hi


class Clay:
    def __init__(self, name, bones=None):
        self.name, self.lumps, self.sheets, self.bones = name, [], [], bones or {'root': [None, [0, 0, 0]]}

    def lump(self, h=0.03, melt=0.05, tris=1500, apart=False):
        """h: finest detail in meters. melt: how far parts flow into each other. tris: how many triangles are left.
        apart: the right side is a lump of its own, so that legs never grow together."""
        self.lumps.append(dict(h=h, melt=melt, tris=tris, parts=[], apart=apart)); return self

    def add(self, shape, color, bone='root', glow=0.0, shine=0.25, both=False):
        """color: hex text or a function of points (n,3) -> (n,3). bone: a name, or {name: weight}, or a function of points
        -> {name: weights}. both: also on the other side; bones ending in _l become _r (left is +x)."""
        self.lumps[-1]['parts'].append(dict(shape=shape, color=color, bone=bone, glow=glow, shine=shine))
        if both:
            other = lambda b: b[:-2] + '_r' if b.endswith('_l') else b
            if callable(bone): b2 = lambda p: {other(k): w for k, w in bone(p * [-1, 1, 1]).items()}
            elif isinstance(bone, dict): b2 = {other(k): w for k, w in bone.items()}
            else: b2 = other(bone)
            c2 = (lambda p: color(p * [-1, 1, 1])) if callable(color) else color
            self.lumps[-1]['parts'].append(dict(shape=mirror_x(shape), color=c2, bone=b2, glow=glow, shine=shine))
        return self

    def fin(self, root, tip, color_root, color_tip, bone, ribs=5, glow=0.0, thick=0.012, both=False):
        """A thin skin between two curves, with ribs and a scalloped edge."""
        n = ribs * 4 + 1; A, B = curve(root, n), curve(tip, n); rows = 5
        t = np.linspace(0, 1, rows); wave = np.abs(np.cos(np.linspace(0, ribs * np.pi, n)))
        P = np.array([[A[i] + (B[i] - A[i]) * u * (1 - 0.22 * (1 - wave[i]) * u) for i in range(n)] for u in t])
        side = np.cross(P[0, -1] - P[0, 0], P[-1, n // 2] - P[0, n // 2]); side /= max(np.linalg.norm(side), 1e-9)
        front, back, C, F = [], [], [], []
        for j in range(rows):
            for i in range(n):
                fat = thick * (1 - t[j] * 0.8) * (1 + 1.3 * wave[i] ** 6)
                front.append(P[j, i] + side * fat); back.append(P[j, i] - side * fat)
                C.append(mix(rgb(color_root), rgb(color_tip), t[j]) * (0.72 + 0.36 * (1 - wave[i] ** 6)))
        m = rows * n
        for j in range(rows - 1):
            for i in range(n - 1):
                a, b, c, d = j * n + i, j * n + i + 1, (j + 1) * n + i, (j + 1) * n + i + 1
                F += [[a, b, d], [a, d, c], [m + a, m + d, m + b], [m + a, m + c, m + d]]
        verts = np.array(front + back); F = np.array(F)
        for flip in ([False, True] if both else [False]):
            V = verts * [-1, 1, 1] if flip else verts
            b = bone[:-2] + '_r' if flip and bone.endswith('_l') else bone
            self.sheets.append(dict(V=V, F=F[:, ::-1] if flip else F, C=np.array(C + C), bone=b, glow=glow))
        return self

    def _near(self, p):
        d = np.full(len(p), 9.0)
        for l in self.lumps:
            for q in l['parts']:
                lo, hi = q['shape'][1] - 0.3, q['shape'][2] + 0.3
                m = np.all((p > lo) & (p < hi), axis=1)
                if m.any(): d[m] = np.minimum(d[m], q['shape'][0](p[m]))
        return d

    def _mesh(self, lump):
        parts, h, k = lump['parts'], lump['h'], lump['melt']
        lo = np.min([q['shape'][1] for q in parts], 0) - 3 * h - k; hi = np.max([q['shape'][2] for q in parts], 0) + 3 * h + k
        axes = [np.arange(a, b, h) for a, b in zip(lo, hi)]
        G = np.stack(np.meshgrid(*axes, indexing='ij'), -1).reshape(-1, 3)
        field = self._melt(parts, k, G).reshape([len(a) for a in axes])
        V, F, _, _ = marching_cubes(field, 0.0, spacing=(h, h, h)); V = V + lo
        for _ in range(3): # onto the true surface
            N = self._slope(parts, k, V); V = V - N * self._melt(parts, k, V)[:, None]
        N = self._slope(parts, k, V); a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]
        if (np.cross(b - a, c - a) * N[F[:, 0]]).sum() < 0: F = F[:, ::-1] # faces look outward
        return V, F, N

    @staticmethod
    def _melt(parts, k, p):
        d = np.full(len(p), 9.0)
        for q in parts:
            lo, hi = q['shape'][1] - 2 * k - 0.12, q['shape'][2] + 2 * k + 0.12
            m = np.all((p > lo) & (p < hi), axis=1)
            if not m.any(): continue
            e = q['shape'][0](p[m]); a = d[m]
            g = np.clip(k - np.abs(a - e), 0, None) / max(k, 1e-6)
            d[m] = np.minimum(a, e) - g * g * k * 0.25
        return d

    def _slope(self, parts, k, p):
        e = 0.004; N = np.stack([self._melt(parts, k, p + e * u) - self._melt(parts, k, p - e * u) for u in np.eye(3)], 1)
        return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)

    def save(self, folder):
        names = list(self.bones); out = dict(names=names); n_lump = 0
        meta = dict(name=self.name, bones=self.bones, lumps=[])
        data = {}; lumps = []
        for l in self.lumps:
            right = [q for q in l['parts'] if l['apart'] and isinstance(q['bone'], str) and q['bone'].endswith('_r')]
            rest = [q for q in l['parts'] if not any(q is r for r in right)]
            lumps += [{**l, 'parts': x, 'tris': l['tris'] // (2 if right else 1)} for x in (rest, right) if x]
        for l in lumps:
            V, F, N = self._mesh(l); parts = l['parts']
            D = np.stack([q['shape'][0](V) for q in parts], 1); D -= D.min(1, keepdims=True)
            wc = np.exp(-D / max(l['melt'] * 0.22, 0.004)); wc /= wc.sum(1, keepdims=True)
            wb = np.exp(-D / max(l['melt'] * 0.6, 0.01)); wb /= wb.sum(1, keepdims=True)
            C = np.zeros((len(V), 4)); S = np.zeros(len(V)); W = np.zeros((len(V), len(names)))
            for i, q in enumerate(parts):
                c = q['color'](V) if callable(q['color']) else np.broadcast_to(rgb(q['color']), (len(V), 3))
                C[:, :3] += c * wc[:, i:i + 1]; C[:, 3] += q['glow'] * wc[:, i]; S += q['shine'] * wc[:, i]
                b = q['bone'](V) if callable(q['bone']) else q['bone'] if isinstance(q['bone'], dict) else {q['bone']: 1.0}
                for name, w in b.items(): W[:, names.index(name)] += w * wb[:, i]
            # painted light: dark in corners, lighter on top, a little mottled
            ao = np.ones(len(V))
            for r, s in ((0.03, 0.9), (0.09, 0.7), (0.2, 0.5)): ao -= s * 0.42 * np.clip((r - self._near(V + N * r)) / r, 0, 1)
            shade = np.clip(ao, 0.42, 1.0) * (0.86 + 0.17 * N[:, 1])
            shade *= 1 + 0.05 * np.sin(V @ np.array([[31, 17, 23], [13, 41, 11], [23, 7, 37]]).T).mean(1)
            C[:, :3] = np.clip(C[:, :3] * (shade[:, None] * (1 - C[:, 3:]) + C[:, 3:]), 0, 1)
            self._store(data, n_lump, V, F, C, S, W); meta['lumps'].append(l['tris']); n_lump += 1
        for s in self.sheets:
            C = np.concatenate([s['C'], np.full((len(s['V']), 1), s['glow'])], 1)
            W = np.zeros((len(s['V']), len(names))); W[:, names.index(s['bone'])] = 1
            self._store(data, n_lump, s['V'], s['F'], C, np.full(len(C), 0.3), W); meta['lumps'].append(0); n_lump += 1
        np.savez(f'{folder}/{self.name}.npz', meta=json.dumps(meta), **data)
        print(self.name, 'raw tris', sum(len(data[f'F{i}']) for i in range(n_lump)))

    @staticmethod
    def _store(data, i, V, F, C, S, W):
        W = W / np.maximum(W.sum(1, keepdims=True), 1e-9)
        data.update({f'V{i}': V.astype('f4'), f'F{i}': F.astype('i4'), f'C{i}': np.concatenate([C, S[:, None]], 1).astype('f4'), f'W{i}': W.astype('f4')})
