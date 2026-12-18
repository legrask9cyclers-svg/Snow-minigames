extends SceneTree
## Capture deterministic gameplay input from the real standalone yard.

func _initialize() -> void:
	run.call_deferred()

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func run() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_user_data_dir().contains("snowman-capture-godot-appdata"):
		quit(1)
		return
	var folder := OS.get_environment("NF_SNOWMAN_CAPTURE_DIR")
	if folder.is_empty():
		quit(1)
		return
	change_scene_to_file("res://yard.tscn")
	await scene_changed
	var game := current_scene
	var distance: float = game.builder.rolling_distance
	game.camera_yaw = 0.0
	game.update_camera(1.0)
	for frame in range(192):
		if frame==0:
			key(KEY_D,true)
			key(KEY_W,true)
		if frame==122:
			key(KEY_D,false)
			key(KEY_W,false)
			key(KEY_SPACE,true)
		if frame==123:
			key(KEY_SPACE,false)
		await process_frame
		if frame%2==0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(folder.path_join("roll-%04d.jpg" % [frame/2]),.9)
	print("CAPTURE movement ",distance," -> ",game.builder.rolling_distance,"; stacked ",game.builder.balls.size())
	quit(0 if game.builder.balls.size()>0 or game.builder.rolling_distance>distance else 1)
