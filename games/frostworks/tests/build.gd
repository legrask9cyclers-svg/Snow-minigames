extends SceneTree

const Judge = preload("res://scripts/round_judge.gd")
const Builder = preload("res://scripts/snowman_builder.gd")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func frame_image(name: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var folder := OS.get_environment("NF_SNOWMAN_CAPTURE_DIR")
	if folder.is_empty():
		return
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(folder.path_join(name+".jpg"),.95)==OK,"Capture "+name)

func roll_to_radius(builder: Node3D, desired: float) -> void:
	var index := 0
	while builder.rolling_radius<desired and index<80:
		var goal := Vector3(8 if index%2==0 else -8,0,0)
		builder.roll(goal-builder.rolling_position)
		index += 1
	builder.roll(-builder.rolling_position)

func run() -> void:
	if not OS.get_user_data_dir().contains("snowman-build-godot-appdata"):
		quit(1)
		return
	change_scene_to_file("res://yard.tscn")
	await scene_changed
	var game := current_scene
	var b: Node3D = game.builder
	await frame_image("01-yard")
	check(not b.can_stack(),"Fresh ball begins away from the stack")
	game.stack_ball()
	check(b.balls.is_empty(),"Space cannot stack away from the mark")
	var previous: float = b.rolling_radius
	b.roll(Vector3(1.0,0,0))
	check(b.rolling_radius>previous,"Rolling collects snow volume")
	roll_to_radius(b,1.49)
	game.stack_ball()
	check(b.balls.size()==1 and b.loose.visible,"Base stacks and body ball spawns")
	roll_to_radius(b,1.04)
	game.stack_ball()
	check(b.balls.size()==2,"Body becomes second ball")
	roll_to_radius(b,.68)
	game.stack_ball()
	check(b.balls.size()==3 and not b.loose.visible and game.collect_mode,"Head completes build and enters gathering mode")
	var bare: Dictionary = Judge.evaluate(b.snapshot())
	check(bare.total<=76 and not b.accessories.has(&"eyes"),"Bare head is penalized")
	game.player.position = Vector3.ZERO
	game.request_accessory(&"eyes")
	check(game.carried_accessory==&"","Must visit the coal station")
	for id: StringName in Builder.DECORATIONS:
		game.player.position = game.SUPPLIES[id]
		game.request_accessory(id)
		if id in [&"left_arm",&"right_arm"]:
			check(game.stick_picker.visible,"Arm gathering opens individual stick selection")
			game.choose_stick(7 if id==&"left_arm" else 23)
		check(game.carried_accessory==id,"Collect "+String(id)+" at its station")
		game.player.position = Vector3(2.2,0,0)
		game.stack_ball()
		check(game.pending_accessory==id,"Place "+String(id)+" at stand")
		game.advance_round(game.ORNAMENT_SECONDS+.02)
		check(b.accessories.has(id),"Placement uses round time and adds "+String(id))
	check(game.round_time<game.ROUND_SECONDS-20,"All placements consume round time")
	var full: Dictionary = Judge.evaluate(b.snapshot())
	check(full.total>bare.total and full.scores.Finish==20,"Complete face and arms score higher")
	check(b.arm_variants.left==7 and b.arm_variants.right==23 and b.snapshot().arm_variants==b.arm_variants,"Independent selected sticks survive the snapshot")
	var profiles := {}
	for variant in range(32):
		var shape_id := str(Builder.stick_profile(variant))
		profiles[shape_id] = true
	check(profiles.size()==32 and Builder.stick_profile(7)==Builder.stick_profile(7),"All 32 stick silhouettes are distinct and reproducible")
	check(not b.set_arm_variant(&"right_arm",7),"Existing left and right arms cannot become identical picks")
	for i in range(4):
		b.cycle_palette()
		check(b.snapshot().palette==(i+1)%4,"Style family is serialized and reproducible")
	game.inspecting = true
	game.update_camera(1.0)
	await frame_image("02-finished-build")
	game.submit()
	check(game.submitted and game.finale.standings.size()==1,"Practice never creates opponents")
	game.finale.advance(4.0)
	await frame_image("03-practice-result")
	game.reset_round()
	check(b.balls.is_empty() and not game.submitted,"New round resets build and timer")
	for desired in [1.12,.83,.63]:
		roll_to_radius(b,desired)
		game.stack_ball()
	game.player.position = game.SUPPLIES[&"eyes"]
	game.request_accessory(&"eyes")
	game.player.position = Vector3(2.2,0,0)
	game.stack_ball()
	game.round_time = .2
	game.advance_round(.3)
	check(game.submitted and not b.accessories.has(&"eyes"),"An unfinished ornament is not awarded when time expires")
	game.reset_round()
	# QA-only final reveal entries, bypassing the public lobby for the cinematic.
	var fixture: Array = []
	for i in range(4):
		var rows := [{"radius":1.45-.12*i,"squash":1.0,"offset":[0.0,0.0]}, {"radius":1.1-.08*i,"squash":1.0,"offset":[0.04,0.0]}, {"radius":.82,"squash":1.0,"offset":[0.05,0.0]}]
		var snapshot := {"balls":rows,"decorations":["eyes","nose","mouth","buttons","left_arm","right_arm","scarf","hat"],"palette":i,"yaw":0.0,"height":0.0}
		fixture.append({"name":"QA %d" % [i+1],"build":snapshot,"rank":i+1,"score":95-10*i})
	game.show_finale()
	game.submitted = true
	game.finale.begin_contest(fixture)
	game.finale.advance(1.9)
	check(game.finale.platforms["QA 4"].start>=0.0 and game.finale.platforms["QA 1"].start<0.0,"Last-place platform reveals first")
	game.finale.advance(.5)
	await frame_image("04-qa-ice-break")
	for i in range(50): game.finale.advance(.3)
	check(not game.finale.platforms["QA 4"].cargo.visible and game.finale.platforms["QA 1"].cargo.visible,"Eliminated contestants fall, winner stays above water")
	await frame_image("05-qa-winner")
	var large: Array = []
	for i in range(12):
		var row: Dictionary = fixture[i%4].duplicate(true)
		row.name = "QA Large %d" % (i+1)
		row.score = 94-i
		row.rank = i+1
		large.append(row)
	game.finale.begin_contest(large)
	game.finale.advance(1.4)
	check(game.finale.platforms.size()==12 and game.finale.platforms["QA Large 12"].start>=0.0,"Large finale reveals twelfth place first")
	for i in range(145): game.finale.advance(.3)
	check(game.finale.platforms["QA Large 1"].cargo.visible and not game.finale.platforms["QA Large 2"].cargo.visible,"Large finale leaves only winner")
	await frame_image("06-qa-large-winner")
	print("SNOWMAN score bare=",bare.total," finished=",full.total," failures=",failures)
	quit(0 if failures.is_empty() else 1)
