"""Run Blender in background with --python tools/assets/prepare_fish.py -- PATH_TO_NF_CHAPTER1"""
from pathlib import Path
import hashlib
import sys
import bpy
import bmesh
from mathutils import Vector

sources = sys.argv[sys.argv.index('--')+1:]
source = Path(sources[0]).resolve() / 'assets/creatures'
extras = Path(sources[1]).resolve() if len(sources)>1 else None
out = Path(__file__).resolve().parents[2] / 'assets/fish'
out.mkdir(parents=True, exist_ok=True)
for original, target, digest in [
    ('Meshy_AI_A_highly_realistic_3D_model_of_a_yellow_20260813_animate', 'yellow_perch', '0b058dc3bd2875786da0c983a94f8a681ae37ab01414638b025a9ac159848723'),
    ('Meshy_AI_Golden_Walleye_20261202_texture', 'walleye', 'c6ca1b4a57d2e56b1ad68b48cffda9ef5bae5c6639bdbd778d5d7b6a4f8edaaf'),
    ('NorthernPike', 'northern_pike', 'e75e091195b954975b25d06c685eef4ecb7b31fac5bc185338506a0cb914a657'),
    ('BrookTrout', 'brook_trout', '37bdc1f805a2d27b5407c46d32ec65d41ed04376fb8c005857d59ee4900a5887'),
]:
    external = original.startswith('Meshy_AI_')
    if external != (extras is not None):
        continue
    path = (extras if external else source) / (original + '.glb')
    assert hashlib.sha256(path.read_bytes()).hexdigest() == digest, 'Check changed source rights first'
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path), merge_vertices=True)
    fish, = [o for o in bpy.context.scene.objects if o.type == 'MESH' and len(o.data.vertices)>100]
    bpy.ops.object.select_all(action='DESELECT')
    if fish.parent:
        transform = fish.matrix_world.copy()
        fish.parent = None
        fish.matrix_world = transform
        fish.modifiers.clear()
        fish.vertex_groups.clear()
    fish.select_set(True)
    bpy.context.view_layer.objects.active = fish
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(fish.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.00015)
    bm.to_mesh(fish.data)
    bm.free()
    mod = fish.modifiers.new('Swimmer', 'DECIMATE')
    mod.ratio = min(1, 7000 / len(fish.data.polygons))
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    low = Vector(tuple(min(v.co[i] for v in fish.data.vertices) for i in range(3)))
    high = Vector(tuple(max(v.co[i] for v in fish.data.vertices) for i in range(3)))
    for v in fish.data.vertices:
        v.co = (v.co - (low + high) / 2) / (high.y - low.y)
    for f in fish.data.polygons:
        f.use_smooth = True
    fish.name = target
    fish.data.name = target
    fish.data.update()
    for im in bpy.data.images:
        if max(im.size) > 512:
            im.scale(512, 512)
            im.pack()
    bpy.ops.export_scene.gltf(filepath=str(out / (target + '.glb')), export_format='GLB', use_selection=True,
        export_image_format='JPEG', export_jpeg_quality=92, export_animations=False)
    print('FISH', target, len(fish.data.polygons), 'triangles', flush=True)
