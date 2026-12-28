"""Builds the great gate (marble towers with blue roofs, wall, two doors that swing, a sun crest that turns, two flags that wave) and the angel's feather wings.
blender -b --factory-startup -P gate.py -- ASSETS_FOLDER PREVIEW_FOLDER
Same paint as clay.gdshader reads: color COLOR.rgb (sRGB), glow COLOR.a, shine UV.x. Units are meters, the front is -Y here and +Z in Godot."""
import math, random, sys
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix

out, pics = sys.argv[sys.argv.index('--') + 1:][:2]
random.seed(3)
STONE, DARK, GOLD, PALE, DOOR, BLUE, ROOF, LIGHT, WARM = 'dfe6f2', '8fa3c4', 'f0ae2c', 'ffdc7a', '1c46a0', '2f6fe0', '1f50c0', '7ff2ff', 'ffd880'
def rgb(h): return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


class Piece:
    def __init__(self, name, at=(0, 0, 0)): self.name, self.at, self.objs = name, Vector(at), []

    def _keep(self, bm, color, glow, shine, vary=0.0, bevel=0.0, smooth=False):
        if bevel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect='EDGES', profile=0.6)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        [setattr(f, 'smooth', smooth) for f in bm.faces]; m = bpy.data.meshes.new('m'); bm.to_mesh(m); bm.free(); k = 1 + random.uniform(-vary, vary); self.objs.append((m, [min(c * k, 1) for c in rgb(color)], glow, shine))

    def box(self, mid, size, color, glow=0.0, shine=0.35, bevel=0.05, vary=0.0, turn=None):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        if turn: bmesh.ops.rotate(bm, matrix=turn, verts=bm.verts)
        bmesh.ops.translate(bm, vec=mid, verts=bm.verts); self._keep(bm, color, glow, shine, vary, min(bevel, min(size) * 0.3))

    def ring(self, mid, rows, color, sides=10, glow=0.0, shine=0.35, axis='Z', smooth=False):
        """rows: (height, radius)"""
        bm = bmesh.new(); L = [[bm.verts.new((math.cos(math.tau * (j + 0.5) / sides) * r, math.sin(math.tau * (j + 0.5) / sides) * r, h)) for j in range(sides)] for h, r in rows]
        for a, b in zip(L, L[1:]):
            for j in range(sides): bm.faces.new((a[j], a[(j + 1) % sides], b[(j + 1) % sides], b[j]))
        bm.faces.new(L[0][::-1]); bm.faces.new(L[-1])
        if axis == 'Y': bmesh.ops.rotate(bm, matrix=Matrix.Rotation(math.pi / 2, 3, 'X'), verts=bm.verts)
        bmesh.ops.translate(bm, vec=mid, verts=bm.verts); self._keep(bm, color, glow, shine, smooth=smooth)

    def slab(self, outline, y0, y1, color, glow=0.0, shine=0.35, bevel=0.0, vary=0.0, at=(0, 0, 0)):
        """A flat shape (x, z points, counter-clockwise) as thick as y0..y1."""
        bm = bmesh.new(); a = [bm.verts.new((x + at[0], y0 + at[1], z + at[2])) for x, z in outline]; b = [bm.verts.new((x + at[0], y1 + at[1], z + at[2])) for x, z in outline]; n = len(a)
        bm.faces.new(a); bm.faces.new(b[::-1])
        for i in range(n): bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
        bm.normal_update(); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); self._keep(bm, color, glow, shine, vary, 0)

    def stroke(self, pts, r, color, glow=0.0, shine=1.0, sides=6):
        """A round bar along the points."""
        bm = bmesh.new(); P = [Vector(q) for q in pts]; L = []
        for i, q in enumerate(P):
            d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); u = d.cross(Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))).normalized(); w = d.cross(u)
            L.append([bm.verts.new(q + (u * math.cos(math.tau * j / sides) + w * math.sin(math.tau * j / sides)) * r) for j in range(sides)])
        for a, b in zip(L, L[1:]):
            for j in range(sides): bm.faces.new((a[j], a[(j + 1) % sides], b[(j + 1) % sides], b[j]))
        bm.faces.new(L[0][::-1]); bm.faces.new(L[-1]); self._keep(bm, color, glow, shine, smooth=True)

    def feather(self, root, way, long, wide, up, color, glow=0.05):
        way, up = Vector(way).normalized(), Vector(up).normalized(); side = way.cross(up).normalized(); bm = bmesh.new(); L = []
        for t, w in [(0, 0.35), (0.2, 0.8), (0.55, 1.0), (0.85, 0.75), (1.0, 0.12)]:
            c = Vector(root) + way * long * t - up * 0.10 * long * t * t
            L.append([bm.verts.new(c - side * wide * w * 0.5), bm.verts.new(c + up * 0.018), bm.verts.new(c + side * wide * w * 0.5), bm.verts.new(c - up * 0.018)])
        for a, b in zip(L, L[1:]):
            for j in range(4): bm.faces.new((a[j], a[(j + 1) % 4], b[(j + 1) % 4], b[j]))
        bm.faces.new(L[0][::-1]); bm.faces.new(L[-1]); self._keep(bm, color, glow, 0.7)

    def done(self, smooth=False):
        made = []
        lo = min(v.co.z for m, *_ in self.objs for v in m.vertices); hi = max(v.co.z for m, *_ in self.objs for v in m.vertices)
        for m, c, glow, shine in self.objs:
            n = len(m.loops); idx = np.zeros(n, 'i4'); m.loops.foreach_get('vertex_index', idx); z = np.array([v.co.z for v in m.vertices])[idx]
            nor = np.zeros(n * 3, 'f4'); m.corner_normals.foreach_get('vector', nor); nz = nor.reshape(-1, 3)[:, 2]
            light = np.ones(n) if glow > 0.3 else (0.70 + 0.30 * np.clip((z - lo) / min(hi - lo, 4), 0, 1)) * (1 + 0.18 * nz)
            col = m.color_attributes.new('Color', 'FLOAT_COLOR', 'CORNER'); col.data.foreach_set('color', np.hstack([np.clip(np.outer(light, c), 0, 1), np.full((n, 1), glow)]).astype('f4').ravel())
            u = m.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', np.tile([shine, 0], n).astype('f4'))
            o = bpy.data.objects.new('o', m); bpy.context.collection.objects.link(o); made.append(o)
        bpy.ops.object.select_all(action='DESELECT')
        for o in made: o.select_set(True)
        bpy.context.view_layer.objects.active = made[0]; bpy.ops.object.join(); o = made[0]; o.name = o.data.name = self.name; o.location = self.at
        if smooth: o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons))
        o.data.color_attributes.active_color = o.data.color_attributes['Color']
        mat = bpy.data.materials.new('clay'); mat.use_nodes = True; t = mat.node_tree; n = t.nodes.new('ShaderNodeVertexColor'); n.layer_name = 'Color'; t.links.new(n.outputs[0], t.nodes['Principled BSDF'].inputs['Base Color'])
        o.data.materials.clear(); o.data.materials.append(mat); print('DONE', self.name, sum(len(p.vertices) - 2 for p in o.data.polygons)); return o


