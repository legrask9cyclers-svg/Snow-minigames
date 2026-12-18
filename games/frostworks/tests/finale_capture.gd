extends SceneTree
## A real-time Godot capture of a staged four-player QA reveal. The public
## lobby still requires human contestants. The clip demonstrates live ice physics.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if not OS.get_user_data_dir().contains("frostworks-finale-capture-godot-appdata") or DisplayServer.get_name()=="headless":
		quit(1)
		return
	var folder := OS.get_environment("FROSTWORKS_FINALE_FRAMES")
	if folder.is_empty():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	change_scene_to_file("res://yard.tscn")
	await scene_changed
	var game := current_scene
	game.set_process(false)
	game.show_finale()
	game.submitted = true
	var entries: Array = [
		{"name":"QA • Giant base", "build":game.finale.sample([1.85],[],0,0.0)},
		{"name":"QA • Missing head", "build":game.finale.sample([1.58,1.12],["buttons","left_arm","broom"],1,.08)},
		{"name":"QA • Classic", "build":game.finale.sample([1.45,1.10,.79],["eyes","nose","mouth","buttons","left_arm","right_arm","scarf","hat"],2,.02)},
		{"name":"QA • Winter character", "build":game.finale.sample([1.65,1.20,.86],["eyes","nose","mouth","buttons","left_arm","right_arm","scarf","hat","pipe","pinecone"],3,.08)}
	]
	game.finale.begin_contest(entries)
	for index in range(410):
		game.finale.advance(1.0/30.0)
		await process_frame
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_jpg(folder.path_join("finale-%04d.jpg"%index),.9)
		if error!=OK:
			push_error("Capture failed at frame %d"%index)
			quit(1)
			return
	print("FROSTWORKS FINALE: 410 frames at 30 fps; complete ",not game.finale.running)
	quit(0 if not game.finale.running else 1)
