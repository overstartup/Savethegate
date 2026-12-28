"""Parts for the islands of the road map (islands.py). Units: the island is 4 wide, its ground is z = 0, the camera looks from -y.

Everything that moves is a function of t, 0..1 over one loop, and must look the same at 0 and 1: whole turns, sines,
or a row of equal things where each one takes the place of the next.
"""
import math, random
import bpy
import numpy as np
from mathutils import Matrix, Vector

TAU = math.tau
MODELS = 'C:/ov371/tools/models/'
LOOP = 64.0 # Blender frames in one loop, for recorded animations
moves = []
_mats = {}


def every(f): moves.append(f); return f
def wave(t, k=1, phase=0.0): return math.sin(TAU * (t * k + phase))


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    moves.clear(); _mats.clear(); random.seed(4)


# ------------------------------------------------------------------ paint

def rgb(h): return tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)) + (1.0,)


class Nodes:
    def __init__(self, name):
        self.m = bpy.data.materials.new(name); self.m.use_nodes = True; self.t = self.m.node_tree
        self.b = next(n for n in self.t.nodes if n.type == 'BSDF_PRINCIPLED')
    def new(self, kind, **inputs):
        n = self.t.nodes.new('ShaderNode' + kind)
        for k, x in inputs.items():
            if k in n.inputs: n.inputs[k].default_value = x
            else: setattr(n, k, x)
        return n
    def wire(self, a, b): self.t.links.new(a, b)
    def mix(self, a, b, f, how='MIX'):
        n = self.new('Mix', data_type='RGBA', blend_type=how)
        for s, x in ((n.inputs[0], f), (n.inputs[6], a), (n.inputs[7], b)):
            if isinstance(x, bpy.types.NodeSocket): self.wire(x, s)
            else: s.default_value = x
        return n.outputs[2]
    def ramp(self, f, *stops):
        n = self.new('ValToRGB'); e = n.color_ramp.elements
        while len(e) < len(stops): e.new(0.5)
        for x, (at, c) in zip(e, stops): x.position = at; x.color = c if len(c) == 4 else (*c, 1)
        self.wire(f, n.inputs[0]); return n.outputs[0]


def mat(color, rough=0.75, glow=0.0, metal=0.0, vary=0.22, scale=2.5, top=None, clear=1.0, edge=0.35):
    """color with soft blotches, dark corners and light edges. top: another colour where it faces the sky (snow, moss)."""
    key = (color, rough, glow, metal, vary, scale, top, clear, edge)
    if key in _mats: return _mats[key]
    n = Nodes(color); c = rgb(color); vary *= 0.62
    dark = tuple(x * (1 - vary) ** 2 for x in c[:3]) + (1,); light = tuple(min(x * (1 + vary) ** 2 + 0.02 * vary, 1) for x in c[:3]) + (1,)
    noise = n.new('TexNoise', Scale=scale, Detail=4.0); place = n.new('TexCoord'); n.wire(place.outputs['Object'], noise.inputs['Vector'])
    out = n.ramp(noise.outputs[0], (0.32, dark), (0.68, light)); geo = n.new('NewGeometry')
    if top:
        up = n.new('SeparateXYZ'); n.wire(geo.outputs['Normal'], up.inputs[0])
        add = n.new('Math', operation='MULTIPLY_ADD'); n.wire(noise.outputs[0], add.inputs[0]); add.inputs[1].default_value = 0.5; n.wire(up.outputs[2], add.inputs[2])
        out = n.mix(out, rgb(top), n.ramp(add.outputs[0], (0.72, (0, 0, 0)), (0.86, (1, 1, 1))))
    if not glow:
        ao = n.new('AmbientOcclusion', Distance=0.35); shade = n.ramp(ao.outputs['AO'], (0.15, (0.30, 0.30, 0.42)), (0.85, (1, 1, 1)))
        out = n.mix(out, shade, 1.0, 'MULTIPLY')
        rim = n.new('LayerWeight', Blend=0.35); out = n.mix(out, light, n.ramp(rim.outputs['Facing'], (0.45, (0, 0, 0)), (1.0, (edge,) * 3)), 'SCREEN')
    n.wire(out, n.b.inputs['Base Color']); n.b.inputs['Roughness'].default_value = rough; n.b.inputs['Metallic'].default_value = metal
    if glow: n.wire(out, n.b.inputs['Emission Color']); n.b.inputs['Emission Strength'].default_value = soft(glow)
    if clear < 1: n.b.inputs['Alpha'].default_value = clear; n.m.surface_render_method = 'BLENDED'
    _mats[key] = n.m; return n.m


def soft(glow): return glow if glow < 1 else 0.85 + 0.17 * glow # more would burn to white


