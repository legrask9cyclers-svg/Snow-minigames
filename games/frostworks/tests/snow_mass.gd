extends SceneTree
## Exercise the yard's real rolling, stacking, shape and responsive mass HUD.
const Builder = preload("res://scripts/snowman_builder.gd")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		push_error(label)

func inspect_hud(game: Node, tag: String) -> void:
	for frame in 6: await process_frame
	var panel: Control = game.touch_status_panel if game.touch_mode else game.decor_panel
	var label: Label = game.touch_mass if game.touch_mode else game.mass_label
	var screen := root.get_visible_rect()
	check(label.is_visible_in_tree() and panel.get_global_rect().encloses(label.get_global_rect()),"Mass visible inside panel "+tag)
	check(screen.encloses(panel.get_global_rect()),"Mass panel inside viewport "+tag)
	check(not panel.get_global_rect().intersects(game.clock_box.get_global_rect()),"Clock is clear "+tag)
	check(not panel.get_global_rect().intersects(game.touch_toggle.get_global_rect()),"Toggle is clear "+tag)
	check(game.touch_mass.text==game.mass_label.text,"Both layouts use the same value")
	var path := OS.get_environment("NF_SNOWMAN_CAPTURE_DIR")
	if not path.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var name := "mass-%dx%d-%s.png" % [root.size.x,root.size.y,tag]
		check(root.get_texture().get_image().save_png(path.path_join(name))==OK,"Capture "+name)

func check_round_time(limit: float) -> void:
	# Run a feasible route at 60 physics ticks/sec. Start with the direct
	# approach and use four out-and-back passes to reach the cap at the ring.
	var probe := Builder.new()
	root.add_child(probe)
	var ticks := 0
	for i in 3:
		check(is_equal_approx(probe.rolling_speed_mps(),5.0),"Each new ball starts at full speed")
		var distance := (pow(Builder.MAX_RADIUS,3.0)-pow(Builder.MIN_RADIUS,3.0))/.052+.05
		var length := (distance-probe.rolling_position.length())/8.0
		for leg in 9:
			var target := Vector3.ZERO if leg%2==0 else Vector3.RIGHT*length
			while probe.rolling_position.distance_to(target)>.0001 and ticks<limit*60:
				var speed := probe.rolling_speed_mps()
				var step := (target-probe.rolling_position).limit_length(speed/60.0)
				probe.roll(step)
				check(probe.rolling_speed_mps()<=speed+.00001 and speed>=2.79999,"Resistance never reverses or stalls")
				ticks+=1
		check(is_equal_approx(probe.rolling_speed_mps(),2.8),"Maximum mass reaches minimum rolling speed")
		check(probe.stack(),"Maximum ball reaches ring")
	check(ticks/60.0<limit and probe.balls.size()==3,"All three maximum balls can be stacked within the round")
	print("Three maximum snowballs stacked in %.2f simulated seconds" % (ticks/60.0))
	probe.queue_free()

func run() -> void:
	if not OS.get_user_data_dir().contains("snowman-mass-godot-appdata"):
		quit(1)
		return
	change_scene_to_file("res://yard.tscn")
	await scene_changed
	var game := current_scene
	game.set_touch_mode(root.size.y<540)
	check_round_time(game.ROUND_SECONDS)
	var b: Node3D = game.builder
	check(is_equal_approx(Builder.ball_mass_kg(1.0),400.0*PI),"One-meter radius at 300 kg per cubic meter")
	check(game.mass_label.text=="Ball 28 kg","Seed is counted once")
	var seed_mass: float = b.total_mass_kg()
	b.roll(Vector3.RIGHT)
	check(is_equal_approx(b.total_mass_kg()-seed_mass,.052*400.0*PI),"Growth reflects distance rolled")
	var before_shape: float = b.total_mass_kg()
	var before_speed: float = b.rolling_speed_mps()
	check(before_speed<5.0 and before_speed>2.8,"An intermediate mass slows the ball")
	b.shape(.24)
	check(is_equal_approx(before_shape,b.total_mass_kg()) and is_equal_approx(before_speed,b.rolling_speed_mps()),"Shaping loose snow preserves mass and speed")
	b.shape(-.24)
	for i in 3:
		for j in 6:
			b.roll(Vector3(10 if j%2==0 else -10,0,0)-b.rolling_position)
		check(is_equal_approx(b.rolling_radius,Builder.MAX_RADIUS),"Radius capped")
		if i==2:
			b.roll(Vector3(-3,0,3)-b.rolling_position)
			var direction: Vector3 = -b.rolling_position.normalized()
			game.player.position = b.rolling_position-direction*(b.rolling_radius+.26)
			game.player.rotation.y = atan2(direction.x,direction.z)
			check(game.mass_label.text=="Ball 5,343 kg  •  Total 16,028 kg","Round after summing, including loose snow")
			game.update_camera(1.0)
			await inspect_hud(game,"rolling")
		b.roll(-b.rolling_position)
		var before: float = b.total_mass_kg()
		game.stack_ball()
		check(is_equal_approx(b.total_mass_kg(),before+(seed_mass if i<2 else 0.0)),"Stack transfer plus next seed")
	check(b.rolling_mass_kg()==0.0 and game.mass_label.text=="Total snow 16,028 kg","Hidden loose ball excluded")
	b.shape(-.24)
	b.toggle_decoration(&"hat")
	check(game.mass_label.text=="Total snow 16,028 kg","Decorating and shaping preserve snow mass")
	game.inspecting = true
	game.update_camera(1.0)
	await inspect_hud(game,"stacked")
	game.reset_round()
	check(game.mass_label.text=="Ball 28 kg","Reset clears old total")
	print("SNOW_MASS ",root.size," failures=",failures)
	quit(0 if failures.is_empty() else 1)
