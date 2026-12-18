extends Node3D
## Local, staged competition finale. Multiplayer can provide authoritative rows.
signal reveal(rank: int, contestant: String, score: int, winner: bool)
signal complete(winner: String)

const Builder = preload("res://scripts/snowman_builder.gd")
const Judge = preload("res://scripts/round_judge.gd")
const Ice = preload("res://scripts/ice_platform.gdshader")
const Water = preload("res://scripts/finale_water.gdshader")
const Explorer = preload("res://scripts/explorer_actor.gd")

var standings: Array[Dictionary] = []
var platforms: Dictionary = {}
var elapsed := 0.0
var next_rank := 0
var running := false
var camera: Camera3D
var camera_target := Vector3.ZERO
var camera_position := Vector3.ZERO

func sample(radius: Array, ids: Array, palette: int, drift: float) -> Dictionary:
	var rows: Array = []
	for i in range(radius.size()):
		rows.append({"radius":radius[i],"squash":1.0,"offset":[drift*i,0.0]})
	return {"balls":rows,"decorations":ids,"palette":palette,"yaw":0.0,"height":0.0}

## Practice uses only the player's sculpture. QA may supply additional real test
## snapshots to exercise the elimination sequence, but the public round never
## creates opponent entries by itself.
func begin(player: Dictionary, appearance := 0) -> void:
	begin_contest([{"name":"YOU","build":player,"appearance":appearance}])

func begin_contest(entries: Array) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	standings.clear()
	platforms.clear()
	for i in range(entries.size()):
		var row: Dictionary = entries[i].duplicate(true)
		var result: Dictionary = Judge.evaluate(row.build)
		row.score = row.get("score",result.total)
		row.slot = i
		standings.append(row)
		var at := Vector3((float(i)-float(entries.size()-1)*0.5)*7.5,0,0)
		if entries.size()>4:
			at = Vector3((float(i%4)-1.5)*7.5,0,(floorf(float(i)/4.0)-1.0)*7.5)
		make_platform(row,at)
	if not standings[0].has("rank"):
		standings.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.score>b.score if a.score!=b.score else String(a.name)<String(b.name))
	else:
		standings.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a.rank)<int(b.rank))
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(130,130)
	water.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = Water
	water.material_override = mat
	add_child(water)
	water.position.y = -0.42
	add_lakeshore()
	camera = Camera3D.new()
	add_child(camera)
	camera_position = Vector3(0,8.0,14.0) if entries.size()==1 else Vector3(0,15.0,26.0)
	if entries.size()>4:
		camera_position = Vector3(0,28,34)
	camera_target = Vector3(0,2.0,0)
	camera.position = camera_position
	camera.look_at(camera_target)
	camera.fov = 51.0
	camera.make_current()
	elapsed = 0.0
	next_rank = standings.size()
	running = true
	show()

func make_platform(row: Dictionary, at: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	var disk := CylinderMesh.new()
	disk.top_radius = 3.1
	disk.bottom_radius = 3.0
	disk.height = 0.24
	disk.radial_segments = 56
	var ice := MeshInstance3D.new()
	ice.mesh = disk
	var finish := ShaderMaterial.new()
	finish.shader = Ice
	ice.material_override = finish
	root.add_child(ice)
	ice.position.y = -0.12
	var cargo := Node3D.new()
	root.add_child(cargo)
	var model: Node3D = Builder.new()
	cargo.add_child(model)
	model.showcase(row.build)
	model.position.x = -0.43
	model.scale = Vector3.ONE*0.82
	make_contestant(cargo,row.get("appearance",row.slot))
	var title := Label3D.new()
	root.add_child(title)
	title.text = row.name
	title.position = Vector3(0,0.3,3.4)
	title.font_size = 48
	title.pixel_size = 0.008
	title.modulate = Color("edf6f7")
	title.outline_size = 15
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var shards: Array[MeshInstance3D] = []
	for i in range(12):
		var shard := MeshInstance3D.new()
		var chunk := BoxMesh.new()
		chunk.size = Vector3(0.85+0.25*sin(i*2.2),0.18,0.42+0.13*cos(i*3.1))
		shard.mesh = chunk
		shard.material_override = Builder.material(Color("94cbd9"),0.46)
		root.add_child(shard)
		shard.hide()
		shards.append(shard)
	platforms[row.name] = {"root":root,"ice":ice,"mat":finish,"cargo":cargo,"label":title,"shards":shards,"start":-1.0,"gust_risk":Judge.wind_instability(row.build),"sculpture":model}
	var foam_mesh := TorusMesh.new()
	foam_mesh.inner_radius = 0.88
	foam_mesh.outer_radius = 1.0
	foam_mesh.rings = 42
	var foam := MeshInstance3D.new()
	foam.mesh = foam_mesh
	foam.material_override = Builder.material(Color("b1e0e4"),0.62)
	root.add_child(foam)
	foam.position.y = -0.38
	foam.hide()
	var droplets: Array[MeshInstance3D] = []
	var wet := Builder.material(Color("9bd1df"),.25)
	var droplet := SphereMesh.new()
	droplet.radius = .11
	droplet.height = .22
	droplet.radial_segments = 9
	droplet.rings = 6
	for i in range(18):
		var drop := MeshInstance3D.new()
		drop.mesh = droplet
		drop.material_override = wet
		root.add_child(drop)
		drop.hide()
		droplets.append(drop)
	platforms[row.name].foam = foam
	platforms[row.name].droplets = droplets

func add_lakeshore() -> void:
	var bank := TorusMesh.new()
	bank.inner_radius = 24.0
	bank.outer_radius = 55.0
	bank.rings = 96
	bank.ring_segments = 18
	var shore := MeshInstance3D.new()
	shore.mesh = bank
	var frozen := ShaderMaterial.new()
	frozen.shader = preload("res://scripts/powder.gdshader")
	frozen.set_shader_parameter("tint",Color("bccdd6"))
	shore.material_override = frozen
	add_child(shore)
	shore.scale.y = .08
	shore.position.y = -.55
	var rng := RandomNumberGenerator.new()
	rng.seed = 28519
	var finish := ShaderMaterial.new()
	finish.shader = load("res://scripts/frontier_winter.gdshader")
	var mobile_lod := OS.has_feature("web") or (DisplayServer.get_name()!="headless" and DisplayServer.window_get_size().y<540)
	for type in range(2):
		var species := "evergreen" if type==0 else "pine"
		var resource: PackedScene = load("res://assets/%s%d.glb" % [species,1 if mobile_lod else 0])
		var imported := resource.instantiate()
		var mesh: Mesh = imported.find_children("*","MeshInstance3D")[0].mesh
		var aabb := mesh.get_aabb()
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = MultiMesh.new()
		instance.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		instance.multimesh.mesh = mesh
		instance.multimesh.instance_count = 42
		instance.material_override = finish
		for i in range(42):
			var angle := (2.0*i+type)*TAU/84.0
			var radius := rng.randf_range(28.0,43.0)
			var scale_factor := rng.randf_range(4.4,7.2)/aabb.size.y
			var origin := Vector3(cos(angle)*radius,.25-aabb.position.y*scale_factor,sin(angle)*radius)
			instance.multimesh.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale_factor),origin))
		add_child(instance)
		imported.free()

