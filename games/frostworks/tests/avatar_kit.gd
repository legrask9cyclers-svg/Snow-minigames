extends SceneTree
## Verify every authored appearance selects compatible skin modules on one rig.

const Actor = preload("res://scripts/explorer_actor.gd")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures.append(message)

func run() -> void:
	var actor := Actor.new()
	root.add_child(actor)
	check(actor.avatar_parts.size() == 22, "all 22 modules imported")
	check(actor.rig.get_bone_count() == 17, "shared original skeleton")
	var sockets := actor.model.find_children("Socket_*","Node3D",true,false)
	check(sockets.size()==11,"eleven attachment sockets retained")
	var choices := {}
	var heaviest := 0
	var lightest := 1000000
	for index in range(12):
		actor.set_appearance(index)
		var visible: Array[String] = []
		var triangles := 0
		for name: String in actor.avatar_parts:
			var part: MeshInstance3D = actor.avatar_parts[name]
			if part.visible:
				visible.append(name)
				for surface in part.mesh.get_surface_count():
					triangles += part.mesh.surface_get_array_index_len(surface)/3
			check(part.skin != null and part.get_node_or_null(part.skeleton) == actor.rig, "module shares skeleton: " + name)
		visible.sort()
		if DisplayServer.get_name()!="headless":
			check(triangles>=11896 and triangles<=18000,"active appearance fits triangle budget")
		heaviest = maxi(heaviest,triangles)
		lightest = mini(lightest,triangles)
		choices[str(visible)] = true
		for family in Actor.PART_FAMILIES:
			var count := 0
			for name in visible:
				if name.begins_with(family + "_"):
					count += 1
			var expected := 0 if family=="Hat" and Actor.APPEARANCES[index][1]=="" else 1
			check(count == expected, "compatible " + family)
		var scout := "Head_Scout" in visible or "Head_Summit" in visible
		check(("Accessory_Gaiter" in visible) == scout, "winter collar closes Scout neckline")
		check(visible.filter(func(s): return s.begins_with("Hair_")).size() == int(scout), "matching scalp")
		if "Hat_Pilot" in visible or "Hat_Harbour" in visible:
			check("Hair_Cropped" in visible,"fitted hat")
		check("Legs_Classic" in visible and "Boots_Classic" in visible, "complete lower body")
		var sole: float = actor.avatar_parts.Boots_Classic.get_aabb().position.y
		check(absf(.867 + .91 * sole)<.015,"Boot rest contact")
		actor.animate(.12,true,false)
		actor.animate(.12,true,true)
		actor.celebrate()
		actor.fall_pose(.65)
	check(choices.size() == 12, "twelve unique combinations of geometry")
	print("MODULAR_AVATAR choices=",choices.size()," modules=",actor.avatar_parts.size()," bones=",actor.rig.get_bone_count()," sockets=",sockets.size()," triangles=",lightest,"–",heaviest," failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