def arc(r, a0, a1, n, at=(0, 0), flat=1.0): return [(at[0] + r * math.cos(math.radians(a0 + (a1 - a0) * i / (n - 1))), at[1] + flat * r * math.sin(math.radians(a0 + (a1 - a0) * i / (n - 1)))) for i in range(n)]
def star(points, r0, r1, at=(0, 0), turn=90.0): return [(at[0] + math.cos(math.radians(turn + 180 * i / points)) * (r1 if i % 2 else r0), at[1] + math.sin(math.radians(turn + 180 * i / points)) * (r1 if i % 2 else r0)) for i in range(points * 2)]
def ball(p, at, r, color, glow=0.0, shine=1.0, n=10, flat=1.0): p.ring(at, [(-r * flat * math.cos(math.pi * (k + 0.02) / 6.04), r * math.sin(math.pi * (k + 0.02) / 6.04)) for k in range(7)], color, sides=n, glow=glow, shine=shine, smooth=True)
ARCH = lambda x: 2.78 + 1.24 * math.sqrt(max(0, 1 - (x / 2.45) ** 2)) # height of the doorway


def tower(w, x, y, r, high, roof, windows=True):
    """Round marble tower: foot, gold bands, a balcony with pillars, a curved blue roof."""
    k = r / 1.35
    w.ring((x, y, 0), [(0, 1.8 * k), (0.28, 1.8 * k), (0.34, 1.68 * k), (0.62, 1.62 * k), (0.72, 1.44 * k)], DARK, sides=24); w.ring((x, y, 0.7), [(0, 1.44 * k), (0.2, r), (high - 1.6, r * 0.93), (high - 1.2, r * 1.02), (high - 0.85, r * 1.28), (high - 0.68, r * 1.32)], STONE, sides=24, smooth=True)
    for z, rr, h in ((0.76, 1.46 * k, 0.14), (high - 1.1, r * 0.99, 0.16), (high + 0.0, r * 1.36, 0.13)): w.ring((x, y, z), [(0, rr), (0.03, rr + 0.07), (h - 0.03, rr + 0.07), (h, rr)], GOLD, sides=24, shine=1.0)
    for i in range(10): # slim half pillars up the shaft
        a = math.tau * i / 10 + 0.31; w.box((x + math.cos(a) * r * 0.97, y + math.sin(a) * r * 0.97, 0.9 + (high - 2.0) / 2), (0.14, 0.2, high - 2.0), 'f4f7fd', turn=Matrix.Rotation(a, 3, 'Z'), bevel=0.04)
    top = high + 0.13; w.ring((x, y, top), [(0, r * 0.86), (0.95, r * 0.86)], 'fff2c8', sides=16, glow=0.55)
    for i in range(10): a = math.tau * i / 10; w.ring((x + math.cos(a) * r * 1.12, y + math.sin(a) * r * 1.12, top), [(0, 0.13), (0.08, 0.09), (0.85, 0.08), (0.95, 0.14)], 'f4f7fd', sides=8, smooth=True)
    z = top + 0.92; w.ring((x, y, z), [(0, r * 1.38), (0.05, r * 1.46), (0.16, r * 1.46), (0.2, r * 1.38)], GOLD, sides=24, shine=1.0)
    w.ring((x, y, z + 0.18), [(roof * q, r * 1.36 * (1 - q) ** 1.45 + 0.05) for q in (0, 0.12, 0.26, 0.42, 0.6, 0.8, 1.0)], ROOF, sides=16, shine=0.8)
    for i in range(8): a = math.tau * (i + 0.5) / 8; w.stroke([(x + math.cos(a) * (r * 1.38 * (1 - q) ** 1.45 + 0.05), y + math.sin(a) * (r * 1.38 * (1 - q) ** 1.45 + 0.05), z + 0.18 + roof * q) for q in (0, 0.12, 0.26, 0.42, 0.6, 0.8, 1.0)], 0.035, PALE)
    tip = z + 0.18 + roof; ball(w, (x, y, tip + 0.08), 0.15, GOLD); ball(w, (x, y, tip + 0.3), 0.09, PALE)
    if windows:
        for f in (-1, 1):
            Y = y + f * r * 0.98; o = [(-0.24, 0), (0.24, 0)] + arc(0.24, 0, 180, 9, (0, 0.62)); q = [(-0.33, -0.08), (0.33, -0.08)] + arc(0.33, 0, 180, 9, (0, 0.62))
            w.slab(q, Y - 0.10, Y + 0.10, GOLD, shine=1.0, at=(x, 0, high - 2.55)); w.slab(o, Y - 0.14, Y + 0.14, WARM, glow=0.8, at=(x, 0, high - 2.55))
    return tip


