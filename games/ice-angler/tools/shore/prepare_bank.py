"""Blender 5.2, run with --python prepare_bank.py -- /path/to/frozen-shoreline.glb"""
from pathlib import Path
import hashlib
import sys
import bpy
import bmesh
from mathutils import Vector

source = Path(sys.argv[sys.argv.index('--') + 1]).resolve()
assert hashlib.sha256(source.read_bytes()).hexdigest() == '56525fc8f6cb29723d4c97463b74db3464211d3cb3e982d729e2093df8bbfccd'
out = Path(__file__).resolve().parents[2] / 'assets/shore/frozen_shoreline.glb'
out.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source), merge_vertices=True)
bank, = [obj for obj in bpy.context.scene.objects if obj.type == 'MESH']
bpy.context.view_layer.objects.active = bank
bank.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
print('SOURCE', len(bank.data.polygons), tuple(bank.dimensions), flush=True)
bm = bmesh.new()
bm.from_mesh(bank.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.00014)
bm.to_mesh(bank.data)
bm.free()
reduce = bank.modifiers.new('Shoreline LOD', 'DECIMATE')
reduce.ratio = min(1.0, 3000 / len(bank.data.polygons))
reduce.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier=reduce.name)
bank.data.validate(clean_customdata=False)
lo = Vector(min(v.co[i] for v in bank.data.vertices) for i in range(3))
hi = Vector(max(v.co[i] for v in bank.data.vertices) for i in range(3))
center = (lo+hi)*.5
center.z = lo.z
width = max(hi.x-lo.x, hi.y-lo.y)
for vertex in bank.data.vertices:
    vertex.co = (vertex.co-center)/width
for face in bank.data.polygons:
    face.use_smooth = True
bank.name = bank.data.name = 'FrozenShoreline'
bank.data.update()
for image in bpy.data.images:
    if max(image.size) > 512:
        image.scale(512,512)
        image.pack()
        print('TEXTURE', image.name, tuple(image.size), flush=True)
bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB', export_image_format='JPEG',
                          export_jpeg_quality=88, export_animations=False)
print('GAME', len(bank.data.polygons), tuple(bank.dimensions), out.stat().st_size, flush=True)
