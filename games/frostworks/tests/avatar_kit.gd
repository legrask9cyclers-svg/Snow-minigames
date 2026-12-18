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
	check(actor.avatar_parts.size() == 14, "all 14 modules imported")
	check(actor.rig.get_bone_count() == 17, "shared original skeleton")
	var choices := {}
	for index in range(12):
		actor.set_appearance(index)
		var visible: Array[String] = []
		for name: String in actor.avatar_parts:
			var part: MeshInstance3D = actor.avatar_parts[name]
			if part.visible:
				visible.append(name)
			check(part.skin != null and part.get_node_or_null(part.skeleton) == actor.rig, "module shares skeleton: " + name)
		visible.sort()
		choices[str(visible)] = true
		for family in Actor.PART_FAMILIES:
			var count := 0
			for name in visible:
				if name.begins_with(family + "_"):
					count += 1
			check(count == 1, "select exactly one " + family)
		check("Legs_Classic" in visible and "Boots_Classic" in visible, "complete lower body")
		actor.animate(.12,true,false)
		actor.animate(.12,true,true)
		actor.celebrate()
		actor.fall_pose(.65)
	check(choices.size() == 12, "twelve unique combinations of geometry")
	print("MODULAR_AVATAR choices=",choices.size()," modules=",actor.avatar_parts.size()," bones=",actor.rig.get_bone_count()," failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
