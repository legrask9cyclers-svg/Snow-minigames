extends SceneTree
## Staged local play, using the same fishing controls and presentation as a round.
var game
var failures := 0
func _initialize() -> void:
	run.call_deferred()

func check(cond: bool, reason: String) -> void:
	if not cond:
		failures+=1
		push_error(reason)

func shot(tag: String) -> void:
	if DisplayServer.get_name()=="headless": return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://"+tag+".jpg",.95)

func press(down: bool, touch: bool) -> void:
	var e: InputEvent
	if touch:
		e=InputEventScreenTouch.new()
		e.position=game.reel.get_global_rect().get_center()
		e.pressed=down
		root.push_input(e,true)
	else:
		e=InputEventKey.new()
		e.keycode=KEY_SPACE
		e.pressed=down
		root.push_input(e,true)

func run() -> void:
	if not OS.get_user_data_dir().contains("angler-godot-appdata"):
		quit(1)
		return
	change_scene_to_file("res://lake.tscn")
	await scene_changed
	game=current_scene
	await shot("menu")
	game.set_physics_process(false)
	for mode in ["count","weight","value"]:
		game.choose("practice")
		game.enter(mode)
		await process_frame
		var touch: bool=mode=="weight"
		var held:=false
		for tick in 7200:
			var rod=game.rod
			var active: bool=rod.phase=="bite" or (rod.phase=="reeling" and rod.tension<(.73 if held else .37))
			if active!=held:
				press(active,touch)
				held=active
			if tick==40 and mode=="count": await shot("practice")
			game._physics_process(1.0/60)
			if mode=="count" and rod.phase=="caught" and rod.fish.size()==1 and not game.spots[0].count:
				game.spots[0].update_spot(rod.snapshot(),.46)
				await shot("landing")
		check(game.stage=="judging" and game.clock==0,"Whistle and judging")
		check(game.rod.fish.size()>0,"Catch by touch or keyboard in "+mode)
		var total: int=game.judge.rows[0].score
		game.set_rod(true)
		game._physics_process(1.0)
		check(game.judge.rows[0].score==total,"Locked result")
		print("LAKE ",mode," touch=",touch," fish=",game.rod.fish.size()," score=",total)
		game.judge.finish()
		game.judge.replay_requested.emit()
		await process_frame
	game.begin_round("count",["A","B","C","D","E"],0)
	await shot("five-seats")
	print("LAKE_PLAY failures=",failures)
	quit(1 if failures else 0)
