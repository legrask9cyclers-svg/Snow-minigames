"""Run Blender with --python tools/assets/seat_anglers.py -- PATH_TO_NF_CHAPTER1 OUTPUT_DIR."""
from pathlib import Path
import hashlib
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector

source, out = [Path(arg).resolve() for arg in sys.argv[sys.argv.index('--') + 1:]]
out.mkdir(parents=True, exist_ok=True)
roster = {
    12: 'df6917d0c60432b9a8de21846a671153e29f96e8cd39220c24326ce425afd875',
    32: '0904c394a1442103138c7d755e9acad4c1f4ca51dcc6bfd14bc360749223a90d',
    38: '5bc35b8c53d40a9f44854b4dfffa9b482dfde9d4864911ab4a15eeb6e575463a',
    48: '25194fce3ae334fe4fd12ee85252e5827d71505cc1bbbfd17dd05ed7d37c030f',
    54: 'ae4ab1b0f8a59be4bbd1f02a9f8ed6edc6f5769d03f891f85d9ecc5b725c8a71',
}

def point_joint(rig, name, goal):
    joint = rig.pose.bones[name]
    start = joint.head.copy()
    direction = joint.tail - start
    turn = direction.rotation_difference(Vector(goal))
    # Rotate the current global frame around its own head, preserving twist.
    joint.matrix = Matrix.Translation(start) @ turn.to_matrix().to_4x4() @ Matrix.Translation(-start) @ joint.matrix
    bpy.context.view_layer.update()

for number, digest in roster.items():
    path = source / 'assets/characters/cast' / f'npc_{number:02d}.glb'
    assert hashlib.sha256(path.read_bytes()).hexdigest() == digest, 'Recheck cast identity and permission'
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path), merge_vertices=True)
    actor, = [o for o in bpy.context.scene.objects if o.type == 'MESH' and o.parent]
    rig, = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE']
    rig.animation_data_clear()
    for joint in rig.pose.bones:
        joint.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    # +Y up, +Z forward in game. Blender uses Z up, -Y forward.
    point_joint(rig, 'Spine', (0, -.055, 1))
    point_joint(rig, 'Chest', (0, -.105, 1))
    point_joint(rig, 'Head', ({12:.08,32:-.07,38:.04,48:-.10,54:.01}[number], -.24, 1))
    for side, sign in [('Left', 1), ('Right', -1)]:
        point_joint(rig, side+'UpperLeg', (sign*.095, -1, -.11))
        point_joint(rig, side+'LowerLeg', (sign*.03, -.16, -1))
        point_joint(rig, side+'Foot', (sign*.08, -1, -.71))
        point_joint(rig, side+'Toes', (sign*.08, -1, -.03))
        point_joint(rig, side+'UpperArm', ((-.22 if sign==1 else -.15), -.59, -1))
        # Both wrists converge just above the knees. The right hand holds the rod.
        point_joint(rig, side+'LowerArm', (-sign*(1.05 if sign==1 else .27), -1, .20 if sign==1 else .34))
        point_joint(rig, side+'Hand', (-sign*(.93 if sign==1 else .22), -1, .12))
    depsgraph = bpy.context.evaluated_depsgraph_get()
    posed = actor.evaluated_get(depsgraph)
    mesh = bpy.data.meshes.new_from_object(posed)
    mesh.transform(posed.matrix_world)
    floor = min(v.co.z for v in mesh.vertices)
    seat = rig.matrix_world @ rig.pose.bones['Hips'].head
    mesh.transform(Matrix.Translation((-seat.x, -seat.y, -floor)))
    # Compress the soft parka hem onto the seat. Keep the standing boot soles fixed.
    for v in mesh.vertices:
        x, y, z = v.co
        if z < .485 and -.335 < y < .29:
            u = min(1, max(0, (y + .335)/.077))
            v.co.z += u*u*(3-2*u)*max(0, .439 - z)
    for side in ('Left', 'Right'):
        joint = rig.pose.bones[side+'Hand']
        hand = rig.matrix_world @ ((joint.head + joint.tail)*.5)
        print(number, side, 'grip Godot', tuple(round(x,3) for x in (hand.x-seat.x,hand.z-floor,seat.y-hand.y)))
    print(number, 'hips', seat.z-floor)
    bpy.ops.object.select_all(action='DESELECT')
    angler = bpy.data.objects.new(f'Angler_{number:02d}', mesh)
    bpy.context.collection.objects.link(angler)
    bpy.context.view_layer.objects.active = angler
    angler.select_set(True)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.00012)
    bm.to_mesh(mesh)
    bm.free()
    mod = angler.modifiers.new('Fishing pose', 'DECIMATE')
    mod.ratio = min(1, 15500 / len(mesh.polygons))
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mesh.validate(clean_customdata=True)
    mesh.update()
    for f in mesh.polygons:
        f.use_smooth = True
    for im in bpy.data.images:
        if max(im.size) > 1024:
            im.scale(1024, 1024)
            im.pack()
    bpy.ops.export_scene.gltf(filepath=str(out/path.name), export_format='GLB', use_selection=True,
        export_image_format='JPEG', export_jpeg_quality=94, export_animations=False)
    print('ANGLER', number, len(mesh.polygons), 'triangles', flush=True)
