"""Generate the modular Frostworks contestant kit from the existing CC0 Explorer.

Run with Blender in background mode and this script as --python.
"""
from pathlib import Path
import bpy
import math
import heapq
from mathutils import Vector, Matrix

project = Path(__file__).resolve().parents[1]
assets = project / "assets"
tools = project / "tools"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(assets / "alpine_explorer.glb"), merge_vertices=True)
scene = bpy.context.scene
rig = bpy.data.objects["ExplorerRig"]
source = bpy.data.objects["Mesh0"]
mesh = source.data
points = [v.co.copy() for v in mesh.vertices]
weights = [{source.vertex_groups[g.group].name: g.weight for g in v.groups} for v in mesh.vertices]
normals = [n.vector.copy() for n in mesh.corner_normals]
uvs = {layer.name: [v.uv.copy() for v in layer.data] for layer in mesh.uv_layers}
polygons = list(mesh.polygons)

def classify(poly):
    x, y, z = sum((points[i] for i in poly.vertices), Vector()) / len(poly.vertices)
    if z > .48:
        return "Hat" if z > .685 - .34 * y else "Head"
    side = "L" if x > 0 else "R"
    arm_weight = sum(sum(weights[i].get(f"{bone}_{side}", 0) for bone in ("UpperArm", "Forearm", "Hand")) for i in poly.vertices) / len(poly.vertices)
    if arm_weight > .52:
        return f"Arm_{side}"
    if z < -.66:
        return "Boots"
    if z < -.025:
        return "Legs"
    return "Torso"

parts = {}
membership = [set() for _ in points]
neighbors = [set() for _ in points]
for poly in polygons:
    family = classify(poly)
    parts.setdefault(family, []).append(poly)
    for i in poly.vertices:
        membership[i].add(family)
    ids = list(poly.vertices)
    for i, j in zip(ids, ids[1:] + ids[:1]):
        neighbors[i].add(j)
        neighbors[j].add(i)

# Seam vertices may already be duplicated by source UV seams. Treat coincident
# source positions as shared, preventing independent variants from opening gaps.
coincident = {}
for i, p in enumerate(points):
    coincident.setdefault(tuple(round(c, 6) for c in p), []).append(i)
for ids in coincident.values():
    families = set().union(*(membership[i] for i in ids))
    for i in ids:
        membership[i].update(families)
        neighbors[i].update(j for j in ids if i != j)
distance = [math.inf] * len(points)
queue = []
for i, families in enumerate(membership):
    if len(families) > 1:
        distance[i] = 0.0
        heapq.heappush(queue, (0.0, i))
while queue:
    dist, i = heapq.heappop(queue)
    if dist != distance[i]:
        continue
    for j in neighbors[i]:
        next_dist = dist + (points[i] - points[j]).length
        if next_dist < distance[j]:
            distance[j] = next_dist
            heapq.heappush(queue, (next_dist, j))

def ease(value):
    t = min(1.0, max(0.0, value))
    return t * t * (3.0 - 2.0 * t)

def variant_position(family, point, dist):
    p = point.copy()
    if family == "Head":
        strength = ease(dist / .055)
        p.x *= 1 + .22 * strength
        p.y -= .017 * strength * ease((.62 - p.z) / .09)
        p.z -= .018 * strength * ease((.68 - p.z) / .16)
    elif family == "Hat":
        strength = ease(dist / .075)
        p.z += .09 * strength * ease((p.z - .69) / .17)
        p.x *= 1 - .12 * strength
    elif family == "Torso":
        strength = ease(dist / .06)
        p.x *= 1 + .15 * strength
        p.y *= 1 + .12 * strength
    elif family.startswith("Arm_"):
        side = 1 if family.endswith("L") else -1
        start, end = Vector((side*.18,.005,.427)), Vector((side*.47,-.005,-.065))
        axis = end - start
        t = (p - start).dot(axis) / axis.length_squared
        center = start + min(1, max(0, t)) * axis
        strength = ease(dist / .065) * ease((p.z + .07) / .13)
        p += (p - center) * .28 * strength
    return p

def collection(name):
    c = bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c

classic = collection("01 Classic assembly")
alternates = collection("02 Swappable alternatives")
accessories = collection("03 Optional clothing")
sockets = collection("04 Attachment sockets")

def apply_skin(ob, weight_rows):
    groups = {}
    for i, row in enumerate(weight_rows):
        for name, value in row.items():
            if value <= 0.0:
                continue
            if name not in groups:
                groups[name] = ob.vertex_groups.new(name=name)
            groups[name].add([i], value, "REPLACE")
    ob.parent = rig
    modifier = ob.modifiers.new("ExplorerSkin", "ARMATURE")
    modifier.object = rig

