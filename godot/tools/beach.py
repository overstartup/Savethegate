"""Builds Stage 1's beach: the low sea wall with its gate, palms, rocks, a lighthouse, a gull, a starfish.
blender -b --factory-startup -P beach.py -- ASSETS_FOLDER PREVIEW_FOLDER   (absolute paths)
Shares the tools and the paint of gate.py. Meters, the front is -Y here and +Z in Godot."""
import os
here = os.path.dirname(os.path.abspath(__file__))
exec(open(f'{here}/gate.py', encoding='utf8').read().split('for name, make, view, size in')[0]) # its shapes, not its models
from mathutils import noise
SAND, SAND2, CAP, WOOD, WOOD2 = 'cda56a', 'b58a52', 'e6cd9c', '9a5f34', '7a4826'


def round_tower(w, x, r, high):
    w.ring((x, 0, 0), [(0, r * 1.25), (0.22, r * 1.2), (0.3, r * 1.02), (high, r * 0.95)], SAND, sides=16)
    for z in (0.62, 1.12): w.ring((x, 0, z), [(0, r * 1.0), (0.02, r * 1.04), (0.06, r * 1.04), (0.08, r * 1.0)], SAND2, sides=16)
    w.ring((x, 0, high - 0.1), [(0, r * 1.0), (0.12, r * 1.28), (0.3, r * 1.28)], CAP, sides=16); w.ring((x, 0, high - 0.02), [(0, r * 1.3), (0.08, r * 1.3)], GOLD, sides=16, shine=1.0)
    for i in range(8): a = math.tau * (i + 0.5) / 8; w.box((x + math.cos(a) * r * 1.1, math.sin(a) * r * 1.1, high + 0.32), (0.2, 0.3, 0.28), CAP, turn=Matrix.Rotation(a, 3, 'Z'), bevel=0.04)


def seawall():
    w = Piece('wall')
    for s in (-1, 1):
        round_tower(w, s * 2.05, 0.52, 1.75); round_tower(w, s * 6.1, 0.78, 2.35); round_tower(w, s * 13.0, 0.78, 2.35)
        for row in range(3):
            for i in range(12):
                x = s * (2.75 + i * 0.86 + 0.4 * (row % 2)); w.box((x, 0, 0.2 + row * 0.38), (0.84, 0.86, 0.37), SAND if random.random() < 0.7 else SAND2, vary=0.07, bevel=0.05)
        a, b = sorted((s * 2.5, s * 13.0)); mid = (a + b) / 2
        w.box((mid, 0, 1.2), (b - a, 1.02, 0.14), CAP, bevel=0.04); w.box((mid, 0, 1.11), (b - a, 1.06, 0.05), BLUE, shine=0.7, bevel=0.01)
        for i in range(13): w.box((s * (2.95 + i * 0.8), 0.32, 1.4), (0.42, 0.26, 0.3), CAP, bevel=0.05, vary=0.03)
        for i, x in enumerate((3.9, 8.0, 10.5)): # round shields on both sides
            for f in (-1, 1): Y = f * 0.44; w.ring((s * x, Y, 0.62), [(-0.05, 0.36), (0.05, 0.36)], GOLD, sides=16, shine=1.0, axis='Y'); w.ring((s * x, Y * 1.08, 0.62), [(-0.05, 0.29), (0.05, 0.29)], BLUE, sides=16, shine=0.8, axis='Y'); w.slab(star(5, 0.2, 0.09, (0, 0.62)), Y * 1.12 - 0.05, Y * 1.12 + 0.05, PALE, glow=0.2, shine=1.0, at=(s * x, 0, 0))
        w.ring((s * 2.05, 0, 1.95), [(0, 0.14), (0.16, 0.24), (0.22, 0.24)], GOLD, sides=10, shine=1.0); ball(w, (s * 2.05, 0, 2.3), 0.2, LIGHT, glow=0.95) # lamps
    o = arc(1.75, 0, 180, 15, (0, 1.2), 0.42) + arc(1.5, 180, 0, 15, (0, 1.2), 0.28); w.slab(o, -0.36, 0.36, CAP, shine=0.5)
    for f in (-1, 1): w.stroke([(q[0], f * 0.38, q[1]) for q in arc(1.76, 0, 180, 17, (0, 1.2), 0.42)], 0.05, GOLD)
    made = [w.done()]
    c = Piece('sun', (0, 0, 2.1)); c.slab(star(12, 0.56, 0.38), -0.05, 0.05, GOLD, shine=1.0, glow=0.15); c.slab(star(6, 0.62, 0.26, turn=105), -0.075, 0.075, PALE, shine=1.0, glow=0.25)
    c.ring((0, 0, 0), [(-0.17, 0.12), (-0.13, 0.25), (0.13, 0.25), (0.17, 0.12)], LIGHT, sides=10, glow=0.9, shine=1.0, axis='Y'); made.append(c.done())
    for s, name in ((-1, 'door_l'), (1, 'door_r')):
        d = Piece(name, (s * 1.5, 0, 0)); k = -s
        for i in range(4): x = 0.19 + i * 0.37; d.box((k * x, 0, (1.2 + 0.36 * math.sqrt(max(0, 1 - ((1.5 - x) / 1.5) ** 2))) / 2), (0.36, 0.14, 1.2 + 0.36 * math.sqrt(max(0, 1 - ((1.5 - x) / 1.5) ** 2))), DOOR if i % 2 else BLUE, shine=0.5, bevel=0.03)
        for z in (0.32, 1.0):
            d.box((k * 0.74, 0, z), (1.46, 0.2, 0.12), GOLD, shine=1.0, bevel=0.02)
            for i in range(4): ball(d, (k * (0.19 + i * 0.37), 0, z), 0.12, PALE, n=8)
        made.append(d.done())
    for s, name in ((-1, 'flag_l'), (1, 'flag_r')):
        g = Piece(name, (s * 6.1, 0, 2.6)); g.stroke([(0, 0, -0.35), (0, 0, 1.7)], 0.04, GOLD); ball(g, (0, 0, 1.75), 0.09, PALE); W = lambda u: 0.10 * math.sin(u * 5.5) * u
        bm = bmesh.new(); L = [(bm.verts.new((-s * u * 1.25, W(u), 1.62 - 0.22 * u)), bm.verts.new((-s * u * 1.25, W(u), 0.9 + 0.28 * u))) for u in [i / 10 for i in range(11)]]
        for a, b in zip(L, L[1:]): bm.faces.new((a[0], b[0], b[1], a[1]))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.03); g._keep(bm, BLUE, 0.12, 0.5, smooth=True); g.slab(star(5, 0.18, 0.08, (-s * 0.42, 1.24)), -0.05, 0.12, PALE, glow=0.3); made.append(g.done())
    return made


