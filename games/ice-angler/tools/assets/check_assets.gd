extends SceneTree

# Validates the source GLBs without needing an editor import or any game state.
const CAST := [12, 32, 38, 48, 54]
const GRIPS := [
	Vector3(-.165,.835,.474), Vector3(-.167,.882,.473), Vector3(-.163,.872,.505),
	Vector3(-.164,.854,.497), Vector3(-.161,.857,.473)
]
var failures := 0

func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		push_error(context)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for i in CAST.size():
		verify("anglers/npc_%02d.glb" % CAST[i], i)
	for name in ["brook_trout", "northern_pike", "yellow_perch", "walleye"]:
		verify("fish/%s.glb" % name, -1)
	print("Ice Angler asset failures ", failures)
	quit(1 if failures else 0)

func verify(path: String, actor_id: int) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var result := doc.append_from_file(ProjectSettings.globalize_path("res://assets/"+path),state)
	check(result == OK, "Cannot load "+path)
	if result != OK:
		return
	var stage := doc.generate_scene(state)
	root.add_child(stage)
	var bodies := stage.find_children("*","MeshInstance3D",true,false)
	check(bodies.size() == 1, path+" must have a single mesh")
	if bodies.is_empty():
		stage.free()
		return
	var body := bodies[0] as MeshInstance3D
	var material := body.get_active_material(0) as StandardMaterial3D
	var bounds := body.get_aabb()
	var fish := actor_id < 0
	var budget := 7100 if fish else 15600
	var texture_limit := 512 if fish else 1024
	var triangles: int = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
	check(triangles > 0 and triangles <= budget, path+" triangle count")
	check(body.mesh.get_surface_count() == 1, path+" draw surfaces")
	check(material != null and material.albedo_texture != null, path+" missing albedo")
	if material != null:
		for map in [material.albedo_texture,material.normal_texture,material.roughness_texture]:
			if map != null:
				check(maxi(map.get_width(),map.get_height()) <= texture_limit,path+" map dimensions")
	if fish:
		check(absf(bounds.size.z-1)<.002 and bounds.get_center().length()<.002, path+" size/centering")
	else:
		check(absf(bounds.position.y)<.002, path+" boot/floor contact")
		var vertices: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var grip_gap := INF
		var seat := INF
		for v in vertices:
			grip_gap = minf(grip_gap,v.distance_to(GRIPS[actor_id]))
			if absf(v.x)<.20 and absf(v.z)<.18:
				seat = minf(seat,v.y)
		check(grip_gap < .09, path+" rod grip")
		check(absf(seat-.44)<.014,path+" seat contact")
	print(path," triangles ", triangles," bounds ",bounds)
	stage.free()
