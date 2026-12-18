extends SceneTree
const Actor = preload("res://scripts/explorer_actor.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#294052")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#b5d8e8")
	world.environment.ambient_light_energy = .8
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-35,-30,0)
	sun.light_energy=1.3
	var light := DirectionalLight3D.new()
	root.add_child(light)
	light.rotation_degrees=Vector3(-20,140,0)
	light.light_energy=.5
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=4.7
	camera.position=Vector3(0,2.0,10)
	camera.look_at(Vector3(0,2.0,0))
	for i in range(12):
		var actor := Actor.new()
		root.add_child(actor)
		actor.set_appearance(i)
		actor.position=Vector3((i%6-2.5)*1.25,2.05*(1-i/6),0)
		if i>=6:
			actor.position.y=0
		else:
			actor.position.y=2.15
		if i%3==1:
			actor.rotation_degrees.y=-15
			actor.animate(.3,true,false)
		elif i%3==2:
			actor.rotation_degrees.y=15
			actor.celebrate()
	for i in range(15): await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("FROST_AVATAR_PREVIEW")
	root.get_texture().get_image().save_png(path)
	quit()