created = {}
def create_part(family, suffix, variant=False):
    name = f"{family}_{suffix}"
    faces = parts[family]
    indices = sorted({i for poly in faces for i in poly.vertices})
    remap = {old: new for new, old in enumerate(indices)}
    positions = [variant_position(family, points[i], distance[i]) if variant else points[i] for i in indices]
    data = bpy.data.meshes.new(name)
    data.from_pydata(positions, [], [[remap[i] for i in poly.vertices] for poly in faces])
    data.update()
    for material in mesh.materials:
        data.materials.append(material)
    loop_indices = []
    for new, old in zip(data.polygons, faces):
        new.use_smooth = old.use_smooth
        new.material_index = old.material_index
        loop_indices.extend(old.loop_indices)
    for name_uv, original_uv in uvs.items():
        layer = data.uv_layers.new(name=name_uv)
        for new, old in enumerate(loop_indices):
            layer.data[new].uv = original_uv[old]
    # Preserve exact imported shading normals at unchanged boundaries.
    if not variant:
        data.normals_split_custom_set([normals[i] for i in loop_indices])
    else:
        new_normals = [n.vector.copy() for n in data.corner_normals]
        for new_index, old_index in enumerate(loop_indices):
            if distance[mesh.loops[old_index].vertex_index] < .00001:
                new_normals[new_index] = normals[old_index]
        data.normals_split_custom_set(new_normals)
    ob = bpy.data.objects.new(name, data)
    (alternates if variant else classic).objects.link(ob)
    apply_skin(ob, [weights[i] for i in indices])
    ob["family"] = family
    ob["default_visible"] = not variant
    created[name] = ob
    for i, p in zip(indices, positions):
        if distance[i] < .00001:
            assert (p - points[i]).length < .000001, name
    print("PART", name, len(data.polygons), len(data.vertices), flush=True)

for family in ("Head", "Hat", "Torso", "Arm_L", "Arm_R", "Legs", "Boots"):
    create_part(family, "Beanie" if family == "Hat" else "Classic")
for family, suffix in (("Head","Round"), ("Hat","Tall"), ("Torso","Broad"), ("Arm_L","Padded"), ("Arm_R","Padded")):
    create_part(family, suffix, True)
assert sum(len(parts[f]) for f in parts) == len(mesh.polygons)

# Two pieces of fitted clothing with independently skinned, closed-thickness cloth.
def material(name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = .88
    return mat

scarf_mat = material("Scarf - berry wool", (.36,.035,.064))
scarf_trim = material("Scarf - woven gold", (.74,.39,.095))
poncho_mat = material("Poncho - spruce wool", (.16,.245,.19))
poncho_trim = material("Poncho - patterned braid", (.69,.33,.10))

def cloth(name, verts, faces, material_indices, materials, rows):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    for mat in materials:
        data.materials.append(mat)
    for poly, index in zip(data.polygons, material_indices):
        poly.material_index = index
        poly.use_smooth = True
    ob = bpy.data.objects.new(name, data)
    accessories.objects.link(ob)
    apply_skin(ob, rows)
    ob["family"] = name
    ob["default_visible"] = False
    created[name] = ob
    return ob

# Scarf collar: a closed ribbed tube, plus two double-sided draped ends.
verts, faces, indices, rows = [], [], [], []
segments = 72
rings = [(.492,.109,.098),(.503,.122,.113),(.522,.125,.112),(.541,.116,.100),(.548,.104,.087),(.538,.095,.083),(.505,.097,.087)]
for z, rx, ry in rings:
    for i in range(segments):
        angle = 2*math.pi*i/segments
        rib = 1+.025*math.cos(36*angle)
        verts.append((rx*math.cos(angle)*rib, -.007+ry*math.sin(angle)*rib,z))
        rows.append({"Neck":1})
for row in range(len(rings)):
    for i in range(segments):
        j = (i+1)%segments
        r = (row+1)%len(rings)
        faces.append((row*segments+i,row*segments+j,r*segments+j,r*segments+i))
        indices.append(1 if row==1 else 0)
for cx, length, tilt in [(-.032,.19,-.025),(.04,.24,.025)]:
    start = len(verts)
    for j in range(16):
        t = j/15
        w = .043 * (1-.1*t)
        for i in range(7):
            u = (i/6-.5)*2
            z = .515-length*t
            y = -.117-.083*ease(t/.50)-.008*math.cos(u*math.pi/2)
            verts.append((cx+tilt*t+u*w,y,z+.008*u*t))
            neck = 1-ease(t/.48)
            rows.append({"Neck":neck,"Spine":1-neck})
    for j in range(15):
        for i in range(6):
            a = start+j*7+i
            faces.append((a,a+7,a+8,a+1))
            indices.append(1 if j in (11,13) else 0)
scarf = cloth("Accessory_Scarf", verts, faces, indices, [scarf_mat,scarf_trim], rows)

# Open-sided short poncho leaves the sleeves and arm swing unobstructed.
verts, faces, indices, rows = [], [], [], []
for direction in (-1,1):
    base = len(verts)
    for j in range(17):
        t = j/16
        z = .485-.35*t
        width = .12+.105*ease(t/.40) + .02*t
        depth = (.145+.093*ease(t/.36)) if direction<0 else (.14+.125*ease(t/.36))
        for i in range(25):
            u = i/24*2-1
            x = u*width
            y = direction*(depth-.040*u*u)
            verts.append((x,y,z-.035*u*u+.006*math.cos(u*math.pi*3)*t))
            neck = .34*(1-ease(t/.22))
            rows.append({"Neck":neck,"Spine":1-neck})
    for j in range(16):
        for i in range(24):
            a = base+j*25+i
            faces.append((a,a+1,a+26,a+25) if direction<0 else (a,a+25,a+26,a+1))
            indices.append(1 if j in (13,15) or i in (0,23) else 0)
# Bridge the outer shoulder edges at the top, leaving an open neck hole and
# large side openings below. The hem is pulled clear of the pockets/backpack.
panel_size = 17*25
for side in (0,24):
    for j in range(5):
        a = j*25+side
        b = (j+1)*25+side
        face = (a,b,panel_size+b,panel_size+a)
        faces.append(face if side==0 else tuple(reversed(face)))
        indices.append(0)
poncho = cloth("Accessory_Poncho", verts, faces, indices, [poncho_mat,poncho_trim], rows)

# Bone-attached sockets use identity rotation in Explorer root space in rest pose.
# They follow the same joints during animation. Their imported positions can also
# be read from the rig directly if an engine omits the glTF empty nodes.
for name, bone, point in [
    ("Socket_Head","Head",(0,-.015,.555)),
    ("Socket_Hat","Head",(0,-.015,.80)),
    ("Socket_Neck","Neck",(0,.005,.49)),
    ("Socket_Chest","Spine",(0,-.15,.32)),
    ("Socket_Shoulder_L","UpperArm_L",(.18,.005,.427)),
    ("Socket_Shoulder_R","UpperArm_R",(-.18,.005,.427)),
    ("Socket_Wrist_L","Hand_L",(.437,-.005,-.009)),
    ("Socket_Wrist_R","Hand_R",(-.437,-.005,-.009)),
    ("Socket_Waist","Pelvis",(0,.015,-.025)),
    ("Socket_Ankle_L","Foot_L",(.152,.018,-.695)),
    ("Socket_Ankle_R","Foot_R",(-.152,.018,-.695)),
]:
    ob = bpy.data.objects.new(name, None)
    sockets.objects.link(ob)
    ob.empty_display_type = "ARROWS"
    ob.empty_display_size = .043
    ob.parent = rig
    ob.parent_type = "BONE"
    ob.parent_bone = bone
    bpy.context.view_layer.update()
    ob.matrix_world = Matrix.Translation(Vector(point))
    ob["bone"] = bone
    print("SOCKET", name, bone, tuple(ob.matrix_world.translation), flush=True)

bpy.data.objects.remove(source, do_unlink=True)
import sys
sys.path.insert(0, str(tools))
import winter_scout
winter_scout.build(tools, alternates, created, apply_skin, material, cloth, ease)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
for ob in [*created.values(), *sockets.objects]:
    ob.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=str(assets/"avatar_kit.glb"), export_format="GLB", use_selection=True, export_yup=True, export_extras=True)

