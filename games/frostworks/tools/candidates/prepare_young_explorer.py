"""Reduce the free Young Explorer source for rigging / modular-donor inspection."""
import bpy
import sys
from pathlib import Path
from mathutils import Vector, Matrix

source = Path(sys.argv[sys.argv.index("--")+1])
out = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source), merge_vertices=True)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for ob in meshes:
    ob.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
ob = bpy.context.object
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
pts=[Vector(p) for p in ob.bound_box]
lo=Vector(tuple(min(v[k] for v in pts) for k in range(3)))
hi=Vector(tuple(max(v[k] for v in pts) for k in range(3)))
factor=1.898/(hi.z-lo.z)
ob.data.transform(Matrix.Scale(factor,4) @ Matrix.Translation(-(lo+hi)*.5))
print("SOURCE",len(ob.data.vertices),len(ob.data.polygons), "dimensions",tuple((hi-lo)*factor),flush=True)
weld=ob.modifiers.new("Weld imported atlas seams","WELD")
weld.merge_threshold=.00026
weld.mode="ALL"
bpy.ops.object.modifier_apply(modifier=weld.name)
print("WELD",len(ob.data.vertices),len(ob.data.polygons),flush=True)
decimate=ob.modifiers.new("20K triangle candidate","DECIMATE")
decimate.ratio=min(1.0,20000/len(ob.data.polygons))
decimate.use_collapse_triangulate=True
bpy.ops.object.modifier_apply(modifier=decimate.name)
ob.name="YoungExplorerCandidate"
for poly in ob.data.polygons:
    poly.use_smooth=True
for image in bpy.data.images:
    width,height=image.size
    if max(width,height)>1024:
        scale=1024/max(width,height)
        image.scale(max(1,round(width*scale)),max(1,round(height*scale)))
        if image.packed_file:
            image.pack()
        print("MAP",image.name,tuple(image.size),flush=True)
print("CANDIDATE",len(ob.data.vertices),len(ob.data.polygons), "materials",len(ob.data.materials),flush=True)
bpy.ops.export_scene.gltf(filepath=str(out/"young_explorer_candidate.glb"),export_format="GLB", use_selection=True, export_yup=True)
scene=bpy.context.scene
camera=bpy.data.objects.new("Camera",bpy.data.cameras.new("Camera"))
scene.collection.objects.link(camera)
camera.data.type="ORTHO"
camera.data.ortho_scale=2.2
scene.camera=camera
scene.render.engine="BLENDER_WORKBENCH"
scene.display.shading.light="STUDIO"
scene.display.shading.color_type="TEXTURE"
scene.display.shading.show_shadows=True
scene.display.shading.show_cavity=False
scene.display.shading.background_type="WORLD"
scene.world=bpy.data.worlds.new("PreviewWorld")
scene.world.color=(.12,.14,.16)
scene.render.resolution_x=720
scene.render.resolution_y=850
scene.render.resolution_percentage=100
for name,position in [("front",(0,-6,0)),("angle",(3,-6,.15))]:
    camera.location=Vector(position)
    camera.rotation_euler=(-camera.location).to_track_quat("-Z","Y").to_euler()
    scene.render.filepath=str(out/("young_explorer_"+name+".png"))
    bpy.ops.render.render(write_still=True)
