extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		push_error(label)

func touch(index: int, at: Vector2, held: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at*(Vector2(root.size)/root.get_visible_rect().size)
	event.pressed = held
	Input.parse_input_event(event)

func drag(index: int, at: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	var scale := Vector2(root.size)/root.get_visible_rect().size
	event.position = at*scale
	event.relative = relative*scale
	Input.parse_input_event(event)

func tap(control: Control, index := 1) -> void:
	var at := control.get_global_rect().get_center()
	touch(index,at,true)
	await process_frame
	touch(index,at,false)
	await process_frame

func within_view(control: Control) -> bool:
	var view := root.get_visible_rect()
	var bounds := control.get_global_rect()
	return view.has_point(bounds.position+Vector2.ONE) and view.has_point(bounds.end-Vector2.ONE)

func wait_touch_debounce() -> void:
	var until := Time.get_ticks_msec()+120
	while Time.get_ticks_msec()<until: await process_frame

func capture(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	var path := OS.get_environment("NF_SNOWMAN_CAPTURE_DIR")
	if path.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(path.path_join(name+".jpg"),.95)==OK,"Capture "+name)

func run() -> void:
	if not OS.get_user_data_dir().contains("snowman-touch-godot-appdata"):
		quit(1)
		return
	var physical := Vector2i(844,390)
	if OS.get_environment("FROSTWORKS_QA_VIEWPORT")=="720x400":
		physical = Vector2i(720,400)
	root.size = physical
	change_scene_to_file("res://yard.tscn")
	await scene_changed
	var game := current_scene
	game.set_touch_mode(true)
	for frame in range(6): await process_frame
	check(game.touch_mode and game.touch_stick.visible and not game.decor_panel.visible,"Touch layout replaces keyboard-only controls")
	for control: Control in [game.touch_stick,game.touch_main_panel,game.touch_stack,game.touch_status_panel,game.touch_context_panel,game.touch_toggle]:
		check(within_view(control),"Touch control remains inside viewport: "+String(control.name))
	await capture("touch-yard-%dx%d" % [physical.x,physical.y])
	var origin: Vector2 = game.touch_stick.get_global_rect().get_center()
	touch(0,origin,true)
	drag(0,origin+Vector2(65,-35),Vector2(65,-35))
	var before: Vector3 = game.builder.rolling_position
	for frame in range(34): await physics_frame
	check(game.builder.rolling_position.distance_to(before)>0.3,"Virtual thumbstick rolls snowball")
	var shape: float = game.builder.rolling_squash
	for button: Button in game.touch_actions:
		if button.text=="Taller":
			await tap(button,1)
			break
	print("MULTITOUCH axis=",game.touch_stick.axis," finger=",game.touch_stick.finger," shape=",shape," -> ",game.builder.rolling_squash)
	check(game.touch_stick.axis.length()>.5 and game.builder.rolling_squash>shape,"Second finger shapes while thumbstick remains held")
	touch(0,origin,false)
	await process_frame
	check(game.touch_stick.axis==Vector2.ZERO,"Releasing movement finger stops input")
	for index in range(3):
		game.builder.roll(-game.builder.rolling_position)
		await tap(game.touch_stack)
		await wait_touch_debounce()
	check(game.builder.balls.size()==3 and game.collect_mode,"Touch Stack places all three balls")
	await tap(game.touch_supplies)
	check(game.touch_selector.visible,"Touch opens the decoration picker")
	for option: Button in game.touch_ornaments:
		check(within_view(option),"Mobile ornament is visible")
	await capture("touch-supplies-%dx%d" % [physical.x,physical.y])
	game.player.position = game.SUPPLIES[&"eyes"]
	await tap(game.touch_ornaments[0])
	check(game.carried_accessory==&"eyes" and not game.touch_selector.visible,"Touch picks up eyes from station")
	game.player.position = Vector3(2.0,0,0)
	await tap(game.touch_stack)
	check(game.pending_accessory==&"eyes","Touch places selected decoration")
	game.advance_round(game.ORNAMENT_SECONDS+.02)
	check(game.builder.accessories.has(&"eyes"),"Timed decoration reaches sculpture")
	await wait_touch_debounce()
	game.player.position = game.SUPPLIES[&"left_arm"]
	await tap(game.touch_supplies)
	await tap(game.touch_ornaments[4])
	check(game.stick_picker.visible and game.carried_accessory==&"","Selecting an arm opens hand-picked stick silhouettes")
	for choice: Button in game.stick_choices:
		check(within_view(choice),"Stick silhouette fits mobile viewport")
	await capture("touch-stick-picker-%dx%d" % [physical.x,physical.y])
	await tap(game.stick_choices[3])
	check(game.carried_stick_variant==3 and game.carried_accessory==&"left_arm","Touch chooses an individual twig")
	game.player.position = Vector3(2.0,0,0)
	await wait_touch_debounce()
	await tap(game.touch_stack)
	game.advance_round(game.ORNAMENT_SECONDS+.02)
	check(game.builder.arm_variants.left==3 and game.builder.accessories.has(&"left_arm"),"The selected twig is installed on the sculpture")
	await tap(game.touch_inspect)
	check(game.inspecting,"Touch inspection mode")
	var previous_yaw: float = game.camera_yaw
	for button: Button in game.touch_actions:
		if button.text=="Orbit":
			await tap(button)
			break
	check(game.camera_yaw>previous_yaw,"Touch camera orbit")
	for button: Button in game.touch_actions:
		if button.text=="Finish":
			await tap(button)
			break
	check(game.submitted and not game.touch_stick.visible,"Touch submits and hides construction controls")
	game.reset_round()
	game.open_lobby()
	check(game.lobby_panel.visible and within_view(game.lobby_panel) and not game.touch_stick.visible,"Mobile lobby fits and pauses controls")
	await capture("touch-lobby-%dx%d" % [physical.x,physical.y])
	game.close_lobby()
	check(game.touch_stick.visible,"Closing lobby restores touch controls")
	print("TOUCH viewport physical=",physical," logical=",root.get_visible_rect().size," failures=",failures)
	quit(0 if failures.is_empty() else 1)