func make_contestant(parent: Node3D, player_index: int) -> void:
	var avatar: Node3D = Explorer.new()
	parent.add_child(avatar)
	avatar.set_appearance(player_index)
	avatar.position = Vector3(1.75,0,1.0)
	avatar.rotation.y = (player_index%4-1.5)*.10

func advance(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	if next_rank>0 and elapsed >= 1.2+float(standings.size()-next_rank)*3.2:
		var row: Dictionary = standings[next_rank-1]
		var platform: Dictionary = platforms[row.name]
		platform.label.text = "%s  %d / 100" % [row.name,row.score] if standings.size()==1 else "#%d  %s  %d" % [next_rank,row.name,row.score]
		for p: Dictionary in platforms.values():
			p.label.hide()
		reveal.emit(next_rank,row.name,row.score,next_rank==1)
		if next_rank>1:
			platform.start = elapsed
		else:
			platform.cargo.get_child(1).celebrate()
		if standings.size()>1:
			var sculpture: Node3D = platform.cargo.get_child(0)
			var height: float = sculpture.height()*sculpture.scale.y
			camera_target = platform.root.position+Vector3.UP*maxf(1.6,height*.46)
			camera_position = platform.root.position+Vector3(0,maxf(7.5,height*.9),maxf(12.3,height+5.0))
		next_rank -= 1
	for platform: Dictionary in platforms.values():
		if float(platform.start)>=0.0:
			var local := clampf((elapsed-float(platform.start))/2.55,0.0,1.0)
			break_ice(platform,local)
		else:
			var gust := pow(maxf(0.0,sin(elapsed*1.55-.35)),3.0)
			platform.sculpture.rotation.z = gust*sin(elapsed*5.8)*float(platform.gust_risk)*.16
	camera.position = camera.position.lerp(camera_position,1.0-exp(-delta*4.0))
	if camera.position.distance_to(camera_target)>0.1:
		camera.look_at(camera_target)
	if next_rank==0 and elapsed>1.2+float(standings.size()-1)*3.2+2.5:
		running = false
		complete.emit(standings[0].name)

func break_ice(platform: Dictionary, t: float) -> void:
	var fall := smoothstep(0.24,0.68,t)
	var stress := smoothstep(0.10,0.30,t)
	var radius := 3.8*fall
	platform.mat.set_shader_parameter("stress",stress)
	platform.mat.set_shader_parameter("opening",radius)
	platform.cargo.position.y = -5.8*fall
	platform.cargo.rotation.z = .25*fall
	platform.cargo.get_child(1).fall_pose(fall)
	platform.cargo.visible = fall<.985
	var splash := clampf((t-.38)/.45,0.0,1.0)
	platform.foam.visible = splash>0.0 and splash<1.0
	platform.foam.scale = Vector3(1.0+3.4*splash,.055,1.0+3.4*splash)
	for i in range(platform.droplets.size()):
		var droplet: MeshInstance3D = platform.droplets[i]
		var age := clampf((t-.36)/(.29+.06*sin(i*2.2)),0.0,1.0)
		var angle := float(i)*TAU/18.0
		droplet.visible = age>0.0 and age<1.0
		droplet.position = Vector3(cos(angle)*age*2.8,-.30+4.3*age*(1.0-age),sin(angle)*age*2.8)
	for i in range(platform.shards.size()):
		var chip: MeshInstance3D = platform.shards[i]
		var angle := i*TAU/float(platform.shards.size())
		var edge := Vector3(cos(angle)*1.1,0,sin(angle)*.89)
		chip.visible = radius>.17
		chip.position = edge*radius*(.59+.21*sin(i*3.1))+Vector3.UP*(-.28+.30*sin(PI*fall))
		chip.rotation = Vector3(sin(i*3.7)*.25*fall,angle*1.42,.12*cos(i*1.6)*fall)
