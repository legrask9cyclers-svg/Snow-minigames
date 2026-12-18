"""Young Explorer modules. Invoked by create_avatar_kit.py inside Blender."""
from math import cos, sin, pi, exp, sqrt
import bpy
from mathutils import Vector


def build(tools, alternates, created, apply_skin, material, cloth, ease):
    bpy.ops.import_scene.gltf(filepath=str(tools / "candidates/young_explorer_candidate.glb"),
                              merge_vertices=True)
    donor = bpy.data.objects["YoungExplorerCandidate"]
    mesh = donor.data
    mat = mesh.materials[0]
    mat.name = "Scout portrait"
    # Give the packed maps stable names distinct from the Alpine atlas.
    for node in mat.node_tree.nodes:
        if node.type == "TEX_IMAGE":
            node.image.name = "Scout_" + node.image.name.split(".")[0]
    uv = mesh.uv_layers.active.data
    pts = [v.co.copy() for v in mesh.vertices]
    sides = {"Head": [], "Hair": []}
    borders = {}
    candidates = []
    joined = {}
    keys = [tuple(round(v, 5) for v in p) for p in pts]
    for face in mesh.polygons:
        x, y, z = face.center
        # Sloped cut under the jaw and behind the ears removes the green hood.
        if z < .318 + .082 * ease((y + .1) / .23) * ease((abs(x) + y + .03) / .19):
            continue
        candidates.append(face)
        for i in face.vertices:
            joined.setdefault(keys[i], set()).add(face.index)
    # The cut leaves two disconnected fragments of green hood above the
    # shoulders. Walk from the crown through coincident atlas seam vertices.
    crown = max(candidates, key=lambda f: f.center.z)
    connected = {crown.index}
    queue = [crown.index]
    while queue:
        for i in mesh.polygons[queue.pop()].vertices:
            for neighbor in joined[keys[i]]:
                if neighbor not in connected:
                    connected.add(neighbor)
                    queue.append(neighbor)
    assert len(connected) > .9 * len(candidates)
    print("SCOUT removed detached hood triangles", len(candidates) - len(connected))
    for face in candidates:
        if face.index not in connected:
            continue
        x, y, z = face.center
        # Route the seam through brown locks. Both parts retain the same atlas,
        # normals and exact join positions, even over the asymmetric fringe.
        hair = (z > .695 or (y > .045 and z > .41) or
                (z > .53 and abs(x) > .226) or
                (z > .546 and y < -.206 - .01 * cos(19*x)) or
                (z > .475 and y < -.143 and abs(x) > .179))
        family = "Hair" if hair else "Head"
        sides[family].append(face)
        for i in face.vertices:
            borders.setdefault(tuple(round(v, 5) for v in pts[i]), set()).add(family)
    seam = [Vector(k) for k, v in borders.items() if len(v) == 2]
    from mathutils.kdtree import KDTree
    tree = KDTree(len(seam))
    for i, p in enumerate(seam):
        tree.insert(p, i)
    tree.balance()
    blend = [ease(tree.find(p)[2] / .065) for p in pts]

    def fit(i, style):
        x, y, z = pts[i]
        w = blend[i]
        if style == "Cropped":
            # Wrap projecting tips toward a short round crown. Leave the
            # temple, ears and brows untouched at the join.
            v = Vector((x, y, z-.602))
            radius = v.length
            if radius > .205:
                v *= 1 - .94*w*(1 - (.205 + .018*(radius-.205))/radius)
            x, y, z = v.x, v.y, v.z+.602
        elif style == "Swept":
            lift = ease((z-.54)/.34) * w
            x += .139 * lift
            z += .135 * x * lift - .065 * lift
            y -= .038 * lift
        elif style == "Summit":
            jaw = ease((.53-z)/.17) * w
            x *= 1 + .19*jaw
            z -= .039 * jaw
            y -= .024 * w * exp(-((z-.455)/.045)**2 - (x/.046)**2)
            x *= 1 - .09*w*exp(-((z-.51)/.049)**2)
        return (x*.602, y*.596-.011, .526+(z-.337)*.615)

    for family, style in (("Head","Scout"), ("Head","Summit"), ("Hair","Spiky"),
                          ("Hair","Cropped"), ("Hair","Swept")):
        name = family + "_" + style
        faces = sides[family]
        ids = sorted({v for f in faces for v in f.vertices})
        lookup = {v:i for i,v in enumerate(ids)}
        data = bpy.data.meshes.new(name)
        data.from_pydata([fit(i, style) for i in ids], [],
                         [[lookup[i] for i in f.vertices] for f in faces])
        data.update()
        data.materials.append(mat)
        layer = data.uv_layers.new()
        for out, src in zip(data.polygons, faces):
            out.use_smooth = True
            for a, b in zip(out.loop_indices, src.loop_indices):
                layer.data[a].uv = uv[b].uv
        ns = [n.vector.copy() for n in data.corner_normals]
        for out, src in zip(data.polygons, faces):
            for a, b in zip(out.loop_indices, src.loop_indices):
                if blend[mesh.loops[b].vertex_index] < .001:
                    ns[a] = mesh.corner_normals[b].vector
        data.normals_split_custom_set(ns)
        ob = bpy.data.objects.new(name, data)
        alternates.objects.link(ob)
        apply_skin(ob, [{"Head":1}] * len(ids))
        ob["family"] = family
        created[name] = ob
        print("PART", name, len(faces))
    bpy.data.objects.remove(donor, do_unlink=True)

    # Ribbed watch cap and earflap pilot cap fit the short crown. Color bands
    # share materials across the cap, knit edging, and ear covers.
    wool = material("Lake wool", (.024,.104,.19))
    lining = material("Oatmeal shearling", (.78,.59,.36))
    contrast = material("Cranberry twill", (.48,.043,.032))

    # Above the shared jacket cut there is no hidden neck in the Alpine mesh.
    # A ribbed funnel overlaps both jacket sizes and closes under either jaw.
    # Blend through the neck joint so the knit follows head and spine bends.
    knit = material("Graphite merino", (.022,.038,.057))
    profile = [(.422,.138,.121), (.458,.154,.133), (.482,.151,.126),
               (.490,.146,.123), (.497,.126,.110), (.502,.096,.087),
               (.516,.085,.073), (.546,.081,.070), (.565,.070,.060),
               (.570,.038,.037)]
    verts, faces, rows = [], [], []
    n = 48
    for row, (z, rx, ry) in enumerate(profile):
        for i in range(n):
            a = 2*pi*i/n
            rib = 1+.021*cos(a*24)
            verts.append((rx*cos(a)*rib,-.002+ry*sin(a)*rib,z))
            spine = 1-ease((z-.42)/.080)
            head = ease((z-.50)/.064)
            rows.append({"Spine":spine, "Neck":1-spine-head, "Head":head})
            if row:
                k = (row-1)*n+i
                j = (row-1)*n+(i+1)%n
                faces.append((k,j,j+n,k+n))
    faces.append(tuple(range(len(verts)-n,len(verts))))
    cloth("Accessory_Gaiter", verts, faces, [0]*len(faces), [knit], rows)

    def hat(name, profile, pilot):
        verts, faces, slots = [], [], []
        n = 64
        for row, (z, rx, ry, slot) in enumerate(profile):
            for i in range(n):
                a = 2*pi*i/n
                rib = 1 + .012*cos(a*32) if row < 6 else 1
                flap = .112*abs(cos(a))**7 + .042*max(0,sin(a))
                down = flap if pilot else .025*sin(a)
                verts.append((rx*cos(a)*rib, -.01+ry*sin(a)*rib, z-down*(1-ease(row/6))))
                if row:
                    k = (row-1)*n+i
                    j = (row-1)*n+(i+1)%n
                    faces.append((k,j,j+n,k+n))
                    slots.append(slot)
        faces.append(tuple(range(len(verts)-n,len(verts))))
        slots.append(profile[-1][3])
        cloth("Hat_"+name, verts, faces, slots, [wool,lining,contrast], [{"Head":1}]*len(verts))

    hat("Harbour", [(.731,.143,.150,0),(.73,.181,.174,0),(.739,.184,.179,0),
                    (.751,.184,.178,1),(.763,.184,.178,2),(.773,.182,.177,1),
                    (.785,.178,.175,0),(.792,.165,.162,0),(.828,.153,.148,0),
                    (.87,.12,.118,0),(.897,.073,.071,0),(.908,.025,.024,0)], False)
    hat("Pilot", [(.743,.149,.147,1),(.74,.182,.181,1),(.75,.192,.19,1),
                  (.768,.192,.188,1),(.781,.186,.185,1),(.789,.177,.177,2),
                  (.80,.172,.168,2),(.84,.152,.149,2),(.875,.11,.11,2),
                  (.892,.065,.063,2),(.898,.022,.021,2)], True)
