"""Blender side: takes the clay (.npz), thins the triangles, adds the bones, writes .glb and a preview picture.
blender -b --factory-startup -P finish.py -- IN_FOLDER OUT_FOLDER PREVIEW_FOLDER name ..."""
import json, math, sys
import bpy
import numpy as np
from mathutils import Vector

src, out, pics, *names = sys.argv[sys.argv.index('--') + 1:]
up = lambda V: np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1)

for name in names:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    d = np.load(f'{src}/{name}.npz'); meta = json.loads(str(d['meta'])); bones = list(meta['bones']); parts = []
    for i, tris in enumerate(meta['lumps']):
        V, F, C, W = (d[f'{k}{i}'] for k in 'VFCW')
        m = bpy.data.meshes.new(f'm{i}'); m.from_pydata(up(V).tolist(), [], F.tolist()); o = bpy.data.objects.new(f'p{i}', m)
        bpy.context.collection.objects.link(o)
        col = m.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT'); rgba = C[:, :4].copy() # stays sRGB: 8 bits are too few for dark linear colors; clay.gdshader converts
        col.data.foreach_set('color', rgba.ravel())
        for b, bone in enumerate(bones):
            g = o.vertex_groups.new(name=bone)
            for level in range(1, 21): # weights in steps of 5%
                idx = np.nonzero(np.round(W[:, b] * 20) == level)[0]
                if len(idx): g.add(idx.tolist(), level / 20, 'REPLACE')
        uv = m.uv_layers.new(name='UVMap'); loops = np.zeros(len(m.loops), 'i4'); m.loops.foreach_get('vertex_index', loops)
        uv.data.foreach_set('uv', np.stack([C[loops, 4], np.zeros(len(loops))], 1).astype('f4').ravel())
        if tris and len(F) > tris:
            mod = o.modifiers.new('thin', 'DECIMATE'); mod.ratio = tris / len(F)
            bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='thin'); o.select_set(False)
        o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); parts.append(o)
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join(); body = parts[0]; body.name = name
    mat = bpy.data.materials.new('clay'); mat.use_nodes = True; tree = mat.node_tree
    node = tree.nodes.new('ShaderNodeVertexColor'); node.layer_name = 'Color'; bsdf = tree.nodes['Principled BSDF']
    tree.links.new(node.outputs['Color'], bsdf.inputs['Base Color']); tree.links.new(node.outputs['Color'], bsdf.inputs['Emission Color'])
    tree.links.new(node.outputs['Alpha'], bsdf.inputs['Emission Strength']); bsdf.inputs['Roughness'].default_value = 0.45
    body.data.materials.clear(); body.data.materials.append(mat)
    arm = None
    if len(bones) > 1:
        a = bpy.data.armatures.new('rig'); arm = bpy.data.objects.new('rig', a); bpy.context.collection.objects.link(arm)
        bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
        for b, (parent, at) in meta['bones'].items():
            e = a.edit_bones.new(b); e.head = (at[0], -at[2], at[1]); e.tail = e.head + Vector((0, 0, 0.1)) # all upright: easy to turn in code
            if parent: e.parent = a.edit_bones[parent]
        bpy.ops.object.mode_set(mode='OBJECT'); body.parent = arm; body.modifiers.new('rig', 'ARMATURE').object = arm
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', export_format='GLB', export_yup=True, export_animations=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_influence_nb=4)
    print('DONE', name, 'tris', sum(len(p.vertices) - 2 for p in body.data.polygons))
    # preview
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'VERTEX'
    sc.display.shading.show_object_outline = True; sc.display.shading.show_cavity = True; sc.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); w.color = (0.12, 0.25, 0.4); sc.world = w; sc.display.shading.background_type = 'WORLD'
    P = np.array([v.co for v in body.data.vertices]); lo, hi = P.min(0), P.max(0); mid = Vector((lo + hi) / 2); big = float(max(hi - lo))
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); bpy.context.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = big * 1.25; sc.render.resolution_x = sc.render.resolution_y = 620
    for k, (yaw, pitch) in enumerate([(28, 12), (-150, 40)]):
        y, p = math.radians(yaw), math.radians(pitch); way = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
        cam.location = mid + way * 20; cam.rotation_euler = (-way).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = f'{pics}/{name}_{k}.png'; bpy.ops.render.render(write_still=True)