def palm(lean, high, seed):
    def make():
        random.seed(seed); p = Piece('palm'); at = lambda t: Vector((lean * t ** 1.8, 0, high * t)); n = 13
        for i in range(n): # rings of bark, each a little cup
            a, b = at(i / n), at((i + 1) / n + 0.01); r = 0.24 * (1 - 0.5 * i / n) + (0.12 if i == 0 else 0); bm = bmesh.new(); L = []
            for q, rr in ((a, r * 0.86), (b, r * 1.12)): L.append([bm.verts.new(q + Vector((math.cos(math.tau * j / 9) * rr, math.sin(math.tau * j / 9) * rr, 0))) for j in range(9)])
            for j in range(9): bm.faces.new((L[0][j], L[0][(j + 1) % 9], L[1][(j + 1) % 9], L[1][j]))
            bm.faces.new(L[1]); p._keep(bm, 'c08a52' if i % 2 else 'a87242', 0, 0.2, 0.05)
        top = at(1.0)
        for layer, (count, long, rise) in enumerate(((8, 2.7, 0.25), (7, 2.3, 0.75))):
            for i in range(count):
                a = math.tau * (i + 0.5 * layer) / count + random.uniform(-0.15, 0.15); way = Vector((math.cos(a), math.sin(a), 0)); side = Vector((-way.y, way.x, 0)); l = long * random.uniform(0.9, 1.1); m = 14; bm = bmesh.new(); L = []
                for j in range(m + 1):
                    t = j / m; c = top + way * l * (t - 0.12 * t * t) + Vector((0, 0, l * (rise * t - (0.62 + 0.4 * rise) * t * t) + 0.06)); w = 0.46 * math.sin(math.pi * min(t * 0.92 + 0.1, 1)) ** 0.7 * (1.0 if j % 2 else 0.55) + 0.01
                    L.append((bm.verts.new(c - side * w - Vector((0, 0, w * 0.45))), bm.verts.new(c), bm.verts.new(c + side * w - Vector((0, 0, w * 0.45)))))
                for u, v in zip(L, L[1:]): bm.faces.new((u[0], u[1], v[1], v[0])); bm.faces.new((u[1], u[2], v[2], v[1]))
                bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.025); p._keep(bm, ('2f8a32', '479e36', '23763a')[(i + layer) % 3], 0.04, 0.4, 0.08)
        for i in range(4): a = i * 1.7; ball(p, (top.x + math.cos(a) * 0.22, math.sin(a) * 0.22, top.z - 0.12), 0.15, '6b4024', n=8, shine=0.3)
        return [p.done()]
    return make


