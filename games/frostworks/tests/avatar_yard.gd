extends SceneTree
## Play the production yard and finale. The origin and four-player standings
## are staged QA fixtures. All camera framing uses the real game cameras.
var failures: Array[String] = []
var game: Node
var folder := ""

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures.append(message)

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func press(code: Key) -> void:
	key(code,true)
	await process_frame
	key(code,false)
	await process_frame

func wait_frames(n: int) -> void:
	for i in n:
		await process_frame

func snap(title: String) -> void:
	if folder.is_empty() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var path := folder.path_join("scout-"+title+".jpg")
	check(root.get_texture().get_image().save_jpg(path,.96)==OK,"Capture "+title)

func stage_ball() -> void:
	game.builder.rolling_position = Vector3(-.75,0,.54)
	game.builder.update_loose()
	game.player.position = game.builder.rolling_position+Vector3(-.55,0,.65)
	game.camera_yaw = 0.0
	game.camera_distance = 9.0
	game.update_camera(1.0)

func run() -> void:
	if not OS.get_user_data_dir().contains("scout-godot-appdata"):
		quit(1)
		return
	folder = OS.get_environment("FROST_SCOUT_SHOTS")
	change_scene_to_file("res://yard.tscn")
	await scene_changed
	game = current_scene
	stage_ball()
	await wait_frames(12)
	check(root.get_camera_3d()==game.camera,"Yard camera")
	await snap("alpine")
	for i in range(1,13):
		await press(KEY_B)
		check(game.practice_look==i%12 and game.explorer.appearance_index==i%12,"B cycles "+str(i))
		if i in [1,3,4,6,7,9]:
			await snap("builder-%02d" % (i+1))
	await press(KEY_B)
	check(not game.started and game.avatar_button.text.contains("02/12"),"Picker does not start timer")
	key(KEY_D,true)
	await wait_frames(19)
	check(game.builder.rolling_distance>.6 and game.explorer.push_weight>.9,"Push the actual loose ball")
	await snap("rolling")
	key(KEY_D,false)
	await press(KEY_SPACE)
	stage_ball()
	await press(KEY_SPACE)
	check(game.builder.balls.size()==2,"Two real placements")
	await press(KEY_TAB)
	check(game.collect_mode,"Gathering mode")
	game.player.position = Vector3(1.9,0,-1.2)
	game.update_camera(1.0)
	key(KEY_S,true)
	await wait_frames(22)
	check(game.explorer.weight>.9 and game.explorer.push_weight<.1 and game.player.position.z>0,"Walk to supplies")
	await snap("walking")
	key(KEY_S,false)
	await press(KEY_ENTER)
	await wait_frames(92)
	var solo = game.finale.platforms["YOU"].cargo.get_child(1)
	check(root.get_camera_3d()==game.finale.camera and solo.appearance_index==1,"Practice result keeps avatar")
	check(solo.rig.get_bone_pose_rotation(solo.bones.UpperArm_L).angle_to(solo.rest_local.UpperArm_L)>1.5,"Winner raises arm")
	await snap("celebrate")
	await press(KEY_R)
	check(game.explorer.appearance_index==1 and game.practice_look==1 and not game.started and game.camera.current,"Retry keeps B selection")
	game.online_mode = true
	await press(KEY_B)
	check(game.practice_look==1,"Online slot cannot be changed with B")
	game.online_mode = false
	game.submitted = true
	game.update_touch_visibility()
	game.show_finale()
	var demo := [{"name":"QA WINNER","rank":1,"appearance":4},{"name":"QA SECOND","rank":2,"appearance":0},{"name":"QA THIRD","rank":3,"appearance":7},{"name":"QA FALL","rank":4,"appearance":3}]
	for row in demo:
		row.build = game.finale.sample([.82,.58,.39],["eyes","nose","mouth","buttons","left_arm","right_arm","hat","scarf"],2,.01)
	game.finale.begin_contest(demo)
	await wait_frames(126)
	var falling = game.finale.platforms["QA FALL"]
	var actor = falling.cargo.get_child(1)
	check(falling.start>=0 and falling.cargo.position.y<0 and falling.cargo.visible,"Last place is falling")
	check(actor.appearance_index==3 and actor.rig.get_bone_pose_rotation(actor.bones.UpperArm_L).angle_to(actor.rest_local.UpperArm_L)>.06,"Swept hair actor braces")
	await snap("falling")
	await wait_frames(60)
	check(not falling.cargo.visible and game.finale.platforms["QA WINNER"].cargo.visible,"Only last place dropped in first reveal")
	print("AVATAR YARD selections=12 practice_retry=1 staged_cast=4 failures=",failures)
	quit(0 if failures.is_empty() else 1)