def pulse(material, low, high, k=1, phase=0.0):
    b = next(n for n in material.node_tree.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Emission Strength']
    every(lambda t: setattr(b, 'default_value', soft(low) + (soft(high) - soft(low)) * (0.5 + 0.5 * wave(t, k, phase))))
    return material


def crystal_mat(color, glow=0.55):
    """Bright at the tip and at the edges, deep inside."""
    key = ('crystal', color)
    if key in _mats: return _mats[key]
    n = Nodes('crystal ' + color); c = rgb(color); place = n.new('TexCoord'); part = n.new('SeparateXYZ'); n.wire(place.outputs['Generated'], part.inputs[0])
    body = n.ramp(part.outputs[2], (0.0, tuple(x * 0.35 for x in c[:3])), (0.6, c[:3]), (1.0, tuple(x + (1 - x) * 0.65 for x in c[:3])))
    rim = n.new('LayerWeight', Blend=0.4); out = n.mix(body, (1, 1, 1, 1), n.ramp(rim.outputs['Facing'], (0.35, (0, 0, 0)), (1.0, (0.55,) * 3)))
    n.wire(out, n.b.inputs['Base Color']); n.wire(out, n.b.inputs['Emission Color']); n.b.inputs['Emission Strength'].default_value = glow; n.b.inputs['Roughness'].default_value = 0.12
    pulse(n.m, glow * 0.7, glow * 1.35, 1, random.random()); _mats[key] = n.m; return n.m


def pool_mat(deep, shallow, foam='ffffff', scale=3.2, glow=0.25):
    """Still water: light lines wander over it."""
    n = Nodes('pool'); place = n.new('TexCoord'); a = n.new('TexVoronoi', voronoi_dimensions='4D', feature='SMOOTH_F1', Scale=scale); push = n.new('Mapping')
    n.wire(place.outputs['Object'], push.inputs[0]); n.wire(push.outputs[0], a.inputs['Vector'])
    out = n.ramp(a.outputs['Distance'], (0.10, rgb(deep)), (0.48, rgb(shallow)), (0.70, rgb(foam)))
    n.wire(out, n.b.inputs['Base Color']); n.wire(out, n.b.inputs['Emission Color']); n.b.inputs['Emission Strength'].default_value = glow; n.b.inputs['Roughness'].default_value = 0.15
    def go(t): a.inputs['W'].default_value = 0.45 * math.cos(TAU * t); push.inputs['Location'].default_value[2] = 0.15 * math.sin(TAU * t)
    every(go); return n.m


def flow_mat(*stops, glow=0.3, scale=(9.0, 1.3), length=1.0, clear=False):
    """Water, lava or steam that runs along v of the mesh's uv. Two noises, one a loop ahead, blend into each other: no jump."""
    n = Nodes('flow'); uv = n.new('TexCoord'); two = []
    for i in (0, 1):
        m = n.new('Mapping'); m.inputs['Scale'].default_value = (scale[0], scale[1], 1); n.wire(uv.outputs['UV'], m.inputs[0])
        x = n.new('TexNoise', Scale=1.0, Detail=3.0); n.wire(m.outputs[0], x.inputs['Vector']); two.append((m, x))
    blend = n.new('Mix'); n.wire(two[0][1].outputs[0], blend.inputs[2]); n.wire(two[1][1].outputs[0], blend.inputs[3])
    out = n.ramp(blend.outputs[0], *[(at, rgb(c)) for at, c in stops])
    n.wire(out, n.b.inputs['Base Color']); n.wire(out, n.b.inputs['Emission Color']); n.b.inputs['Emission Strength'].default_value = glow; n.b.inputs['Roughness'].default_value = 0.25
    if clear: # fades away at its lower end
        part = n.new('SeparateXYZ'); n.wire(uv.outputs['UV'], part.inputs[0]); n.wire(n.ramp(part.outputs[1], (0.80, (1, 1, 1)), (1.0, (0, 0, 0))), n.b.inputs['Alpha']); n.m.surface_render_method = 'BLENDED'
    def go(t):
        blend.inputs[0].default_value = t
        for i in (0, 1): two[i][0].inputs['Location'].default_value[1] = -(t - i) * length * scale[1]
    every(go); return n.m


# ------------------------------------------------------------------ shapes

def thing(verts, faces, material, at=(0, 0, 0), smooth=False, uv=None, parent=None):
    me = bpy.data.meshes.new('m'); me.from_pydata([tuple(p) for p in verts], [], [tuple(f) for f in faces]); me.update()
    if smooth: me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    if uv is not None:
        layer = me.uv_layers.new()
        for loop in me.loops: layer.data[loop.index].uv = uv[loop.vertex_index]
    me.materials.append(material); o = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(o); o.location = at; o.parent = parent; return o


def hold(at=(0, 0, 0), parent=None):
    o = bpy.data.objects.new('hold', None); bpy.context.collection.objects.link(o); o.location = at; o.parent = parent; return o


def lathe(profile, material, at=(0, 0, 0), n=24, smooth=True, parent=None, squash=1.0):
    """profile: (radius, height) from below to above."""
    V = [(r * math.cos(TAU * i / n), r * math.sin(TAU * i / n) * squash, z) for r, z in profile for i in range(n)]
    F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(profile) - 1) for i in range(n)]
    F += [tuple(range(n))[::-1], tuple(range((len(profile) - 1) * n, len(profile) * n))]
    o = thing(V, F, material, at, smooth, parent=parent)
    if smooth: m = o.modifiers.new('e', 'EDGE_SPLIT'); m.split_angle = math.radians(38)
    return o


