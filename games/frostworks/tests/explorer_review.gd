extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var model: Node3D = load("res://assets/alpine_explorer.glb").instantiate()
	root.add_child(model)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-45,-25,0)
	var light := OmniLight3D.new()
	root.add_child(light)
	light.position = Vector3(2,1,3)
	light.light_energy = 0.9
	light.omni_range = 10
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	camera.position = Vector3(0.0,.2,3.5)
	camera.look_at(Vector3.ZERO)
	camera.fov = 39.0
	for i in range(15): await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("NF_SNOWMAN_CAPTURE_DIR")
	root.get_texture().get_image().save_jpg(path.path_join("explorer-front.jpg"),.95)
	camera.position = Vector3(3,.2,0)
	camera.look_at(Vector3.ZERO)
	for i in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(path.path_join("explorer-side.jpg"),.95)
	quit()