def gate():
    w = Piece('wall')
    for s in (-1, 1):
        x = s * 4.15; tower(w, x, 0, 1.35, 4.75, 2.1); tower(w, s * 13.0, 0, 1.0, 4.0, 1.6)
        for f in (-1, 1): # long banner with a star, gold fringe
            Y = f * 1.42; w.slab([(-0.42, 0.35), (0, 0.0), (0.42, 0.35), (0.42, 1.55), (-0.42, 1.55)], Y - 0.05, Y + 0.05, BLUE, shine=0.5, at=(x, 0, 0.98)); w.slab([(-0.5, 0.30), (0, -0.1), (0.5, 0.30), (0.5, 1.6), (-0.5, 1.6)], Y - 0.03, Y + 0.03, GOLD, shine=1.0, at=(x, 0, 0.98))
            w.slab(star(5, 0.27, 0.12, (0, 0.95)), Y - 0.09, Y + 0.09, PALE, glow=0.35, shine=1.0, at=(x, 0, 0.98))
        # side wall: marble blocks, arches with a lamp in each, blue ridge
        for row in range(4):
            for i in range(5): w.box((s * (6.2 + i * 1.4 + 0.3 * (row % 2)), 0, 0.42 + row * 0.72), (1.37, 1.2, 0.7), STONE, vary=0.05, bevel=0.06)
        a, b = sorted((s * 5.4, s * 12.4)); mid = (a + b) / 2
        w.box((mid, 0, 0.14), (b - a, 1.6, 0.28), DARK); w.box((mid, 0, 3.02), (b - a, 1.5, 0.16), GOLD, shine=1.0, bevel=0.03)
        for y0, y1, z0, z1 in ((-0.82, -0.42, 3.1, 3.42), (-0.42, 0, 3.42, 3.62), (0, 0.42, 3.62, 3.42), (0.42, 0.82, 3.42, 3.1)): # roof boards
            m = (y0 + y1) / 2; w.box((mid, m, (z0 + z1) / 2), (b - a, 0.50, 0.12), ROOF, shine=0.8, bevel=0.03, turn=Matrix.Rotation(math.atan2(z1 - z0, y1 - y0), 3, 'X'))
        w.box((mid, 0, 3.66), (b - a, 0.14, 0.12), GOLD, shine=1.0, bevel=0.03)
        for i in range(3):
            xx = s * (6.75 + i * 2.05)
            for f in (-1, 1):
                Y = f * 0.62; w.slab([(-0.62, 0), (0.62, 0)] + arc(0.62, 0, 180, 13, (0, 1.05)), Y - 0.05, Y + 0.05, GOLD, shine=1.0, at=(xx, 0, 0.55)); w.slab([(-0.52, 0), (0.52, 0)] + arc(0.52, 0, 180, 13, (0, 1.05)), Y - 0.08, Y + 0.08, '3a6fd0', shine=0.6, at=(xx, 0, 0.55))
                ball(w, (xx, f * 0.76, 1.55), 0.2, LIGHT, glow=0.95); w.ring((xx, f * 0.76, 1.24), [(0, 0.05), (0.1, 0.16), (0.16, 0.16)], GOLD, sides=10, shine=1.0)
            if i < 2: w.box((xx + s * 1.02, 0, 1.6), (0.32, 1.42, 2.75), 'f4f7fd', bevel=0.06); ball(w, (xx + s * 1.02, -0.72, 2.98), 0.16, GOLD); ball(w, (xx + s * 1.02, 0.72, 2.98), 0.16, GOLD)
        # pillars beside the doors, each carries a lamp
        for f in (-1, 1):
            w.ring((s * 2.66, f * 0.78, 0), [(0, 0.34), (0.16, 0.34), (0.22, 0.24), (2.75, 0.2), (2.86, 0.32), (2.98, 0.34)], 'f7f9ff', sides=14, smooth=False, shine=0.6); w.ring((s * 2.66, f * 0.78, 0.2), [(0, 0.27), (0.1, 0.27)], GOLD, sides=14, shine=1.0); w.ring((s * 2.66, f * 0.78, 2.98), [(0, 0.36), (0.09, 0.36)], GOLD, sides=14, shine=1.0)
            ball(w, (s * 2.66, f * 0.78, 3.28), 0.25, LIGHT, glow=0.95)
    # the arch: marble and blue stones with a golden edge
    n = 13
    for i in range(n):
        a0, a1 = 180 * i / n, 180 * (i + 1) / n; o = arc(3.05, a0, a1, 4, (0, 2.72), 0.68) + arc(2.42, a1, a0, 4, (0, 2.78), 0.52); w.slab(o, -0.72, 0.72, 'f7f9ff' if i % 2 else BLUE, shine=0.6, vary=0.04)
    for f in (-1, 1):
        for rr, z, k, c in ((3.08, 2.72, 0.68, GOLD), (2.42, 2.78, 0.52, GOLD)): w.stroke([(q[0], f * 0.74, q[1]) for q in arc(rr, 0, 180, 25, (0, z), k)], 0.075, c)
    # above it: wall, walk for the archers (its floor is 5.14 high), slim balustrade
    for s in (-1, 1): w.slab([(s * q[0], q[1]) for q in ([(0, 4.78), (3.1, 4.78), (3.1, 2.9)] + arc(3.05, 4, 90, 9, (0, 2.72), 0.68))][::s], -0.62, 0.62, STONE)
    w.box((0, 0, 4.82), (6.1, 1.55, 0.14), GOLD, shine=1.0, bevel=0.03); w.box((0, 0, 5.02), (6.1, 1.8, 0.24), 'f4f7fd', bevel=0.05)
    for f in (-1, 1):
        w.box((0, f * 0.8, 5.62), (5.9, 0.16, 0.10), GOLD, shine=1.0, bevel=0.03)
        for i in range(17): w.ring((-2.8 + i * 0.35, f * 0.8, 5.14), [(0, 0.075), (0.18, 0.085), (0.3, 0.05), (0.44, 0.07)], 'ffffff', sides=6, smooth=True)
    w.ring((0, 0, 5.1), [(0, 0.62), (0.2, 0.62), (0.3, 0.42), (0.62, 0.3), (0.72, 0.42), (0.8, 0.42)], GOLD, sides=16, shine=1.0)
    made = [w.done()]
    # the crest: a golden sun around a blue jewel; it turns
    c = Piece('sun', (0, 0, 6.72)); c.slab(star(16, 0.98, 0.66), -0.06, 0.06, GOLD, shine=1.0, glow=0.15); c.slab(star(8, 1.12, 0.45, turn=90 + 11.25), -0.09, 0.09, PALE, shine=1.0, glow=0.25)
    c.ring((0, 0, 0), [(-0.15, 0.55), (-0.11, 0.6), (0.11, 0.6), (0.15, 0.55)], GOLD, sides=24, shine=1.0, axis='Y'); c.ring((0, 0, 0), [(-0.27, 0.2), (-0.2, 0.4), (0.2, 0.4), (0.27, 0.2)], LIGHT, sides=8, glow=0.9, shine=1.0, axis='Y'); made.append(c.done())
    # doors: blue leaves with a golden border; shut they show one sun
    for s, name in ((-1, 'door_l'), (1, 'door_r')): # hinge at the outer edge
        d = Piece(name, (s * 2.36, 0, 0)); k = -s; X = [0.03 + 2.29 * i / 12 for i in range(13)]; top = lambda q: ARCH(2.36 - q)
        flip = lambda o: o if k > 0 else o[::-1]
        def leaf(m, y, color, **kw): o = [(m, m)] + [(2.385 - m, m)] + [(q, top(q) - m) for q in X[::-1] if m <= q <= 2.385 - m]; d.slab(flip([(k * a, b) for a, b in o]), -y, y, color, **kw)
        leaf(0.03, 0.13, GOLD, shine=1.0); leaf(0.17, 0.155, DOOR, shine=0.7)
        for f in (-1, 1):
            Y = f * 0.17; mid = (k * 2.32, 1.95)
            half = lambda o: [q for q in o if q[0] * k <= 2.30]
            for i in range(9): # rays of the half sun
                a = math.radians(-90 + 180 * i / 8); a = math.pi - a if k > 0 else a; long = 1.42 if i % 2 == 0 else 1.05; e = (mid[0] + math.cos(a) * long, mid[1] + math.sin(a) * long); b = (mid[0] + math.cos(a) * 0.62, mid[1] + math.sin(a) * 0.62)
                if abs(math.cos(a)) > 0.05: d.stroke([(b[0], Y, b[1]), ((b[0] * 2 + e[0]) / 3, Y, (b[1] * 2 + e[1]) / 3), (e[0], Y, e[1])], 0.05, PALE, glow=0.15); d.ring((e[0], Y, e[1]), [(-0.05, 0.1), (0.05, 0.1)], GOLD, sides=8, shine=1.0, axis='Y')
            side = (90, 270) if k > 0 else (-90, 90)
            d.slab(arc(0.62, *side, 13, (mid[0] - k * 0.02, mid[1])), Y - 0.05, Y + 0.05, GOLD, shine=1.0); d.slab(arc(0.46, *side, 13, (mid[0] - k * 0.02, mid[1])), Y - 0.08, Y + 0.08, LIGHT, glow=0.85, shine=1.0)
            for z0, turn in ((0.62, 1), (3.0, -1)): d.stroke([(k * (0.42 + 0.34 * (1 - j / 16) * math.cos(j * 0.42 + 1.6) + 0.3), Y, z0 + turn * 0.34 * (1 - j / 16) * math.sin(j * 0.42 + 1.6)) for j in range(15)], 0.032, PALE) # scrolls
            for z in (0.5, 1.35, 2.2): d.box((k * 0.16, Y, z), (0.34, 0.12, 0.2), PALE, shine=1.0, bevel=0.04)
        made.append(d.done())
    # flags on the two great towers; the pole is their hinge
    for s, name in ((-1, 'flag_l'), (1, 'flag_r')):
        g = Piece(name, (s * 4.15, 0, 8.4)); g.stroke([(0, 0, -0.35), (0, 0, 0.95)], 0.035, GOLD); ball(g, (0, 0, 1.0), 0.08, PALE)
        W = lambda u: 0.10 * math.sin(u * 5.5) * u; bm = bmesh.new(); L = [(bm.verts.new((u * 1.15, W(u), 0.88 - 0.10 * u)), bm.verts.new((u * 1.15, W(u), 0.28 + 0.12 * u))) for u in [i / 10 for i in range(11)]]
        for a, b in zip(L, L[1:]): bm.faces.new((a[0], b[0], b[1], a[1]))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.03); g._keep(bm, BLUE, 0.12, 0.5, smooth=True); g.slab(star(5, 0.16, 0.07, (0.42, 0.58)), -0.02, 0.14, PALE, glow=0.3); made.append(g.done())
    return made


