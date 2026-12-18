"""Optimize the downloaded CC0 explorer for the small Godot game.

Run Blender in background mode with FROST_EXPLORER_SOURCE and
FROST_EXPLORER_DEST environment variables set. This keeps the untouched source
download outside the game project and preserves the authored model's materials.
"""
import os
import tempfile
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
scratch = os.path.join(os.path.dirname(os.environ["FROST_EXPLORER_DEST"]), "..", "tools", ".scratch")
os.makedirs(scratch, exist_ok=True)
tempfile.tempdir = scratch
bpy.ops.import_scene.gltf(filepath=os.environ["FROST_EXPLORER_SOURCE"])
meshes = [ob for ob in bpy.context.scene.objects if ob.type == 'MESH']
coords = [ob.matrix_world @ vert.co for ob in meshes for vert in ob.data.vertices]
minimum = Vector(tuple(min(v[i] for v in coords) for i in range(3)))
maximum = Vector(tuple(max(v[i] for v in coords) for i in range(3)))
print("EXPLORER_BOUNDS", tuple(minimum), tuple(maximum))
for image in bpy.data.images:
    width, height = image.size
    if max(width, height) > 1024:
        factor = 1024 / max(width, height)
        image.scale(max(1, round(width * factor)), max(1, round(height * factor)))
        print("TEXTURE", image.name, width, height, "->", tuple(image.size))

# The community listing describes a rig, but the downloaded GLB has no skin.
# Fit a small local skeleton to the inspected A-pose. The explorer uses broad
# mittens and padded trousers, so a compact body rig is sufficient for a game
# camera and does not require finger or facial animation.
for ob in meshes:
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

rig_data = bpy.data.armatures.new("ExplorerSkeleton")
rig = bpy.data.objects.new("ExplorerRig", rig_data)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')

def bone(name, head, tail, parent=None, deform=True):
    b = rig_data.edit_bones.new(name)
    b.head = head
    b.tail = tail
    b.use_deform = deform
    if parent is not None:
        b.parent = rig_data.edit_bones[parent]
    return b

bone("Root", (0,0,-.95), (0,0,-.84), deform=False)
bone("Pelvis", (0,.015,-.13), (0,.015,.075), "Root")
bone("Spine", (0,.015,.075), (0,.015,.432), "Pelvis")
bone("Neck", (0,.005,.432), (0,-.015,.555), "Spine")
bone("Head", (0,-.015,.555), (0,-.015,.88), "Neck")
for side, sign in [("L",1.0),("R",-1.0)]:
    bone("UpperArm_"+side, (sign*.18,.005,.427), (sign*.32,.006,.19), "Spine")
    bone("Forearm_"+side, (sign*.32,.006,.19), (sign*.437,-.005,-.009), "UpperArm_"+side)
    bone("Hand_"+side, (sign*.437,-.005,-.009), (sign*.505,-.008,-.105), "Forearm_"+side)
    bone("Thigh_"+side, (sign*.14,.027,-.13), (sign*.147,.013,-.415), "Pelvis")
    bone("Calf_"+side, (sign*.147,.013,-.415), (sign*.152,.018,-.695), "Thigh_"+side)
    bone("Foot_"+side, (sign*.152,.018,-.695), (sign*.152,-.12,-.83), "Calf_"+side)
bpy.ops.object.mode_set(mode='OBJECT')

def saturate(x):
    return min(1.0,max(0.0,x))

def smooth(a, b, value):
    t = saturate((value-a)/(b-a))
    return t*t*(3.0-2.0*t)

def blend(a, b, amount):
    return {a:1-amount,b:amount}

def weights(point):
    x,y,z = point
    side = "L" if x>=0 else "R"
    width = abs(x)
    if z >= .53:
        return blend("Neck","Head",smooth(.53,.60,z))
    if z < -.07 and width < .31:
        if z >= -.22:
            return blend("Pelvis","Thigh_"+side,1-smooth(-.22,-.07,z))
        if z >= -.51:
            return blend("Calf_"+side,"Thigh_"+side,smooth(-.51,-.34,z))
        return blend("Foot_"+side,"Calf_"+side,smooth(-.74,-.61,z))
    torso = {"Pelvis":1-smooth(-.12,.19,z),"Spine":smooth(-.12,.19,z)}
    if z>.40:
        torso = blend("Spine","Neck",smooth(.40,.53,z))
    # The jacket seams and bag stay on the torso; the outer padded sleeves
    # transition smoothly into the upper arm. The hand is one rigid mitten.
    edge = .185 + .048*saturate((.43-z)/.44)
    arm_weight = smooth(edge-.018,edge+.045,width)
    if y > .12 and width < .25:
        arm_weight *= 1-smooth(.12,.20,y)
    if width < .38:
        arm = blend("UpperArm_"+side,"Forearm_"+side,smooth(.27,.36,width))
    else:
        arm = blend("Forearm_"+side,"Hand_"+side,smooth(.405,.47,width))
    result = {name: weight*(1-arm_weight) for name,weight in torso.items()}
    for name, weight in arm.items():
        result[name] = result.get(name,0)+weight*arm_weight
    return result

for ob in meshes:
    groups = {b.name: ob.vertex_groups.new(name=b.name) for b in rig_data.bones if b.use_deform}
    for vertex in ob.data.vertices:
        row = {key:value for key,value in weights(vertex.co).items() if value>.002}
        total = sum(row.values())
        for key, value in row.items():
            groups[key].add([vertex.index], value/total, 'REPLACE')
    modifier = ob.modifiers.new("ExplorerSkin", 'ARMATURE')
    modifier.object = rig
    ob.parent = rig

bpy.ops.export_scene.gltf(filepath=os.environ["FROST_EXPLORER_DEST"], export_format='GLB', export_image_format='AUTO', export_apply=True, export_yup=True)
