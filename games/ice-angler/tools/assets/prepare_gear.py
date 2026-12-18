"""Blender --python tools/assets/prepare_gear.py -- FOLDER_OF_VERIFIED_DOWNLOADS [rod chair basket]"""
import hashlib
import sys
from pathlib import Path
import bpy
import bmesh

from mathutils import Vector

folder, *selected = sys.argv[sys.argv.index('--')+1:]
out = Path(__file__).resolve().parents[2] / 'assets/gear'
out.mkdir(parents=True, exist_ok=True)
library = {
    'basket': ('Meshy_AI_Woven_Basket_20261107_texture.glb', '21d96741eb48a53d61db8843e1521b38ae5a71e65e38ac9301fb53dd91db7b72', 4400),
    'chair': ('Meshy_AI_Rustic_Wooden_Folding_Chair_3D_20260706_image-to-3d-texture.glb', '111a30268df1b105c09afa68a1fb9cc7a7c9aba2b16e2e607395cde89b533949', 6900),
    'rod': ('Meshy_AI_Fishing_Rod_20261205_texture.glb', '9cb4bb16ae38435b8e54d00d84a692f3b041dfccf8c6d9c4dee98bbeccaa3b97', 9200),
}


def align_rod(mesh):
    # Preserve the guide rings and reeled length. The game supplies the hanging line.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x < -.75 and v.co.z < .411 + (-v.co.x-.75)*.13], context='VERTS')
    bm.to_mesh(mesh)
    bm.free()
    grip = Vector((.645,-.224,.063))
    tip = Vector((-.934,.456,.064))
    axis = (tip-grip).normalized()
    right = Vector((0,1,0)).cross(axis).normalized()
    up = axis.cross(right).normalized()
    for v in mesh.vertices:
        p = Vector((v.co.x,v.co.z,-v.co.y))-grip
        t = p.dot(axis)/(tip-grip).length
        rise = p.dot(up)/(tip-grip).length
        v.co = Vector((p.dot(right)*.59, -(t*1.01-rise*.10), t*.10+rise*1.01))


for label in selected or library:
    name, digest, budget = library[label]
    source = Path(folder) / name
    assert hashlib.sha256(source.read_bytes()).hexdigest() == digest, 'Check altered source and license'
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source.resolve()), merge_vertices=True)
    obj, = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    mesh = obj.data
    if label == 'rod':
        align_rod(mesh)
    if label == 'basket':
        for v in mesh.vertices:
            v.co = Vector(((v.co.x+.001465)*.4/.944824,v.co.y*.4/.9458,(v.co.z+.476807)*.30/.951661))
    if label == 'chair':
        for v in mesh.vertices:
            v.co = (v.co - Vector((-.0935,-.191,-.950806))) * (.44/.933906)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.00009)
    bm.to_mesh(mesh)
    bm.free()
    mod = obj.modifiers.new('Mobile silhouette', 'DECIMATE')
    mod.ratio = min(1,budget/len(mesh.polygons))
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mesh.validate(clean_customdata=True)
    mesh.update()
    for f in mesh.polygons:
        f.use_smooth = True
    for im in bpy.data.images:
        if max(im.size)>512:
            im.scale(512,512)
            im.pack()
    obj.name = 'IceAngler_'+label
    mesh.name = obj.name
    bpy.ops.export_scene.gltf(filepath=str(out / (label+'.glb')), export_format='GLB',
        export_image_format='JPEG', export_jpeg_quality=93, export_animations=False)
    print('GEAR',label,len(mesh.polygons),obj.dimensions[:])