def wings():
    made = []
    for s, name in ((1, 'wing_l'), (-1, 'wing_r')):
        w = Piece(name); arm = [Vector((s * x, y, z)) for x, y, z in [(0.0, 0.0, 0.0), (0.32, 0.10, 0.30), (0.72, 0.16, 0.56), (1.10, 0.14, 0.60), (1.38, 0.10, 0.42)]]
        def on(t): t *= 4; i = min(int(t), 3); return arm[i].lerp(arm[i + 1], t - i)
        up = Vector((0, -1, 0))
        for n, long, wide, tint, off in [(11, 1.25, 0.24, 'dfeaff', 0.03), (10, 0.80, 0.22, 'f4f8ff', -0.01), (9, 0.45, 0.20, 'ffffff', -0.05)]:
            for i in range(n):
                t = i / (n - 1); a = math.radians(-96 + 88 * t ** 1.3); way = Vector((s * math.cos(a), 0.05, math.sin(a)))
                w.feather(on(t) + Vector((0, off, 0)), way, long * (0.72 + 0.45 * math.sin(t * 2.4)), wide, up, tint if i % 2 else 'fff3d0', 0.10)
        for i in range(26): m = on(i / 26); r = 0.12 - 0.07 * i / 26; w.ring(m - Vector((0, 0.05, 0)), [(-r, r * 0.35), (-r * 0.5, r * 0.9), (r * 0.5, r * 0.9), (r, r * 0.35)], GOLD if i in (0, 1, 2, 12, 13) else 'ffffff', sides=6, shine=0.9)
        made.append(w.done(smooth=True))
    return made


for name, make, view, size in [('gate', gate, (0.25, -1, 0.6), 17), ('wings', wings, (0.2, -1, 0.3), 3.4)]:
    bpy.ops.wm.read_factory_settings(use_empty=True); made = make()
    bpy.ops.export_scene.gltf(filepath=f'{out}/helpers/{name}.glb', export_format='GLB', export_vertex_color='ACTIVE', export_all_vertex_colors=False)
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'VERTEX'; sc.display.shading.show_cavity = True; sc.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); w.color = (0.03, 0.12, 0.25); sc.world = w; sc.display.shading.background_type = 'WORLD'
    if name == 'gate' and '--open' in sys.argv: made[2].rotation_euler.z = 0.9; made[3].rotation_euler.z = -0.9
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = size; way = Vector(view).normalized()
    cam.location = Vector((0, 0, 4.0 if name == 'gate' else 0)) + way * 30; cam.rotation_euler = (-way).to_track_quat('-Z', 'Y').to_euler(); sc.render.resolution_x, sc.render.resolution_y = 1300, 800; sc.render.filepath = f'{pics}/{name}.png'; bpy.ops.render.render(write_still=True)
