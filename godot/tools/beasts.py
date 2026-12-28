"""Rebuilds free animated models (Quaternius, CC0) as our own sea monsters: their skeleton and movements, our shapes and colors.
blender -b --factory-startup -P beasts.py -- MODELS_FOLDER OUT_FOLDER PREVIEW_FOLDER [name ...]
Color goes to COLOR.rgb (sRGB), glow to COLOR.a, shine to UV.x; UV.y and UV2 keep the resting place for the skin pattern."""
import math, random, re, sys
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix

models, out, pics, *only = sys.argv[sys.argv.index('--') + 1:]
MOVES = ['Idle', 'Walk', 'Run', 'Death', 'HitReact', 'HitRecieve', 'Punch', 'Weapon', 'Sword', 'Bite_Front', 'Bite_InPlace', 'Headbutt', 'Jump', 'Flying_Idle', 'Fast_Flying', 'Tentacle_Idle', 'Tentacle_Attack2', 'Tentacle_Attack', 'Tentacle_Poke']


def rgb(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


class Beast:
    def __init__(self, path):
        bpy.ops.wm.read_factory_settings(use_empty=True); random.seed(4)
        bpy.ops.import_scene.gltf(filepath=f'{models}/{path}.glb')
        self.arm = next((o for o in bpy.data.objects if o.type == 'ARMATURE'), None)
        if not self.arm: # a thing, not a creature: one bone that never moves
            bpy.ops.object.armature_add(); self.arm = bpy.context.object; self.arm.data.bones[0].name = 'Root'; self.arm.animation_data_create()
        a = self.arm.animation_data; a.action = None
        while a.nla_tracks: a.nla_tracks.remove(a.nla_tracks[0])
        for act in list(bpy.data.actions):
            words = act.name.split('|'); cut = {'Tentacle_Idl': 'Tentacle_Idle', 'Tentacle_Att': 'Tentacle_Attack', 'Tentacle_Pok': 'Tentacle_Poke'} # Blender shortens long names
            name = next((cut.get(w, w) for w in words if cut.get(w, w) in MOVES), None)
            if name and name not in bpy.data.actions: act.name = name
            elif act.name not in MOVES: bpy.data.actions.remove(act)
        for o in list(bpy.data.objects):
            if o.name.startswith('Icosphere'): bpy.data.objects.remove(o)
        for b in self.arm.pose.bones: b.matrix_basis = Matrix()
        bpy.context.view_layer.update()
        self.parts = [] # (points, faces, color per corner, glow, shine, {bone: weights})
        for o in [o for o in bpy.data.objects if o.type == 'MESH']:
            self.take(o); bpy.data.objects.remove(o)

    def bone(self, n): return self.arm.matrix_world @ self.arm.data.bones[n].head_local

    def take(self, o):
        """An imported mesh becomes plain arrays in world space."""
        m = o.data; P = np.array([o.matrix_world @ v.co for v in m.vertices]); faces = [tuple(p.vertices) for p in m.polygons]
        names = [mat.name for mat in m.materials]; pic = None
        uv = m.uv_layers.active
        for mat in m.materials:
            for n in mat.node_tree.nodes:
                if n.type == 'TEX_IMAGE' and n.image: pic = np.array(n.image.pixels[:]).reshape(n.image.size[1], n.image.size[0], -1)
        C = np.zeros((len(m.loops), 3)); mats = []
        for p in m.polygons:
            mats.append(re.sub(r'\.\d+$', '', names[p.material_index]))
            if pic is not None:
                for l in p.loop_indices:
                    u, v = uv.data[l].uv; h, w = pic.shape[:2]; C[l] = pic[min(int((v % 1) * h), h - 1), min(int((u % 1) * w), w - 1), :3]
        W = {}
        if not o.vertex_groups and o.parent_type != 'BONE': W['Root'] = np.ones(len(P))
        elif o.parent_type == 'BONE': W[o.parent_bone] = np.ones(len(P)); P += np.array(self.bone(o.parent_bone) - o.matrix_world.translation) # the importer puts weapons beside the hand
        else:
            for v in m.vertices:
                for g in v.groups:
                    if g.weight > 0: W.setdefault(o.vertex_groups[g.group].name, np.zeros(len(P)))[v.index] = g.weight
        self.parts.append(dict(P=P, F=faces, C=C, mats=mats, G=np.zeros(len(C)), S=np.full(len(C), 0.35), W=W, name=o.name))

    def paint(self, table, part=None):
        """Material name -> (color, glow, shine), or a function of the middle of the face."""
        for p in self.parts if part is None else [part]:
            l = 0
            for f, mat in zip(p['F'], p['mats']):
                rule = table.get(mat)
                if callable(rule): rule = rule(p['P'][list(f)].mean(0))
                if rule: c, g, s = rule; p['C'][l:l + len(f)] = rgb(c); p['G'][l:l + len(f)] = g; p['S'][l:l + len(f)] = s
                l += len(f)

    def recolor(self, fn, part):
        for i in range(len(part['C'])): part['C'][i] = fn(part['C'][i])

    def add(self, P, F, color, weights, glow=0.0, shine=0.4):
        """color: hex, or one hex per point; weights: a bone, or {bone: value per point}."""
        P = np.array(P, float); n = sum(len(f) for f in F)
        if isinstance(weights, str): weights = {weights: np.ones(len(P))}
        if isinstance(color, str): C = np.tile(rgb(color), (n, 1))
        else: C = np.array([color[i] for f in F for i in f])
        G = np.full(n, glow) if np.isscalar(glow) else np.array([glow[i] for f in F for i in f])
        self.parts.append(dict(P=P, F=F, C=C, mats=[''] * len(F), G=G, S=np.full(n, shine), W=weights, name='add'))

    def eyes(self, mat, above=0.0):
        """Middle and size of the left and right eye."""
        out = []
        for s in (-1, 1):
            Q = np.vstack([p['P'][list(f)] for p in self.parts for f, m in zip(p['F'], p['mats']) if m == mat and p['P'][list(f)].mean(0)[0] * s > 0.05 and p['P'][list(f)].mean(0)[2] > above]); out.append((s, Q.min(0), Q.max(0)))
        return out

    def brows(self, mat, color, bone, above=0.0, thick=0.09):
        """Heavy brows, low towards the nose: nobody looks sleepy any more."""
        for s, lo, hi in self.eyes(mat, above):
            wide, tall = hi[0] - lo[0], hi[2] - lo[2]; y = lo[1] - 0.02; mid = (lo[0] + hi[0]) / 2
            self.lathe([((mid + s * wide * 0.75, y + 0.16, hi[2] + tall * 0.14), thick * 0.4, thick * 0.5), ((mid + s * wide * 0.3, y + 0.02, hi[2] - tall * 0.02), thick, thick * 1.2), ((mid - s * wide * 0.3, y, hi[2] - tall * 0.28), thick * 1.1, thick * 1.2), ((mid - s * wide * 0.62, y + 0.04, hi[2] - tall * 0.46), thick * 0.5, thick * 0.5)], color, bone, sides=7)

    def lathe(self, rings, color, weights, sides=12, **k):
        """rings: (middle, radius x, radius y) joined to a skin; frames follow the path."""
        P, F = [], []; mids = [Vector(r[0]) for r in rings]
        for i, (m, rx, ry) in enumerate(rings):
            way = (mids[min(i + 1, len(mids) - 1)] - mids[max(i - 1, 0)]).normalized()
            x = way.cross(Vector((0, 1, 0))); x = x.normalized() if x.length > 0.05 else Vector((1, 0, 0)); y = way.cross(x)
            P += [Vector(m) + x * math.cos(a) * rx + y * math.sin(a) * ry for a in [math.tau * j / sides for j in range(sides)]]
        for i in range(len(rings) - 1):
            for j in range(sides): a, b = i * sides + j, i * sides + (j + 1) % sides; F.append((a, a + sides, b + sides, b))
        F.append(tuple(range(sides))); F.append(tuple(reversed(range(len(P) - sides, len(P)))))
        if isinstance(weights, list): # one {bone: w} per ring
            W = {}
            for i, r in enumerate(weights):
                for b, w in r.items(): W.setdefault(b, np.zeros(len(P)))[i * sides:(i + 1) * sides] = w
            weights = W
        if isinstance(color, list): color = [rgb(color[i // sides]) for i in range(len(P))]
        if 'glow' in k and isinstance(k['glow'], list): k['glow'] = [k['glow'][i // sides] for i in range(len(P))]
        self.add(P, F, color, weights, **k)

    def spike(self, at, way, long, wide, bone, low='7a2a22', high='ff8a5c', glow=0.0, bend=0.12):
        at, way = Vector(at), Vector(way).normalized(); side = way.cross(Vector((0.3, 0.2, 1))).normalized()
        self.lathe([(at + way * long * t + side * long * bend * t * t, wide * r, wide * r) for t, r in [(-0.1, 1), (0.25, 0.82), (0.6, 0.45), (1, 0.03)]],
                   [low, low, high, high], bone, sides=6, glow=[0, 0, glow, glow], shine=0.6)

    def ball(self, at, size, color, bone, glow=0.0, shine=0.7, n=10):
        x, y, z = size if hasattr(size, '__len__') else (size,) * 3; at = Vector(at); rings = []
        for i in range(n // 2 + 1): a = math.pi * i / (n // 2); rings.append((at + Vector((0, 0, -math.cos(a) * z)), max(math.sin(a), 0.02) * x, max(math.sin(a), 0.02) * y))
        self.lathe(rings, color, bone, sides=n, glow=glow, shine=shine)

    def finish(self, name, tris=9000, low=0.55, belly=None):
        allP = np.vstack([p['P'] for p in self.parts]); lo, hi = allP.min(0), allP.max(0); bones = [b.name for b in self.arm.data.bones]; made = []
        for i, p in enumerate(self.parts):
            m = bpy.data.meshes.new(f'm{i}'); m.from_pydata(p['P'].tolist(), [], p['F']); m.update(); o = bpy.data.objects.new(f'p{i}', m); bpy.context.collection.objects.link(o)
            if p['name'] == 'add': # make sure all faces look outwards
                b = bmesh.new(); b.from_mesh(m); order = {tuple(sorted(f)): k for k, f in enumerate(p['F'])}
                bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(m); b.free()
                start = np.cumsum([0] + [len(f) for f in p['F']]); C, G, S = p['C'].copy(), p['G'].copy(), p['S'].copy()
                for f in m.polygons:
                    k = f.index; old = p['F'][k]
                    for l in f.loop_indices: j = start[k] + old.index(m.loops[l].vertex_index); p['C'][l], p['G'][l], p['S'][l] = C[j], G[j], S[j]
            # light from above and dark folds, painted in
            N = np.array([v.normal for v in m.vertices]); fold = np.zeros(len(N)); near = np.zeros(len(N))
            for e in m.edges:
                a, b = e.vertices; way = p['P'][b] - p['P'][a]; way /= np.linalg.norm(way) + 1e-9
                fold[a] += N[a] @ way; fold[b] -= N[b] @ way; near[[a, b]] += 1
            fold = np.clip(fold / np.maximum(near, 1), -0.5, 0.5); h = (p['P'][:, 2] - lo[2]) / (hi[2] - lo[2])
            light = (low + (1 - low) * np.clip(h * 1.15, 0, 1)) * (1 + 0.16 * N[:, 2]) * (1 - 0.9 * np.clip(fold, 0, 1) + 0.5 * np.clip(-fold, 0, 1))
            loops = np.array([l.vertex_index for l in m.loops]); k = np.where(p['G'] > 0.15, 1.0, light[loops])[:, None]
            C = np.clip(p['C'] * k, 0, 1)
            col = m.color_attributes.new('Color', 'FLOAT_COLOR', 'CORNER'); col.data.foreach_set('color', np.hstack([C, p['G'][:, None]]).astype('f4').ravel()); m.color_attributes.active_color = col
            R = (p['P'][loops] - lo) / (hi[2] - lo[2]); u = m.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', np.stack([p['S'], 1 - R[:, 2]], 1).astype('f4').ravel())
            u2 = m.uv_layers.new(name='Rest'); u2.data.foreach_set('uv', np.stack([R[:, 0], 1 - R[:, 1]], 1).astype('f4').ravel())
            for b, w in p['W'].items():
                g = o.vertex_groups.new(name=b)
                for idx in np.nonzero(w > 0.01)[0]: g.add([int(idx)], float(w[idx]), 'REPLACE')
            m.polygons.foreach_set('use_smooth', [True] * len(m.polygons)); made.append(o)
        bpy.ops.object.select_all(action='DESELECT')
        for o in made: o.select_set(True)
        bpy.context.view_layer.objects.active = made[0]; bpy.ops.object.join(); body = made[0]; body.name = name
        have = sum(len(f.vertices) - 2 for f in body.data.polygons)
        if have > tris: mod = body.modifiers.new('thin', 'DECIMATE'); mod.ratio = tris / have; bpy.ops.object.modifier_apply(modifier='thin')
        have = sum(len(f.vertices) - 2 for f in body.data.polygons)
        mat = bpy.data.materials.new('beast'); mat.use_nodes = True; t = mat.node_tree; n = t.nodes.new('ShaderNodeVertexColor'); n.layer_name = 'Color'
        g = t.nodes.new('ShaderNodeGamma'); g.inputs[1].default_value = 2.2; t.links.new(n.outputs['Color'], g.inputs[0]); bs = t.nodes['Principled BSDF']
        t.links.new(g.outputs[0], bs.inputs['Base Color']); t.links.new(g.outputs[0], bs.inputs['Emission Color']); t.links.new(n.outputs['Alpha'], bs.inputs['Emission Strength']); bs.inputs['Roughness'].default_value = 0.5
        body.data.materials.clear(); body.data.materials.append(mat)
        body.data.transform(self.arm.matrix_world.inverted()); body.parent = self.arm; body.matrix_parent_inverse = Matrix(); body.matrix_basis = Matrix()
        body.modifiers.new('rig', 'ARMATURE').object = self.arm
        for o in list(bpy.data.objects):
            if o not in (body, self.arm) and o.type == 'MESH': bpy.data.objects.remove(o)
        self.arms_down(); self.report(name, have, hi[2] - lo[2])
        bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', export_format='GLB', export_animation_mode='ACTIONS', export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_influence_nb=4, export_optimize_animation_size=True)
        self.preview(name, lo, hi)

    def arms_down(self, degrees=52, forward=22):
        """The free resting pose holds the arms out like a scarecrow: hang them, ready to fight."""
        act = bpy.data.actions.get('Idle')
        if not act or 'UpperArm.L' not in self.arm.pose.bones: return
        self.play(act); a, b = map(int, act.frame_range); turn = self.arm.matrix_world.to_3x3().normalized(); new = []
        for f in range(a, b + 1):
            bpy.context.scene.frame_set(f)
            for s, l in ((1, 'L'), (-1, 'R')):
                p = self.arm.pose.bones[f'UpperArm.{l}']; at = Matrix.Translation(p.head)
                r = Matrix.Rotation(math.radians(-forward * s), 3, 'Z') @ Matrix.Rotation(math.radians(degrees * s), 3, 'Y')
                p.matrix = at @ (turn.inverted() @ r @ turn).to_4x4() @ at.inverted() @ p.matrix; new.append((f, p, p.rotation_quaternion.copy()))
        for f, p, q in new: p.rotation_quaternion = q; p.keyframe_insert('rotation_quaternion', frame=f)
        self.play(None)

    def play(self, act):
        a = self.arm.animation_data; a.action = act
        if act and act.slots: a.action_slot = act.slots[0]
        for b in self.arm.pose.bones: b.matrix_basis = Matrix()

    def report(self, name, tris, tall):
        """How fast the ground passes under the feet, and when a blow reaches furthest."""
        sc = bpy.context.scene; fps = sc.render.fps; print(f'DONE {name} tris={tris} tall={tall:.2f}')
        for act in bpy.data.actions:
            self.play(act); a, b = map(int, act.frame_range); track = {}
            for f in range(a, b + 1):
                sc.frame_set(f)
                for n in ['Foot.L', 'Foot.R', 'Middle1.L', 'Middle1.R', 'Head', 'Head3', 'Mouth', 'Tentacle15']:
                    if n in self.arm.pose.bones: track.setdefault(n, []).append(self.arm.matrix_world @ self.arm.pose.bones[n].head)
            if act.name in ('Walk', 'Run') and 'Foot.L' in track:
                v = []
                for n in ('Foot.L', 'Foot.R'):
                    p = track[n]; low = min(q.z for q in p); high = max(q.z for q in p)
                    v += [(q.y - r.y) * fps for r, q in zip(p, p[1:]) if q.z < low + 0.25 * (high - low)]
                print(f'   {act.name} speed={np.percentile(v, 75):.2f} ({np.percentile(v, 75) / tall:.2f} of its height per second) long={(b - a) / fps:.2f}')
            elif act.name in ('Punch', 'Weapon', 'Sword', 'Bite_Front', 'Bite_InPlace', 'Headbutt', 'Tentacle_Attack', 'Tentacle_Attack2'):
                print(f'   {act.name} long={(b - a) / fps:.2f}', {n: round(min(range(len(p)), key=lambda i: p[i].y) / fps, 2) for n, p in track.items() if 'Foot' not in n})
        self.play(None)

    def preview(self, name, lo, hi):
        if not bpy.data.actions: bpy.data.actions.new('Idle')
        sc = bpy.context.scene; big = max(hi - lo) * 1.15; mid = Vector((lo + hi) / 2)
        cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = big
        sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sun.data.energy = 3.2; sun.rotation_euler = (0.7, 0.3, 0.4); sc.collection.objects.link(sun)
        w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0.10, 0.28, 0.40, 1); sc.world = w
        sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x = sc.render.resolution_y = 420; sc.view_settings.view_transform = 'Standard'
        names = [a.name for a in bpy.data.actions]; pick = lambda *l: next((n for n in l if n in names), None)
        shots = [(pick('Idle', 'Flying_Idle', 'Tentacle_Idle'), 0.3, 25), (pick('Run', 'Walk', 'Fast_Flying', 'Tentacle_Poke'), 0.25, 40), (pick('Weapon', 'Sword', 'Bite_Front', 'Punch', 'Tentacle_Attack'), 0.45, 30), (pick('Idle', 'Flying_Idle', 'Tentacle_Idle'), 0.3, 205)]
        shots = [(s[0] or names[0], *s[1:]) for s in shots]
        for i, (act, t, yaw) in enumerate(shots):
            act = bpy.data.actions[act]; self.play(act); a, b = act.frame_range; sc.frame_set(int(a + (b - a) * t))
            y, p = math.radians(yaw), math.radians(22); way = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
            cam.location = mid + way * 40; cam.rotation_euler = (-way).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = f'{pics}/{name}_{i}.png'; bpy.ops.render.render(write_still=True)


def crab():
    b = Beast('crab/Crab_Enemy'); p = b.parts[0]; P = p['P']
    # claws grow: every loose piece far out and high
    near = [[] for _ in P]
    for f in p['F']:
        for i in range(len(f)): near[f[i]].append(f[i - 1]); near[f[i - 1]].append(f[i])
    seen = np.zeros(len(P), bool)
    for s in range(len(P)):
        if seen[s]: continue
        piece = [s]; seen[s] = True
        for v in piece:
            for w in near[v]:
                if not seen[w]: seen[w] = True; piece.append(w)
        mid = P[piece].mean(0)
        if abs(mid[0]) > 0.75 and mid[2] > 0.6: root = np.array([math.copysign(0.72, mid[0]), 0, 0.75]); P[piece] = root + (P[piece] - root) * 1.75
        elif abs(mid[0]) > 0.6 and mid[2] < 0.5: P[piece] = P[piece] * [1.28, 1.2, 1.15]
    eye = lambda m: ('10202c', 0, 1.0) if m[2] > 0.5 else ('2a0610', 0, 0.2)
    b.paint({'Main': lambda m: ('f07a3c', 0, 0.55) if m[2] < 0.32 and abs(m[0]) < 0.7 else ('e0312b', 0, 0.75), 'Main_Dark': ('8c1428', 0, 0.6), 'White': ('fff1d0', 0, 0.8), 'Black': eye})
    for s, lo, hi in b.eyes('Black', 0.55):
        c = (lo + hi) / 2; y = lo[1]; b.ball((c[0], y + 0.05, c[2] - 0.04), (0.15, 0.10, 0.19), '5dfff0', 'Head2', glow=0.85, n=12); b.ball((c[0] - s * 0.03, y - 0.03, c[2] - 0.04), (0.05, 0.05, 0.12), '061a20', 'Head2', n=8)
    b.brows('Black', '8c1428', 'Head2', 0.55, 0.10)
    for x, y, z, l in [(0, 0.1, 1.42, 0.5), (0.34, 0.12, 1.36, 0.42), (-0.34, 0.12, 1.36, 0.42), (0.17, 0.45, 1.25, 0.45), (-0.17, 0.45, 1.25, 0.45), (0.55, 0.3, 1.1, 0.34), (-0.55, 0.3, 1.1, 0.34)]:
        b.spike((x, y, z), (x * 0.9, y * 1.3, 0.8), l, 0.13, 'Head3' if z > 1.2 else 'Head2', '8c1428', 'ffb46a')
    b.finish('crab', low=0.5)


def lanternfin():
    b = Beast('monsters/Fish')
    b.paint({'Fish_Main': lambda m: ('8fd8d0', 0, 0.7) if m[2] < 0.35 else ('2286a8', 0, 0.8), 'Fish_Secondary': ('4be0d8', 0.12, 0.7), 'Fish_Flaps': ('8a6ae0', 0.08, 0.6), 'Eye_White': lambda m: ('fff6d8', 0, 0.9) if m[2] < 1.0 else ('ffe45c', 0.75, 1), 'Eye_Black': ('0a0f1c', 0, 0.9), 'Tongue': ('c23a6a', 0, 0.8)})
    b.brows('Eye_White', '14506e', 'Head2', 1.0, 0.13)
    path = [((0, -0.35, 2.05), 0.13), ((0, -0.75, 2.75), 0.10), ((0, -1.35, 3.05), 0.075), ((0, -1.95, 2.85), 0.06), ((0, -2.15, 2.5), 0.05)]
    b.lathe([(p, r, r) for p, r in path], ['1c5f80', '1c5f80', '3aa0b8', '7fe8e0', 'fff2a0'], 'Head3', sides=7, glow=[0, 0, 0, 0.3, 0.8])
    b.ball((0, -2.15, 2.25), (0.26, 0.26, 0.34), 'fff08a', 'Head3', glow=1.0)
    for i in range(5): b.spike((0, 0.95 + 0.05 * i, 2.0 - 0.36 * i), (0, 1, 0.5 - 0.15 * i), 0.62 - 0.07 * i, 0.12, ['Head3', 'Head2', 'Head2', 'Head', 'Head'][i], '1c5f80', '57e6dc', 0.15)
    b.finish('lanternfin', low=0.6)


def jelly():
    """Its own body on the ghost's skeleton: the arms become whips."""
    b = Beast('monsters/Ghost'); b.parts = []
    bell = [(0.10, 3.28, 'c9fbff', 0.35), (0.62, 3.16, '7ff0ff', 0.3), (1.02, 2.82, '48c8ff', 0.25), (1.24, 2.36, '6a8cff', 0.25), (1.34, 2.02, 'c07bff', 0.35), (1.20, 1.90, 'ff8af0', 0.45), (0.85, 1.98, '8a4ae0', 0.3), (0.2, 2.1, '6a3ad0', 0.3)]
    b.lathe([((0, 0, z), r, r) for r, z, _, _ in bell], [c for *_, c, _ in bell], 'Head', sides=20, glow=[g for *_, g in bell], shine=1.0)
    for i in range(10): a = math.tau * i / 10; b.ball((math.cos(a) * 0.86, math.sin(a) * 0.86, 2.92), (0.15, 0.15, 0.1), 'e8ffff', 'Head', glow=0.8, n=6)
    for i in range(20): a = math.tau * i / 20; b.ball((math.cos(a) * 1.3, math.sin(a) * 1.3, 1.95), 0.13, 'ff9af2', 'Head', glow=0.6, n=6)
    for s in (-1, 1):
        b.ball((s * 0.42, -1.10, 2.42), (0.24, 0.14, 0.30), 'ffffff', 'Head', glow=0.5, n=10); b.ball((s * 0.40, -1.22, 2.38), (0.12, 0.07, 0.17), '1a1050', 'Head', n=8)
        b.lathe([((s * 0.72, -1.12, 2.80), 0.07, 0.05), ((s * 0.42, -1.22, 2.76), 0.09, 0.06), ((s * 0.16, -1.24, 2.62), 0.03, 0.03)], '4a3ad0', 'Head', sides=6)
    levels = [('Head', 2.1), ('Torso', 1.6), ('Body1', 1.3), ('Body2', 1.05), ('Body3', 0.8), ('Body4', 0.5)]
    def hang(z): # weights by height, soft between two bones
        for (hb, hz), (lb, lz) in zip(levels, levels[1:]):
            if z >= hz: return {hb: 1.0}
            if z > lz: t = (hz - z) / (hz - lz); return {hb: 1 - t, lb: t}
        return {'Body4': 1.0}
    for i in range(9):
        a = math.tau * (i + 0.5) / 9; long = 2.1 + 0.35 * math.sin(i * 2.4); r = 0.95
        rings = [((math.cos(a) * (r - 0.25 * t + 0.10 * math.sin(t * 9 + i)), math.sin(a) * (r - 0.25 * t) + 0.08 * math.cos(t * 8 + i), 2.0 - long * t), 0.075 * (1 - 0.75 * t), 0.075 * (1 - 0.75 * t)) for t in np.linspace(0, 1, 9)]
        b.lathe(rings, ['a06bff', '8f7bff', '7a94ff', '6ab0ff', '5ccaff', '5ee0ff', '7af0ff', 'a0f8ff', 'd8ffff'], [hang(q[0][2]) for q in rings], sides=6, glow=[0.25 + 0.07 * k for k in range(9)], shine=0.9)
    for i in range(4): # frilled inner arms
        a = math.tau * i / 4 + 0.5
        rings = [((math.cos(a) * 0.3, math.sin(a) * 0.3, 2.0 - 1.45 * t), (0.17 + 0.07 * (k % 2)) * (1 - 0.8 * t), (0.17 + 0.07 * (k % 2)) * (1 - 0.8 * t)) for k, t in enumerate(np.linspace(0, 1, 11))]
        b.lathe(rings, ['ff7ae0', 'ffa8f0'] * 5 + ['ffd0fa'], [hang(q[0][2]) for q in rings], sides=7, glow=0.4)
    for s, l in ((1, 'L'), (-1, 'R')): # whips
        J = [Vector((s * 0.75, 0, 2.0))] + [b.bone(f'{n}.{l}') for n in ('UpperArm', 'LowerArm', 'Middle1', 'Middle3')]; J[1] = (J[0] + J[2]) / 2; J.append(J[4] + (J[4] - J[3]) * 2.2)
        W = [{f'Shoulder.{l}': 1.0}, {f'UpperArm.{l}': 1.0}, {f'LowerArm.{l}': 0.6, f'UpperArm.{l}': 0.4}, {f'Middle1.{l}': 0.7, f'LowerArm.{l}': 0.3}, {f'Middle3.{l}': 1.0}, {f'Middle3.{l}': 1.0}]
        b.lathe([(j, r, r) for j, r in zip(J, (0.2, 0.17, 0.14, 0.13, 0.17, 0.03))], ['8a5cf0', '8a5cf0', '6ab0ff', '5ee0ff', 'ff9af2', 'ffe0ff'], W, sides=8, glow=[0.2, 0.2, 0.3, 0.4, 0.7, 0.9], shine=0.9)
    b.finish('jelly', low=0.85)


def pirate():
    b = Beast('pirates/Skeleton2')
    for p in b.parts:
        if 'Weapon' in p['name']: # a rusty sabre: longer and wider
            m = b.bone('Middle1.L'); q = np.array(m); p['P'] = q + (p['P'] - q) * [1.5, 1.75, 1.5]; b.recolor(lambda c: c * 0.75 + rgb('9a5a34') * 0.25, p)
        else: b.recolor(lambda c: np.clip((c - 0.5) * 1.15 + 0.5, 0, 1) * [0.92, 0.98, 0.90], p); p['S'][:] = 0.3
    H = 1.40 # tricorn hat on the skull
    P, F, C, n = [], [], [], 24
    for r, h, c in [(0.05, 0.36, '26363e'), (0.21, 0.31, '26363e'), (0.27, 0.10, '1d2c34'), (0.285, 0.05, 'd8a23a'), (0.29, 0.0, 'd8a23a'), (0.52, 0.02, '2c3f48'), (0.55, 0.0, 'e0b04a'), (0.53, -0.03, '1d2c34'), (0.28, -0.04, '1d2c34')]:
        for j in range(n):
            a = math.tau * j / n; curl = max(0, r - 0.3) * 1.15 * (0.5 - 0.5 * math.cos(3 * (a + math.pi / 2))); squeeze = 1 - 0.55 * curl
            P.append((math.cos(a) * r * squeeze, 0.10 + math.sin(a) * r * squeeze, H + h + curl)); C.append(rgb(c))
    for i in range(8):
        for j in range(n): F.append((i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n))
    F.append(tuple(reversed(range(n)))); b.add(P, F, C, 'Head', shine=0.25)
    for x, y, z, c in [(0.0, -0.225, H + 0.20, 'f2ead0')]: b.ball((x, y, z), (0.075, 0.04, 0.075), c, 'Head'); b.ball((0, y - 0.02, z - 0.075), (0.045, 0.03, 0.03), c, 'Head')
    for x, y, z, l, bone in [(0.42, 0.18, 1.42, 0.55, 'Head'), (-0.40, 0.2, 1.42, 0.62, 'Head'), (0.25, 0.42, 1.40, 0.7, 'Head'), (-0.2, 0.44, 1.40, 0.6, 'Head'), (0.0, 0.46, 1.38, 0.75, 'Head')]: # seaweed hair
        b.lathe([((x + 0.05 * math.sin(k * 1.8), y + 0.04 * k / 3, z - l * k / 5), 0.055 * (1 - k / 6), 0.02) for k in range(6)], ['1e6a44', '2a8a50', '2a8a50', '46b45c', '6ad46a', '9aec7a'], [{'Head': 1 - k * 0.12, 'Torso': k * 0.12} for k in range(6)], sides=5)
    b.ball((0.24, -0.12, 0.98), (0.10, 0.04, 0.10), '9a5ce8', 'Torso', n=8)
    b.finish('pirate', tris=9000, low=0.6)


def turtle():
    b = Beast('monsters/Dino'); p = b.parts[0] # no tongue hanging out
    keep = [m != 'Dino_Tongue' for m in p['mats']]; loops = np.repeat(keep, [len(f) for f in p['F']])
    p['F'] = [f for f, k in zip(p['F'], keep) if k]; p['mats'] = [m for m, k in zip(p['mats'], keep) if k]
    for k in 'CGS': p[k] = p[k][loops]
    b.paint({'Dino_Main': ('2f9a7a', 0, 0.45), 'Dino_Secondary': lambda m: ('f0603c', 0, 0.6) if m[2] > 2.6 else ('e0c882', 0, 0.35), 'Eye_White': ('ffd94a', 0.6, 1), 'Eye_Black': ('0c1410', 0, 0.9), 'Dino_Teeth': ('fff4d8', 0, 0.8), 'Dino_Tongue': ('b8344a', 0, 0.7)})
    c = Vector((0, 0.42, 1.52)); R = Vector((1.02, 0.80, 1.12)); P, F, C = [], [], []; rows, cols = 9, 22
    where = lambda u, v: c + Vector((math.sin(u) * math.cos(v) * R.x, math.cos(u) * R.y, math.sin(u) * math.sin(v) * R.z))
    for i in range(rows):
        u = (math.pi * 0.56) * i / (rows - 1)
        for j in range(cols):
            v = math.tau * j / cols; line = (i in (2, 5)) or (i > 2 and i < 8 and (j % 4 == (0 if i < 5 else 2))); q = where(max(u, 0.02), v); bump = 0.0 if line else 0.07
            rim = i >= rows - 2; P.append(c + (q - c) * (1 + bump + (0.12 if rim else 0))); C.append(rgb('d8b468') if rim else rgb('3c3a24') if line else rgb('7d7a3c') if (i + j) % 3 else rgb('8f8a48'))
    for j in range(cols): v = math.tau * j / cols; P.append(where(math.pi * 0.5, v) * 1.0 + (c - where(math.pi * 0.5, v)) * 0.25); C.append(rgb('a88a4c'))
    for i in range(rows):
        for j in range(cols): F.append((i * cols + j, (i + 1) * cols + j, (i + 1) * cols + (j + 1) % cols, i * cols + (j + 1) % cols))
    Z = np.array([p[2] for p in P]); t = np.clip((Z - 0.9) / 0.6, 0, 1); b.add(P, F, C, {'Torso': t, 'Abdomen': 1 - t}, shine=0.55)
    for u, v, l in [(0.0, 0, 0.85), (0.5, 1.57, 0.95), (0.5, 0.5, 0.8), (0.5, 2.64, 0.8), (0.55, -0.6, 0.65), (0.55, 3.74, 0.65), (0.55, -1.57, 0.6), (1.0, 1.57, 0.85), (1.0, 0.85, 0.75), (1.0, 2.29, 0.75), (1.05, 0.1, 0.65), (1.05, 3.04, 0.65), (1.05, -0.7, 0.45), (1.05, 3.84, 0.45)]:
        q = where(max(u, 0.03), v); way = Vector((q - c)).normalized() + Vector((0, 0.15, 0.35)); b.spike(q, way, l, 0.19, 'Torso' if q.z > 1.2 else 'Abdomen', 'a82a24', 'ff9a5a', 0.12)
    for s, l in ((1, 'L'), (-1, 'R')):
        for f, z, w in [(0.25, 0.16, 0.42), (0.6, 0.15, 0.34)]: q = b.bone(f'UpperArm.{l}').lerp(b.bone(f'LowerArm.{l}'), f); b.spike(q + Vector((0, 0.05, 0.12)), (s * 0.3, 0.2, 1), w, 0.11, f'UpperArm.{l}', 'a82a24', 'ff9a5a', 0.1)
        b.spike((s * 0.34, 0.05, 2.85), (s * 0.5, 0.4, 0.7), 0.4, 0.1, 'Head', 'a82a24', 'ff9a5a', 0.1)
    b.brows('Eye_White', '1c5c4a', 'Head', 2.0, 0.11)
    b.finish('turtle', low=0.55)


def kraken():
    b = Beast('monsters/Blue_Demon')
    gold, wood = ('f5b83a', 0.05, 1.0), [p['P'][list(f)].mean(0) for p in b.parts for f, m in zip(p['F'], p['mats']) if m == 'Wood']
    b.paint({'BlueDemon_Main': lambda m: ('22304e', 0, 0.8) if m[2] > 2.42 and abs(m[0]) > 0.42 else ('8fe6d2', 0, 0.6) if m[1] < -0.05 and abs(m[0]) < 0.36 and 0.9 < m[2] < 1.7 else ('1d9a9a', 0, 0.75), 'BlueDemon_Secondary': ('16506a', 0, 0.4), 'Wood': gold, 'Straps': ('c98a2a', 0, 1), 'Eye_White': ('ffe23c', 0.9, 1), 'Eye_Black': ('0a1a10', 0, 1)})
    b.brows('Eye_White', '14305a', 'Head', 2.0, 0.12)
    W = np.array(wood); far = W[W[:, 1].argmin()] ; grip = W[W[:, 1].argmax()]; ax = Vector(far - grip).normalized(); head = Vector(far) - ax * 0.05; side = ax.cross(Vector((0, 0, 1))).normalized() # a great hammer grows out of the club
    b.lathe([(head + side * x, r, r * 0.85) for x, r in [(-0.78, 0.30), (-0.76, 0.42), (-0.56, 0.42), (-0.52, 0.33), (0.52, 0.33), (0.56, 0.42), (0.76, 0.42), (0.78, 0.30)]], ['c98a2a', 'ffd05a', 'ffd05a', 'b87a20', 'b87a20', 'ffd05a', 'ffd05a', 'c98a2a'], 'Middle1.' + ('L' if far[0] > 0 else 'R'), sides=8, shine=1.0)
    b.ball(head - Vector((0, 0, 0)), (0.2, 0.44, 0.2), '5cfff0', 'Middle1.' + ('L' if far[0] > 0 else 'R'), glow=1.0)
    for i in range(9): # the beard of tentacles
        x = (i - 4) / 4; long = 1.05 - 0.35 * abs(x) + 0.08 * (i % 2); rings = []; ws = []
        for k, t in enumerate(np.linspace(0, 1, 8)):
            rings.append(((x * 0.40 + 0.09 * math.sin(t * 6 + i * 1.3) * t + x * 0.18 * t, -0.62 + 0.26 * abs(x) - 0.20 * math.sin(t * 2.6) + 0.02 * (i % 2), 2.02 - long * t), 0.115 * (1 - 0.72 * t), 0.115 * (1 - 0.72 * t))); ws.append({'Head': 1 - 0.55 * t, 'Torso': 0.55 * t})
        b.lathe(rings, ['1d9a9a', '1d9a9a', '1fa8a2', '26b8ac', '34cab8', '56dcc6', '8cecd6', 'c4fae8'], ws, sides=7, shine=0.8)
    for s, l in ((1, 'L'), (-1, 'R')): # coral shoulders and wristbands
        a, e, h = b.bone(f'UpperArm.{l}'), b.bone(f'LowerArm.{l}'), b.bone(f'Middle1.{l}')
        b.ball(a.lerp(e, 0.18) + Vector((0, 0, 0.12)), (0.40, 0.38, 0.27), '24506e', f'UpperArm.{l}', shine=0.9)
        for dx, dy, L in [(0, 0, 0.7), (0.22, -0.14, 0.5), (-0.2, -0.12, 0.5), (0.18, 0.2, 0.55), (-0.18, 0.2, 0.52)]: b.spike(a.lerp(e, 0.18) + Vector((dx * s, dy, 0.28)), (dx * 1.6 * s + 0.25 * s, dy * 1.4, 1), L, 0.13, f'UpperArm.{l}', 'b0482e', 'ffa870', 0.12)
        b.lathe([(e.lerp(h, t), r, r) for t, r in [(0.35, 0.24), (0.4, 0.29), (0.72, 0.29), (0.77, 0.24)]], ['c98a2a', '24506e', '24506e', 'c98a2a'], f'LowerArm.{l}', sides=10, shine=1.0)
    for x, L in [(-0.3, 0.36), (0, 0.6), (0.3, 0.36)]: b.spike((x, 0.02, 2.66 - abs(x) * 0.3), (x * 0.8, 0, 1), L, 0.10, 'Head', 'c98a2a', 'ffe27a', 0.1, 0)
    b.ball((0, -0.42, 2.60), (0.10, 0.08, 0.13), '5cfff0', 'Head', glow=1.0, n=8)
    b.lathe([((0, 0.27, z), r, r * 0.9) for z, r in [(0.98, 0.52), (1.0, 0.60), (1.12, 0.60), (1.14, 0.52)]], ['c98a2a', '24506e', '24506e', 'c98a2a'], 'Hips', sides=16, shine=0.9)
    b.finish('kraken', tris=12000, low=0.55)


def shark():
    b = Beast('pirates/Mako')
    for p in b.parts:
        def f(c):
            grey = c.max() - c.min() < 0.18; return np.clip(c * [0.62, 0.95, 1.18], 0, 1) if grey and 'Weapon' not in p['name'] and c.mean() < 0.75 else c
        b.recolor(f, p)
        if 'Weapon' in p['name']: m = np.array(b.bone('Middle1.L')); p['P'] = m + (p['P'] - m) * [1.5, 1.35, 1.5]
    for s, l in ((1, 'L'), (-1, 'R')):
        a, e = b.bone(f'UpperArm.{l}'), b.bone(f'LowerArm.{l}'); q = a.lerp(e, 0.2)
        b.ball(q + Vector((0, 0, 0.05)), (0.2, 0.19, 0.14), 'c98a2a', f'UpperArm.{l}', shine=1.0)
        for d, L in [(-0.09, 0.2), (0.0, 0.28), (0.09, 0.2)]: b.spike(q + Vector((d * s, 0, 0.15)), (d * 3 * s, 0, 1), L, 0.05, f'UpperArm.{l}', '9aa8b4', 'f4faff', 0, 0)
    b.finish('shark', tris=9000, low=0.6)


def tentacle():
    b = Beast('pirates/Tentacle')
    for p in b.parts: b.recolor(lambda c: rgb('ffc98a') if c[1] > 0.45 and c[2] < 0.5 else rgb('1fa39f') if c.mean() < 0.9 else c, p); p['S'][:] = 0.85
    b.finish('tentacle', tris=2600, low=0.6)


def raider():
    b = Beast('pirates/Small_Ship')
    for p in b.parts: p['P'] = p['P'] @ np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1]]); b.recolor(lambda c: np.clip(c * 1.1, 0, 1), p) # the bow looks to -Y
    P = np.vstack([p['P'] for p in b.parts]); lo, hi = P.min(0), P.max(0); long = hi[1] - lo[1]; mid = (lo + hi) / 2; deck = lo[2] + (hi[2] - lo[2]) * 0.45
    print('   hull', lo.round(2), hi.round(2))
    for y, tall, wide in [(mid[1] + long * 0.12, long * 0.80, long * 0.50), (mid[1] - long * 0.20, long * 0.60, long * 0.38)]:
        b.lathe([((mid[0], y, deck - 0.2), 0.11, 0.11), ((mid[0], y, deck + tall), 0.06, 0.06)], '5a3a24', 'Root', sides=7)
        for z in (0.30, 0.92): b.lathe([((mid[0] - wide * 0.56, y - 0.1, deck + tall * z), 0.05, 0.05), ((mid[0] + wide * 0.56, y - 0.1, deck + tall * z), 0.05, 0.05)], '6e4a2c', 'Root', sides=6)
        n = 8; V = []; F = []; C = [] # a full sail, blown forward, both faces
        for back in (0, 1):
            for r in range(n + 1):
                for c in range(n + 1):
                    u, v = c / n, r / n; belly = math.sin(u * math.pi) * math.sin(v * math.pi) ; V.append((mid[0] + (u - 0.5) * wide * (1.05 - 0.12 * v), y - 0.12 - belly * long * 0.09 + back * 0.05, deck + tall * (0.32 + 0.58 * v) + (0.10 * math.sin(u * math.pi) if r == 0 else 0)))
                    du, dv = (u - 0.5), (v - 0.55); skull = (du / 0.17) ** 2 + (dv / 0.16) ** 2 < 1 or (abs(du) < 0.09 and -0.27 < dv < 0); C.append(rgb('f4ead0') if skull else rgb('a81e26') if c % 2 else rgb('8a161e'))
        m = (n + 1) ** 2
        for back in (0, 1):
            for r in range(n):
                for c in range(n): a = back * m + r * (n + 1) + c; F.append((a, a + 1, a + n + 2, a + n + 1))
        edge = [c for c in range(n + 1)] + [r * (n + 1) + n for r in range(1, n + 1)] + [n * (n + 1) + c for c in range(n - 1, -1, -1)] + [r * (n + 1) for r in range(n - 1, 0, -1)]
        for a, e in zip(edge, edge[1:] + edge[:1]): F.append((a, e, e + m, a + m))
        b.add(V, F, C, 'Root', shine=0.2)
    b.ball((mid[0], hi[1] - 0.15, deck + long * 0.22), 0.15, 'ffd36a', 'Root', glow=1.0)
    for s in (-1, 1):
        for y in (-0.12, 0.12): b.lathe([((mid[0] + s * (hi[0] - lo[0]) * 0.30, mid[1] + y * long, deck + 0.22), 0.13, 0.13), ((mid[0] + s * (hi[0] - lo[0]) * 0.56, mid[1] + y * long, deck + 0.28), 0.10, 0.10)], '20242c', 'Root', sides=8, shine=1.0)
    b.finish('raider', tris=7000, low=0.7)


for make in [raider, crab, lanternfin, jelly, pirate, turtle, kraken, shark, tentacle]:
    if not only or make.__name__ in only: make()