def ball(at, r, material, parent=None, squash=1.0, n=16):
    return lathe([(r * math.sin(math.pi * i / (n // 2)) + 1e-4, -r * squash * math.cos(math.pi * i / (n // 2))) for i in range(n // 2 + 1)], material, at, n, parent=parent)


def drum(at, r0, r1, h, material, n=16, parent=None, lip=0.0):
    p = [(r0, 0), (r1, h)] if not lip else [(r0 + lip, 0), (r0 + lip, lip), (r0, lip * 1.3), (r1, h - lip * 1.3), (r1 + lip, h - lip), (r1 + lip, h)]
    return lathe(p, material, at, n, parent=parent)


def box(at, size, material, turn=0.0, parent=None, bevel=0.02):
    x, y, z = (s / 2 for s in size); V = [(a * x, b * y, c * z + z) for c in (-1, 1) for b in (-1, 1) for a in (-1, 1)]
    o = thing(V, [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)], material, at, parent=parent); o.rotation_euler.z = turn
    if bevel: m = o.modifiers.new('b', 'BEVEL'); m.width = bevel; m.segments = 2
    return o


def ringy(at, big, small, material, parent=None, n=32, turn=(0, 0, 0)):
    k = 8; V = [((big + small * math.cos(TAU * j / k)) * math.cos(TAU * i / n), (big + small * math.cos(TAU * j / k)) * math.sin(TAU * i / n), small * math.sin(TAU * j / k)) for i in range(n) for j in range(k)]
    o = thing(V, [(i * k + j, ((i + 1) % n) * k + j, ((i + 1) % n) * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(n) for j in range(k)], material, at, True, parent=parent); o.rotation_euler = turn; return o


def curve(points, n):
    P = [Vector(p) for p in points]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; out = []
    for s in range(n):
        u = s / (n - 1) * (len(P) - 3 - 1e-6); i = int(u); u -= i; a, b, c, d = P[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return out


def rope(points, r0, r1, material, n=18, parent=None, k=9, rough=0.0):
    """A bent limb: roots, branches, pipes, tentacles."""
    C = curve(points, n); V = []; side = Vector((0.3, 0.9, 0.2))
    for i, p in enumerate(C):
        way = (C[min(i + 1, n - 1)] - C[max(i - 1, 0)]).normalized(); a = way.cross(side).normalized(); b = way.cross(a); r = r0 + (r1 - r0) * i / (n - 1)
        for j in range(k): q = r * (1 + rough * random.uniform(-1, 1)); V.append(p + a * q * math.cos(TAU * j / k) + b * q * math.sin(TAU * j / k))
    F = [(i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j) for i in range(n - 1) for j in range(k)] + [tuple(range(k))[::-1], tuple(range((n - 1) * k, n * k))]
    return thing(V, F, material, smooth=True, parent=parent)


def ribbon(points, wide, material, n=30, parent=None, across=(1, 0, 0), bulge=0.03):
    """A band for rivers and falls; v of its uv runs along it. wide: a number or (start, end)."""
    C = curve(points, n); V, U = [], []; w0, w1 = wide if isinstance(wide, tuple) else (wide, wide); m = 7
    for i, p in enumerate(C):
        way = (C[min(i + 1, n - 1)] - C[max(i - 1, 0)]).normalized(); flat = Vector((way.x, way.y, 0)); a = Vector((-way.y, way.x, 0)).normalized() if flat.length > 0.5 else Vector(across)
        if a.dot(Vector(across)) < 0: a = -a
        out = a.cross(way); out = out if out.dot(Vector((0, -0.5, 1))) > 0 else -out; w = w0 + (w1 - w0) * i / (n - 1)
        for j in range(m): s = j / (m - 1) * 2 - 1; V.append(p + a * w * 0.5 * s + out * bulge * (1 - s * s)); U.append((j / (m - 1), i / (n - 1)))
    return thing(V, [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(n - 1) for j in range(m - 1)], material, smooth=True, uv=U, parent=parent)


# ------------------------------------------------------------------ the island itself

class Island:
    """A block of cliffs that ends in a point below; ground on top hangs a little over the edge."""
    def __init__(self, ground, rock, R=2.0, depth=2.1, seed=1, drip=0.2, flat=0.62):
        r = np.random.default_rng(seed); self.R, self.flat = R, flat; n = 96
        a = np.linspace(0, TAU, n, endpoint=False); self.edge = 1 + sum(0.05 / k * np.sin(k * a + r.random() * 6.3) for k in (2, 3, 5, 7))
        # cliffs: flat faces between edges, every ring has edges of its own
        rings = [(0.0, 1.0), (-0.16, 1.0), (-0.42, 0.95), (-0.75, 0.80), (-1.1, 0.63), (-1.5, 0.42), (-1.85, 0.22), (-2.2, 0.03)]
        m = 26; base = np.arange(m) / m * TAU; long = r.uniform(0.75, 1.25, m); V = []
        for j, (z, k) in enumerate(rings):
            b = base + r.uniform(-0.05, 0.05, m) + (j % 2) * 0.12
            for i in range(m):
                e = np.interp(b[i] % TAU, a, self.edge, period=TAU); out = R * k * e * (r.uniform(0.86, 1.08) if 1 < j < 7 else 1.0)
                V.append((out * math.cos(b[i]), out * math.sin(b[i]) * flat, z * depth / 2.2 * (long[i] if 1 < j < 7 else 1) - (0.05 if j == 0 else 0)))
        F = []
        for j in range(len(rings) - 1):
            for i in range(m):
                p, q = j * m + i, j * m + (i + 1) % m; s, u = p + m, q + m
                F += [(p, s, q), (q, s, u)] if (i + j) % 2 else [(p, u, q), (p, s, u)]
        rock_body = thing(V, F, rock); b = rock_body.modifiers.new('b', 'BEVEL'); b.width = 0.018; b.segments = 1; b.limit_method = 'ANGLE'; b.angle_limit = 0.3
        # ground: soft on top, drops of it hang over the edge
        V = []; hang = 0.10 + drip * np.abs(np.sin(a * 11 + 2 * np.sin(a * 3))) * r.uniform(0.5, 1, n)
        for k, z in ((0.0, 0), (0.3, 0), (0.6, 0), (0.85, 0), (0.97, -0.01), (1.03, -0.06), (1.045, -0.5), (1.0, -1.0)):
            for i in range(n):
                h = 0.02 * math.sin(5 * k * math.cos(a[i]) + 1) * math.sin(4 * k * math.sin(a[i])) if k < 0.9 else 0; e = self.edge[i] * k * R
                V.append((e * math.cos(a[i]), e * math.sin(a[i]) * flat, h + (z if z > -0.4 else z * hang[i] - 0.05)))
        thing(V, [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i)[::-1] for j in range(7) for i in range(n)], ground, smooth=True)
        for i in range(5): # crumbs that broke off float below
            w = r.uniform(0, TAU); o = chunk((R * 0.95 * math.cos(w), -0.3 + 0.8 * math.sin(w) * flat, -1.35 - 0.65 * r.random()), r.uniform(0.07, 0.15), rock, seed=i + 40)
            every(lambda t, o=o, z=o.location.z, f=r.random(): setattr(o.location, 'z', z + 0.06 * wave(t, 1, f)))

    def at(self, turn, part=1.0, z=0.0):
        """A place on the ground: turn in degrees, 0 is right, 270 is to the front."""
        w = math.radians(turn); return (self.R * part * math.cos(w), self.R * part * math.sin(w) * self.flat, z)


def chunk(at, r, material, seed=0, squash=0.8, parent=None):
    """A stone."""
    g = random.Random(seed); f = (1 + 5 ** 0.5) / 2; me = bpy.data.meshes.new('c'); import bmesh
    b = bmesh.new(); bmesh.ops.create_icosphere(b, subdivisions=2, radius=r)
    dirs = [Vector((g.gauss(0, 1), g.gauss(0, 1), g.gauss(0, 1))).normalized() for _ in range(9)]
    for p in b.verts:
        for d in dirs: # cut flat faces
            over = p.co.dot(d) - r * 0.78
            if over > 0: p.co -= d * over
        p.co.z *= squash
    b.to_mesh(me); b.free(); me.materials.append(material); o = bpy.data.objects.new('stone', me); bpy.context.collection.objects.link(o); o.location = at; o.parent = parent; o.rotation_euler.z = g.random() * 6; return o


def pond(at, r, material, rim=None, flat=0.62, stones=16, seed=0):
    g = random.Random(seed); n = 40; edge = [r * (1 + 0.08 * math.sin(3 * TAU * i / n + seed) + 0.05 * math.sin(5 * TAU * i / n)) for i in range(n)]
    o = thing([(e * math.cos(TAU * i / n), e * math.sin(TAU * i / n) * flat, 0) for i, e in enumerate(edge)], [tuple(range(n))], material, (at[0], at[1], at[2] + 0.045))
    if rim:
        for i in range(stones): w = TAU * i / stones + g.uniform(-0.1, 0.1); chunk((at[0] + r * 1.07 * math.cos(w), at[1] + r * 1.07 * math.sin(w) * flat, at[2] + 0.03), g.uniform(0.06, 0.11), rim, seed=i + seed * 31)
    return o


# ------------------------------------------------------------------ what stands on it

def crystal(at, h, r, color, lean=(0, 0), turn=0.0, parent=None):
    o = lathe([(r * 0.72, -0.05), (r, h * 0.62), (r * 0.62, h * 0.82), (0.005, h)], crystal_mat(color), at, 6, False, parent); o.rotation_euler = (lean[1], lean[0], turn)
    b = o.modifiers.new('b', 'BEVEL'); b.width = 0.012; b.segments = 1; return o


def bunch(at, h, colors, n=6, seed=0, spread=0.3):
    g = random.Random(seed); crystal(at, h, h * 0.15, colors[0], (0.04, 0), g.random())
    for i in range(n): w = TAU * i / n + g.random() * 0.5; k = g.uniform(0.35, 0.72); crystal((at[0] + spread * math.cos(w) * 0.8, at[1] + spread * math.sin(w) * 0.5, at[2]), h * k, h * k * 0.17, colors[i % len(colors)], (0.45 * math.cos(w), -0.3 * math.sin(w)), g.random())


def sway(o, amount=0.05, k=1, phase=None):
    phase = random.random() if phase is None else phase; x, y = o.rotation_euler.x, o.rotation_euler.y
    every(lambda t: (setattr(o.rotation_euler, 'y', y + amount * wave(t, k, phase)), setattr(o.rotation_euler, 'x', x + amount * 0.5 * wave(t, k, phase + 0.3)))); return o


def pine(at, h, green, snow=None, wood='5a3a22'):
    p = hold(at); drum((0, 0, 0), h * 0.07, h * 0.05, h * 0.3, mat(wood), 8, p); m = mat(green, top=snow) if snow else mat(green)
    for i in range(4):
        r = h * (0.34 - 0.07 * i); z = h * (0.18 + 0.2 * i); n = 14
        V = [((r if j % 2 else r * 0.78) * math.cos(TAU * j / n), (r if j % 2 else r * 0.78) * math.sin(TAU * j / n), z - (0.03 * h if j % 2 else 0)) for j in range(n)] + [(0, 0, z + h * 0.32), (0, 0, z + 0.04 * h)]
        thing(V, [(j, (j + 1) % n, n) for j in range(n)] + [((j + 1) % n, j, n + 1) for j in range(n)], m, parent=p)
    return sway(p, 0.03)


def leafy(at, h, colors, wood='6b4428', seed=0, glow=0.0, bend=0.15):
    """A tree with a bent trunk and round clouds of leaves."""
    g = random.Random(seed); p = hold(at); tip = Vector((bend * h, 0, h * 0.62)); rope([(0, 0, -0.03), (-bend * h * 0.5, 0, h * 0.25), tip], h * 0.085, h * 0.045, mat(wood), parent=p, rough=0.08)
    for i in range(3): w = TAU * i / 3 + 0.5; rope([tip * 0.75, tip + Vector((0.12 * h * math.cos(w), 0.12 * h * math.sin(w), 0.02 * h)), tip + Vector((0.27 * h * math.cos(w), 0.2 * h * math.sin(w), 0.12 * h))], h * 0.035, h * 0.015, mat(wood), 8, p)
    crown = hold(tuple(tip), p)
    for i in range(11):
        w = TAU * i * 0.382; far = h * 0.30 * math.sqrt((i + 0.3) / 11); z = h * (0.26 - 0.9 * far / h) + g.uniform(-0.03, 0.05) * h
        chunk((far * 1.25 * math.cos(w), far * math.sin(w), z), h * g.uniform(0.13, 0.19), mat(colors[i % len(colors)], glow=glow, vary=0.3, scale=6), seed + i, 0.85, crown)
    sway(crown, 0.06); return p


def bare_tree(at, h, wood, seed=0, leaves=None):
    """A crooked, dark tree."""
    g = random.Random(seed); p = hold(at); m = mat(wood, vary=0.35)
    def limb(a, way, long, r, deep):
        mid = a + way * long * 0.5 + Vector((g.uniform(-1, 1), g.uniform(-1, 1) * 0.6, 0)) * long * 0.2; b = a + way * long; rope([a, mid, b], r, r * 0.55, m, 8, p, 7, 0.1)
        if deep == 0:
            if leaves: o = chunk(b, h * g.uniform(0.09, 0.15), mat(g.choice(leaves), vary=0.3, scale=6), g.randrange(999), 0.7, p); sway(o, 0.12)
            return
        for i in range(3 if deep > 1 else 2): limb(b, (way * 0.7 + Vector((g.uniform(-1, 1), g.uniform(-0.6, 0.6), g.uniform(-0.05, 0.7)))).normalized(), long * g.uniform(0.6, 0.78), r * 0.55, deep - 1)
    limb(Vector((0, 0, -0.05)), Vector((g.uniform(-0.2, 0.2), 0, 1)).normalized(), h * 0.42, h * 0.075, 2)
    for i in range(5): w = TAU * i / 5 + g.random(); rope([(0, 0, h * 0.12), (0.10 * h * math.cos(w), 0.08 * h * math.sin(w), 0.03), (0.22 * h * math.cos(w), 0.16 * h * math.sin(w), -0.02)], h * 0.04, h * 0.01, m, 7, p)
    return p


def shroom(at, h, cap, stem='f2e2c8', spots='fff4d8', glow=0.0, wide=0.5, lean=0.0, house=False):
    p = hold(at); p.rotation_euler.y = lean; r = h * wide; s = h * (0.17 if not house else 0.30)
    lathe([(s * 1.25, -0.03), (s, h * 0.2), (s * 0.8, h * 0.55), (s * 0.9, h * 0.68)], mat(stem, vary=0.12), n=14, parent=p); cap_hold = hold((0, 0, h * 0.6), p)
    lathe([(s * 0.8, 0.02 * h), (r * 0.9, -0.04 * h), (r, 0.0), (r * 0.96, 0.08 * h), (r * 0.75, 0.22 * h), (r * 0.42, 0.33 * h), (0.01, 0.38 * h)], mat(cap, 0.45, glow), n=22, parent=cap_hold)
    for i in range(9):
        w = TAU * i * 0.382 + 0.8; q = 0.25 + 0.6 * i / 9; z = 0.38 * h * (1 - q ** 2.2); ball((r * q * math.cos(w), r * q * math.sin(w), z), r * 0.10 * (1.3 - q * 0.6), mat(spots, glow=glow * 1.5), cap_hold, 0.45, 10)
    if house: door(at, s * 1.05, h * 0.36)
    every(lambda t, f=random.random(): setattr(cap_hold, 'scale', (1 + 0.025 * wave(t, 1, f),) * 2 + (1 - 0.04 * wave(t, 1, f),))); return p


def door(at, out, h, wood='6b3f1f', light='ffc65a'):
    x, y, z = at; lathe([(h * 0.30, 0), (h * 0.30, 0.03)], mat(wood), (x, y - out, z + h * 0.42), 14).rotation_euler.x = math.pi / 2
    box((x, y - out - 0.01, z), (h * 0.6, 0.04, h * 0.42), mat(wood)); o = ball((x + h * 0.75, y - out * 0.72, z + h * 0.75), h * 0.13, mat(light, glow=3.0), n=10); return o


def window(at, w, h, light='ffc65a', turn=0.0, glow=2.4):
    p = hold(at); p.rotation_euler.z = turn; m = mat(light, glow=glow, vary=0.1); box((0, 0, 0), (w, 0.03, h * 0.7), m, parent=p, bevel=0); o = lathe([(w / 2, 0), (w / 2, 0.03)], m, (0, 0.015, h * 0.7), 14, parent=p); o.rotation_euler.x = math.pi / 2; return p


def tower(at, r, h, wall, roof, kind='cone', n=16, windows=2, light='ffc65a', gold='f2b93a', flag=None, tall=1.0):
    p = hold(at); lathe([(r * 1.12, -0.04), (r * 1.12, 0.05), (r, 0.08), (r * 0.94, h * 0.86), (r * 1.16, h * 0.93), (r * 1.16, h)], wall, n=n, parent=p)
    if kind == 'cone': lathe([(r * 1.32, h - 0.01), (r * 0.72, h + r * 0.95 * tall), (r * 0.30, h + r * 2.0 * tall), (0.004, h + r * 3.1 * tall)], roof, n=n, parent=p); top = h + r * 3.1 * tall
    elif kind == 'dome':
        lathe([(r * 0.95, h), (r * 1.16, h + r * 0.35), (r * 1.12, h + r * 0.72), (r * 0.82, h + r * 1.12), (r * 0.38, h + r * 1.42), (r * 0.10, h + r * 1.68), (0.004, h + r * 2.1)], roof, n=24, parent=p); top = h + r * 2.1
        ball((0, 0, h + r * 1.8), r * 0.13, mat(gold, 0.25, metal=0.8), p, n=10)
    else: # battlements
        for i in range(8): w = TAU * i / 8 + 0.2; box((r * 1.02 * math.cos(w), r * 1.02 * math.sin(w), h - 0.01), (r * 0.42, r * 0.3, r * 0.42), wall, w + math.pi / 2, p)
        top = h
    for i in range(windows): window((0, -r * 1.0, h * (0.30 + 0.34 * i)), r * 0.40, r * 0.72, light).parent = p
    if flag: banner((0, 0, top - 0.02), 0.36, flag, p)
    return p


def banner(at, h, color, parent=None, wide=0.34):
    """A flag in the wind."""
    p = hold(at, parent); drum((0, 0, 0), 0.012, 0.012, h, mat('e8c25a', 0.3, metal=0.6), 6, p); n = 9; V = [(i / (n - 1) * wide, 0, h - (0.17 + 0.02 * i / n) * j) for j in (0, 1) for i in range(n)]
    o = thing(V, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], mat(color, vary=0.1), smooth=True, parent=p); f = random.random()
    def go(t):
        for j in (0, 1):
            for i in range(n): q = o.data.vertices[j * n + i]; s = i / (n - 1); q.co.y = 0.07 * s * wave(t, 2, f - s * 0.9); q.co.z = V[j * n + i][2] + 0.03 * s * wave(t, 2, f + 0.2 - s * 0.8)
        o.data.update()
    every(go); return p


def column(at, h, r, stone, broken=False, parent=None, n=12):
    p = hold(at, parent); box((0, 0, 0), (r * 2.8, r * 2.8, r * 0.6), stone, parent=p); V = []; high = h * (0.55 if broken else 1.0)
    for z in (r * 0.6, high):
        for i in range(n * 2): q = r * (1 if i % 2 else 0.86) * (1 if z < h * 0.5 else 0.88); V.append((q * math.cos(TAU * i / n / 2), q * math.sin(TAU * i / n / 2), z + (0.12 * h * math.sin(i * 0.9) if broken and z > h * 0.3 else 0)))
    thing(V, [(i, (i + 1) % (2 * n), 2 * n + (i + 1) % (2 * n), 2 * n + i) for i in range(2 * n)] + [tuple(range(2 * n, 4 * n))], stone, parent=p)
    if not broken: box((0, 0, h), (r * 2.8, r * 2.8, r * 0.7), stone, parent=p)
    return p


def gear(at, r, teeth, material, thick=0.09, parent=None, face='front', speed=1, start_at=0.0):
    """Turns by whole teeth, so the loop closes."""
    p = hold(at, parent); V, n = [], teeth * 4
    for z in (-thick / 2, thick / 2):
        for i in range(n): q = r * (1.0 if i % 4 in (1, 2) else 0.80); V.append((q * math.cos(TAU * i / n), q * math.sin(TAU * i / n), z))
        for i in range(n): V.append((r * 0.52 * math.cos(TAU * i / n), r * 0.52 * math.sin(TAU * i / n), z))
    F = []
    for i in range(n): j = (i + 1) % n; F += [(2 * n + i, 2 * n + j, 3 * n + j, 3 * n + i), (j, i, n + i, n + j), (i, j, 2 * n + j, 2 * n + i), (n + j, n + i, 3 * n + i, 3 * n + j)]
    turning = hold((0, 0, 0), p); g = thing(V, F, material, parent=turning); b = g.modifiers.new('b', 'BEVEL'); b.width = 0.012; b.segments = 2; b.limit_method = 'ANGLE'
    for i in range(3): box((0, 0, -thick * 0.3), (r * 1.15, r * 0.14, thick * 0.6), material, math.pi * i / 3, turning)
    drum((0, 0, -thick * 0.7), r * 0.18, r * 0.18, thick * 1.4, material, 12, turning)
    if face == 'front': p.rotation_euler.x = math.pi / 2
    every(lambda t: setattr(turning.rotation_euler, 'z', start_at + TAU * t * speed / teeth)); return p


# ------------------------------------------------------------------ what lives

def drift(n, place, high, r, material, seed=0, k=1, side=0.12, shape=ball):
    """Bubbles, sparks, spores, snow (high < 0), smoke: small balls that come, travel and go."""
    g = random.Random(seed)
    for i in range(n):
        x, y, z = place(g); q = r * g.uniform(0.6, 1.3); o = ball((x, y, z), q, material, n=10); f = i / n + g.random() * 0.03; w = g.random()
        def go(t, o=o, x=x, z=z, f=f, w=w):
            s = (t * k + f) % 1; o.location.z = z + high * s; o.location.x = x + side * math.sin(TAU * (s + w)); o.scale = (max(math.sin(math.pi * s), 0.001) ** 0.6,) * 3
        every(go)


def smoke(at, high, r, color='e8e4e0', n=7, way=(0.35, 0), glow=0.25):
    m = mat(color, 1.0, glow, vary=0.1, clear=0.55)
    for i in range(n):
        o = ball(at, r, m, n=14)
        def go(t, o=o, i=i):
            s = (t + i / n) % 1; o.location = (at[0] + way[0] * s ** 1.4, at[1] + way[1] * s, at[2] + high * s); o.scale = ((0.35 + 1.3 * s) * min(1, (1 - s) * 3.0, s * 8 + 0.01) + 0.001,) * 3
        every(go)


def around(make, n, center, r, high=0.12, flat=0.62, back=False, lean=0.25):
    """n equal things fly in a circle; in one loop each reaches the place of the next one."""
    for i in range(n):
        p = hold(center); make(p)
        def go(t, p=p, i=i):
            w = TAU * (t + i) / n * (-1 if back else 1); p.location = (center[0] + r * math.cos(w), center[1] + r * math.sin(w) * flat, center[2] + high * wave(t, 1, i / n)); p.rotation_euler = (0, lean if back else -lean, w + (math.pi if back else 0))
        every(go)


def bird(color, wing, size=0.2, beak='ffb52e', flap=4):
    """Looks to +y."""
    def make(p):
        q = hold((0, 0, 0), p); q.scale = (size,) * 3; b = ball((0, 0, 0), 0.36, mat(color, vary=0.12), q, n=14); b.scale = (0.8, 1.55, 0.8); ball((0, 0.6, 0.18), 0.26, mat(color, vary=0.12), q, n=12)
        o = lathe([(0.1, 0), (0.005, 0.28)], mat(beak), (0, 0.8, 0.16), 8, parent=q); o.rotation_euler.x = -math.pi / 2; thing([(-0.12, -0.4, 0.05), (0.12, -0.4, 0.05), (0.3, -1.15, 0.08), (0, -1.0, 0.1), (-0.3, -1.15, 0.08)], [(0, 1, 2, 3, 4)], mat(wing), parent=q)
        for s in (-1, 1):
            h = hold((s * 0.2, 0.05, 0.12), q); a = thing([(0, 0.32, 0), (s * 0.7, 0.42, 0), (s * 1.45, 0.0, 0), (s * 0.95, -0.25, 0), (s * 0.5, -0.38, 0), (0, -0.34, 0)], [(0, 1, 2, 3, 4, 5)], mat(wing), parent=h); m = a.modifiers.new('s', 'SOLIDIFY'); m.thickness = 0.06
            every(lambda t, h=h, s=s: setattr(h.rotation_euler, 'y', s * (0.15 + 0.65 * wave(t, flap))))
        for s in (-1, 1): ball((s * 0.2, 0.72, 0.26), 0.055, mat('101418'), q, n=8)
    return make


def fish(color, fin, size=0.2):
    """Looks to +y, beats its tail."""
    def make(p):
        q = hold((0, 0, 0), p); q.scale = (size,) * 3; ball((0, 0, 0), 0.4, mat(color, 0.4), q, n=16).scale = (0.55, 1.5, 0.9); tail = hold((0, -0.5, 0), q)
        for V in ([(0, 0, 0), (0, -0.55, 0.42), (0, -0.38, 0), (0, -0.55, -0.42)], [(0, 0.75, 0.32), (0, 0.4, 0.62), (0, 0.1, 0.3)]): o = thing(V, [tuple(range(len(V)))], mat(fin, 0.4), parent=tail); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = 0.06
        ringy((0, 0.16, 0), 0.32, 0.05, mat('ffffff'), q, turn=(math.pi / 2, 0, 0)).scale = (0.62, 1, 1); every(lambda t: setattr(tail.rotation_euler, 'z', 0.5 * wave(t, 4)))
        for s in (-1, 1): ball((s * 0.17, 0.38, 0.08), 0.07, mat('101418'), q, n=8)
    return make


def flutter(color, size=0.13):
    """A butterfly or moth."""
    def make(p):
        m = mat(color, glow=0.8, vary=0.1); q = hold((0, 0, 0), p); q.scale = (size,) * 3; ball((0, 0, 0), 0.14, mat('2a2a3a'), q, n=8).scale = (0.7, 2.6, 0.7)
        for s in (-1, 1):
            h = hold((0, 0, 0.05), q); thing([(0, 0.25, 0), (s * 0.55, 0.85, 0), (s * 1.0, 0.7, 0), (s * 0.85, 0.05, 0), (s * 0.75, -0.55, 0), (s * 0.3, -0.7, 0), (0, -0.15, 0)], [(0, 1, 2, 3, 4, 5, 6)], m, parent=h); every(lambda t, h=h, s=s: setattr(h.rotation_euler, 'y', -s * (0.45 + 0.75 * wave(t, 5))))
    return make


def load(file, big, paint=None):
    """A free model (Quaternius, CC0), standing on 0, its longest side is big."""
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{MODELS}{file}.glb'); new = [o for o in bpy.data.objects if o not in old]
    for o in [o for o in new if o.name.startswith('Icosphere')]: new.remove(o); bpy.data.objects.remove(o)
    for m in {s.material for o in new if o.type == 'MESH' for s in o.material_slots if s.material}:
        b = next((x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'), None)
        if b:
            b.inputs['Metallic'].default_value = 0
            for x in m.node_tree.nodes if file.endswith('Chest_Gold') else []:
                if x.type == 'TEX_IMAGE': # its wood is almost black
                    p = np.empty(len(x.image.pixels), np.float32); x.image.pixels.foreach_get(p); p = p.reshape(-1, 4); high = p[:, :3].max(1); dark = high < 0.42; p[dark, :3] = (0.35 + high[dark, None]) * np.array((0.95, 0.5, 0.22)); x.image.pixels.foreach_set(p.ravel()); x.image.update(); x.image.pack()
            if paint and b.inputs['Base Color'].links: # another colour over the model's own
                n = m.node_tree; mix = n.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'SCREEN'; mix.inputs[0].default_value = 0.8; mix.inputs[7].default_value = rgb(paint); s = b.inputs['Base Color'].links[0].from_socket; n.links.new(s, mix.inputs[6]); n.links.new(mix.outputs[2], b.inputs['Base Color'])
    return new


def model(file, at, big, turn=0.0, play=None, times=1, tilt=(0, 0), parent=None, paint=None):
    """play: name of a recorded movement, repeated so often in one loop."""
    new = load(file, big, paint); rigs = [o for o in new if o.animation_data]
    for o in rigs:
        for track in list(o.animation_data.nla_tracks): o.animation_data.nla_tracks.remove(track)
        o.animation_data.action = None
    acts = [a for a in bpy.data.actions if play and a.name.split('|')[-1].split('.')[0] == play]
    if acts and rigs:
        a = acts[-1]; rig = next((o for o in rigs if o.type == 'ARMATURE'), rigs[0]); long = a.frame_range[1] - a.frame_range[0]; strip = rig.animation_data.nla_tracks.new().strips.new('s', 0, a)
        if a.slots and not strip.action_slot: strip.action_slot = a.slots[0]
        strip.scale = LOOP / times / long; strip.repeat = times + 1; bpy.context.scene.frame_set(0)
    bpy.context.view_layer.update(); deps = bpy.context.evaluated_depsgraph_get(); P = []
    for o in new:
        if o.type == 'MESH': e = o.evaluated_get(deps); P += [e.matrix_world @ v.co for v in e.data.vertices]
    lo = Vector([min(p[k] for p in P) for k in range(3)]); hi = Vector([max(p[k] for p in P) for k in range(3)]); outer = hold(at, parent); shift = hold((0, 0, 0), outer); shift.location = -Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    for o in new:
        if o.parent is None: o.parent = shift
    outer.scale = (big / max(hi - lo),) * 3; outer.rotation_euler = (tilt[0], tilt[1], turn); return outer


def bob(o, amount=0.08, k=1, phase=0.0):
    z = o.location.z; every(lambda t: setattr(o.location, 'z', z + amount * wave(t, k, phase))); return o


# ------------------------------------------------------------------ light and camera

def studio(size, key=(1.0, 0.95, 0.86), fill=(0.62, 0.78, 1.0), power=3.6, sky=0.75, wide=5.0, mid=0.22):
    sc = bpy.context.scene; cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = wide
    way = Vector((0, -1, 0.52)).normalized(); cam.rotation_euler = (-way).to_track_quat('-Z', 'Y').to_euler(); cam.location = way * 20 + Vector((0, 0, mid))
    for rot, p, c in (((0.72, 0.38, 0.55), power, key), ((1.15, -0.75, -0.8), power * 0.35, fill), ((-1.0, 0.2, 0.2), power * 0.5, fill)):
        s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); s.data.energy = p * 0.78; s.data.color = c; s.data.angle = 0.12; s.rotation_euler = rot; sc.collection.objects.link(s)
    w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (*fill, 1); w.node_tree.nodes['Background'].inputs[1].default_value = sky * 0.55; sc.world = w
    sc.render.engine = 'BLENDER_EEVEE'; sc.eevee.taa_render_samples = 24; sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x = sc.render.resolution_y = size; sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'


def pose(t):
    f = t * LOOP; bpy.context.scene.frame_set(int(f), subframe=f % 1)
    for m in moves: m(t)