def rock(seed, flat, moss):
    def make():
        random.seed(seed); p = Piece('rock'); off = Vector((seed * 7.3, 0, 0))
        for big, x, y in ((1.0, 0, 0), (0.55, 1.0, -0.45), (0.38, -0.95, -0.5)):
            bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
            for v in bm.verts:
                d = v.co.normalized(); n = noise.noise(d * 1.4 + off) * 0.5 + abs(noise.noise(d * 3.1 + off)) * 0.35; q = d * (0.85 + n); q.z = round(q.z * 3.2) / 3.2 * 0.55 + q.z * 0.45; v.co = Vector((q.x * big + x, q.y * big + y, q.z * big * flat))
            p._keep(bm, ('96836a', '867460', 'a3906f')[seed % 3], 0, 0.15, 0.08); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
            if not moss: bm.free(); continue
            for v in bm.verts:
                d = v.co.normalized(); n = noise.noise(d * 1.4 + off) * 0.5 + 0.2 * noise.noise(d * 4 + off); q = d * (0.82 + n); v.co = Vector((q.x * big * 0.92 + x, q.y * big * 0.92 + y, max(q.z, 0) * big * flat * 0.6 + big * flat * 0.46))
            p._keep(bm, '4e9438', 0, 0.2, 0.08, smooth=True)
        return [p.done()]
    return make


def lighthouse():
    p = Piece('lighthouse'); n = 6
    for i in range(n): p.ring((0, 0, i * 1.0), [(0, 1.0 - i * 0.075), (1.0, 1.0 - (i + 1) * 0.075)], 'e8483c' if i % 2 else 'fff8ec', sides=20, smooth=True)
    p.ring((0, 0, 6.0), [(0, 0.6), (0.1, 0.95), (0.25, 0.95)], 'fff8ec', sides=20); p.ring((0, 0, 6.25), [(0, 0.42), (0.8, 0.42)], 'fff2a8', sides=12, glow=0.95); p.ring((0, 0, 7.05), [(0, 0.7), (0.15, 0.62), (0.75, 0.05)], 'e8483c', sides=16); ball(p, (0, 0, 7.9), 0.12, GOLD)
    for i in range(10): a = math.tau * i / 10; p.stroke([(math.cos(a) * 0.88, math.sin(a) * 0.88, 6.2), (math.cos(a) * 0.88, math.sin(a) * 0.88, 6.65)], 0.03, 'ffffff')
    return [p.done()]


def gull():
    b = Piece('body'); b.ring((0, 0, 0), [(-0.42, 0.02), (-0.25, 0.1), (0, 0.13), (0.2, 0.1), (0.34, 0.09), (0.42, 0.03)], 'ffffff', sides=8, axis='Y', smooth=True); b.box((0, -0.5, 0), (0.05, 0.14, 0.04), 'ffb02e'); made = [b.done()]
    for s, name in ((1, 'wing_l'), (-1, 'wing_r')):
        w = Piece(name, (s * 0.07, 0, 0.04))
        for x0, x1, a0, a1, c in ((0, 0.5, 0.3, 0.24, 'ffffff'), (0.5, 0.85, 0.24, 0.12, 'cfd9e6'), (0.85, 1.05, 0.12, 0.02, '30343f')):
            bm = bmesh.new(); z = lambda x: 0.16 * math.sin(x * 2.6); y = lambda x: -0.12 * math.sin(x * 2.2) + 0.2 * x * x; bm.faces.new([bm.verts.new(q) for q in ((s * x0, y(x0) - a0 / 2, z(x0)), (s * x1, y(x1) - a1 / 2, z(x1)), (s * x1, y(x1) + a1 / 2, z(x1)), (s * x0, y(x0) + a0 / 2, z(x0)))]); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.02); w._keep(bm, c, 0.05, 0.3)
        made.append(w.done())
    return made


def starfish():
    p = Piece('starfish'); p.ring((0, 0, 0.02), [(0, 0.12), (0.06, 0.09), (0.08, 0.02)], 'ff9a5c', sides=10)
    for i in range(5): a = math.tau * i / 5; p.feather((0, 0, 0.05), (math.cos(a), math.sin(a), 0), 0.36, 0.17, (0, 0, 1), 'ff8a4c', 0.03)
    return [p.done()]


for name, make, size in [('seawall', seawall, 20), ('palm_1', palm(1.6, 4.6, 1), 9), ('palm_2', palm(-0.7, 5.6, 2), 9), ('rock_1', rock(1, 0.8, True), 5), ('rock_2', rock(2, 1.15, False), 5), ('rock_3', rock(3, 0.6, False), 5), ('lighthouse', lighthouse, 11), ('gull', gull, 3), ('starfish', starfish, 1.2)]:
    bpy.ops.wm.read_factory_settings(use_empty=True); random.seed(3); make()
    bpy.ops.export_scene.gltf(filepath=f'{out}/beach/{name}.glb', export_format='GLB', export_vertex_color='ACTIVE', export_all_vertex_colors=False)
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'VERTEX'; sc.display.shading.show_cavity = True; sc.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); w.color = (0.1, 0.4, 0.55); sc.world = w; sc.display.shading.background_type = 'WORLD'
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = size; way = Vector((0.2, -1, 0.7)).normalized()
    cam.location = Vector((0, 0, size * 0.22 if name[0] in 'pl' else 0.8 if name == 'seawall' else 0)) + way * 30; cam.rotation_euler = (-way).to_track_quat('-Z', 'Y').to_euler(); sc.render.resolution_x, sc.render.resolution_y = 600, 500; sc.render.filepath = f'{pics}/{name}.png'; bpy.ops.render.render(write_still=True)