# Save artist-facing file with only the complete classic assembly visible.
for ob in [*alternates.objects, *accessories.objects]:
    ob.hide_set(True)
    ob.hide_render = True
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(tools/"avatar_kit.blend"))
if "--kit-only" in sys.argv:
    sys.exit(0)

# Render both assemblies as proof that all seams remain aligned.
camera = bpy.data.objects.new("PreviewCamera", bpy.data.cameras.new("PreviewCamera"))
scene.collection.objects.link(camera)
camera.data.type = "ORTHO"
camera.data.ortho_scale = 2.21
scene.camera = camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "TEXTURE"
scene.display.shading.show_shadows = True
scene.display.shading.show_cavity = False
scene.display.shading.background_type = "WORLD"
scene.world = bpy.data.worlds.new("PreviewWorld")
scene.world.color = (.12,.14,.16)
scene.render.resolution_x = 640
scene.render.resolution_y = 800
scene.render.resolution_percentage = 100
out = tools / "avatar_kit_previews"
out.mkdir(exist_ok=True)
def render(name, loc):
    camera.location = Vector(loc)
    camera.rotation_euler = (-camera.location).to_track_quat("-Z","Y").to_euler()
    scene.render.filepath = str(out/(name+".png"))
    bpy.ops.render.render(write_still=True)
render("classic", (0,-6,0))
for family in ("Head","Hat","Torso","Arm_L","Arm_R"):
    ob = created[f"{family}_{'Beanie' if family=='Hat' else 'Classic'}"]
    ob.hide_render = True
    ob.hide_set(True)
for ob in alternates.objects:
    if ob.name not in {"Head_Round", "Hat_Tall", "Torso_Broad", "Arm_L_Padded", "Arm_R_Padded"}:
        continue
    ob.hide_render = False
    ob.hide_set(False)
scarf.hide_render = False
scarf.hide_set(False)
render("alternate", (2,-6,.15))
scarf.hide_render = True
poncho.hide_render = False
poncho.hide_set(False)
render("poncho",(2,-6,.15))
