"""Pictures of the coin packs from free models (Quaternius, CC0): blender -b --factory-startup -P treasure.py -- MODELS_FOLDER OUT_FOLDER"""
import math, sys
import bpy
import numpy as np
from mathutils import Vector
models, out = sys.argv[sys.argv.index('--') + 1:]
SETS = { # model, place, size, turn
    'pack_small': [('Gold_Bag', (0, 0, 0), 1.0, 20), ('Coins', (0.75, -0.65, 0), 0.5, 0)],
    'pack_medium': [('Chest_Gold', (0, 0, 0), 1.25, 25), ('Coins', (-1.0, -0.75, 0), 0.6, 40)],
    'pack_large': [('Chest_Gold', (0, 0.3, 0), 1.5, 20), ('Gold_Bag', (-1.25, -0.1, 0), 1.0, -10), ('Gold_Bag', (1.35, 0.0, 0), 0.85, 50), ('Coins', (-0.6, -1.1, 0), 0.7, 10), ('Coins', (0.75, -1.05, 0), 0.8, 80), ('Coins', (0.1, -1.4, 0), 0.55, 140)],
    'coins': [('Coins', (0, 0, 0), 1.0, 15), ('Coins', (0.55, -0.45, 0), 0.75, 90), ('Coins', (-0.6, -0.4, 0), 0.7, 170)],
}
for name, things in SETS.items():
    bpy.ops.wm.read_factory_settings(use_empty=True); pts = []
    for model, at, big, turn in things:
        old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{models}/pirates/{model}.glb'); new = [o for o in bpy.data.objects if o not in old]
        for o in [o for o in new if o.name.startswith('Icosphere')]: new.remove(o); bpy.data.objects.remove(o)
        for m in {s.material for o in new if o.type == 'MESH' for s in o.material_slots if s.material}:
            for n in m.node_tree.nodes:
                if n.type == 'BSDF_PRINCIPLED': n.inputs['Metallic'].default_value = 0
                if n.type == 'TEX_IMAGE' and model == 'Chest_Gold': # its wood is almost black: warm brown reads better on blue
                    p = np.empty(len(n.image.pixels), np.float32); n.image.pixels.foreach_get(p); p = p.reshape(-1, 4)
                    top = p[:, :3].max(1); dark = top < 0.42; p[dark, :3] = (0.35 + top[dark, None]) * np.array((0.95, 0.5, 0.22)); n.image.pixels.foreach_set(p.ravel()); n.image.update(); n.image.pack()
        bpy.context.view_layer.update(); P = [o.matrix_world @ v.co for o in new if o.type == 'MESH' for v in o.data.vertices]
        lo = Vector([min(p[k] for p in P) for k in range(3)]); hi = Vector([max(p[k] for p in P) for k in range(3)]); wide = max(hi - lo)
        hold = bpy.data.objects.new('hold', None); bpy.context.collection.objects.link(hold); mid = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
        shift = bpy.data.objects.new('shift', None); bpy.context.collection.objects.link(shift); shift.parent = hold; shift.location = -mid
        for o in new:
            if o.parent is None: o.parent = shift
        k = big * 1.5 / wide; hold.scale = (k,) * 3; hold.rotation_euler.z = math.radians(turn); hold.location = at; bpy.context.view_layer.update()
        pts += [o.matrix_world @ v.co for o in new if o.type == 'MESH' for v in o.data.vertices]
    sc = bpy.context.scene; cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'
    way = Vector((0.12, -1, 0.55)).normalized(); cam.rotation_euler = (-way).to_track_quat('-Z', 'Y').to_euler(); bpy.context.view_layer.update(); inv = cam.matrix_world.to_3x3().inverted(); q = [inv @ p for p in pts]
    xs, ys = [p.x for p in q], [p.y for p in q]; cam.data.ortho_scale = max(max(xs) - min(xs), max(ys) - min(ys)) * 1.06
    cam.location = cam.matrix_world.to_3x3() @ Vector(((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, 20))
    for rot, power in [((0.7, 0.35, 0.5), 4.2), ((1.1, -0.6, -0.8), 1.8)]: s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); s.data.energy = power; s.rotation_euler = rot; sc.collection.objects.link(s)
    w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0.65, 0.75, 1, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.8; sc.world = w
    sc.render.engine = 'BLENDER_EEVEE'; sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = sc.render.resolution_y = 360; sc.render.filepath = f'{out}/{name}.png'; bpy.ops.render.render(write_still=True); print('DONE', name)
