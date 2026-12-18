extends Node3D
## Fixed-camera diorama. Distances are in metres, facing down -Z.
## Only the near ridge casts shadows. Tree, snow and lodge pieces are batched.
const Daybreak = preload("res://scene/daybreak.gdshader")
const Smoke = preload("res://scene/smoke.gdshader")
const Needles = preload("res://scene/needles.gdshader")
var _rng := RandomNumberGenerator.new()
var _opaque := StandardMaterial3D.new()
var _paint := StandardMaterial3D.new()
var _box_poses: Array[Transform3D] = []
var _box_colors: Array[Color] = []
var _glass: Array[Transform3D] = []

func _ready() -> void:
	_rng.seed = 157008
	for mat: StandardMaterial3D in [_opaque,_paint]:
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = .95
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_light()
	_mountains()
	_shoreline()
	_forest()
	_lodge()

func _light() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var dawn := ShaderMaterial.new()
	dawn.shader = Daybreak
	sky.sky_material = dawn
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c0d3ff")
	env.ambient_light_energy = .57
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-29,-122,0)
	sun.light_energy = .67
	sun.light_color = Color("ffcca0")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 43.0
	sun.shadow_bias = .045
	sun.shadow_normal_bias = 1.3
	add_child(sun)

func _mesh(mesh: Mesh, material: Material, shadows := false) -> void:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = material
	if not shadows: item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)

func _batch(mesh: Mesh, poses: Array[Transform3D], colors: Array[Color], material: Material, shadows := false) -> MultiMeshInstance3D:
	var layer := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i, poses[i])
		if mm.use_colors: mm.set_instance_color(i, colors[i])
	layer.multimesh = mm
	layer.material_override = material
	if not shadows: layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)
	return layer

func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	if normal.y < 0: normal = -normal
	tool.set_normal(normal)
	tool.set_color(color)
	tool.add_vertex(a)
	tool.add_vertex(c)
	tool.add_vertex(b)

func _mountains() -> void:
	# Three ridges with craggy radial gullies, blue aerial haze and warm
	# snowfields facing the rising sun. Flat-painted facets cost one draw.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 6213
	noise.frequency = .16
	noise.fractal_octaves = 4
	for layer in 3:
		var z := -120.0+layer*25.0
		var peaks := [[-115,38],[-75,11],[-49,14],[-22,21],[3,19],[24,26],[44,28],[58,25],[91,24],[124,36]]
		var previous := []
		for row in 17:
			var points := []
			var t := float(row)/16.0
			for i in 201:
				var x := (i-100)*1.21
				var highest := -1.0
				var ridge := 0.0
				for peak: Array in peaks:
					var span := float(peak[0]) + layer*9.4
					var elevation := float(peak[1])-absf(x-span)*.77
					if elevation > highest:
						highest = elevation
						ridge = span
				highest = maxf(7.0,highest-layer*7.1)
				var gully := noise.get_noise_2d(x*2.0 + t*(x-ridge)*.8,row*.57+layer*75.0)
				var h := lerpf(highest,-1.0,t)+gully*(2.45-layer*.4)
				var p := Vector3(x+gully*.76+_rng.randf_range(-.34,.34),h,z+t*21.0+gully*4.4)
				points.append(p)
				if row==0 or i==0: continue
				var a: Vector3 = previous[i-1]
				var b: Vector3 = previous[i]
				var c: Vector3 = points[i-1]
				for tri: Array in [[a,b,p],[a,p,c]]:
					var normal: Vector3 = (tri[1]-tri[0]).cross(tri[2]-tri[0]).normalized()
					if normal.z<0: normal = -normal
					var light := clampf(-normal.x*.81+normal.y*.54-normal.z*.35,0.0,1.0)
					var snow := smoothstep(.35,.72,normal.y+gully*.45)
					var tint := Color("40557b").lerp(Color("a4bee4"),snow)
					tint = tint.lerp(Color("ffb48b"),light)
					tint = tint.lerp(Color("acbbda"),.10+layer*.06+minf(.30,t*.46))
					if layer==2:
						tint = Color("495b81").lerp(Color("8798b8"),.41+normal.y*.22)
					_face(tool,tri[0],tri[1],tri[2],tint)
			previous = points
	_mesh(tool.commit(),_paint)

func _edge(x: float) -> float:
	return -27.5 + .021*x*x + sin(x*1.04)*.45 + sin(x*.59)*.69

func _shoreline() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := []
	for row in 18:
		var current := []
		for i in 101:
			var x := (i-50)*.6
			var z := _edge(x)-row*1.8
			var y := -.10 if row==0 else .31+row*.077+.24*sin(x*.53+row*.78)+.11*sin(x*2.1-row)
			var p := Vector3(x,y,z)
			current.append(p)
			if i>0 and row>0:
				var a: Vector3 = previous[i-1]
				var b: Vector3 = previous[i]
				var c: Vector3 = current[i-1]
				_face(tool,a,b,p,Color("e5ecff"))
				_face(tool,a,p,c,Color("e1e9fa"))
		previous = current
	_mesh(tool.commit(),_opaque,true)
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	var poses: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in 125:
		var x := _rng.randf_range(-24,24)
		var at := Vector3(x,-.1,_edge(x)+_rng.randf_range(-1.9,.58))
		var size := Vector3(_rng.randf_range(.39,1.9),_rng.randf_range(.17,.72),_rng.randf_range(.45,1.3))
		if i%4==1:
			poses.append(Transform3D(Basis.from_scale(size),at))
			colors.append(Color("6c7992"))
			at.y += size.y*.37
			size *= Vector3(.97,.77,.98)
		poses.append(Transform3D(Basis.from_scale(size),at))
		colors.append(Color("e8efff"))
	# The CC0 rock tile arrives standing in XY, relief facing +Z. Tilt the
	# relief up and bury the flat back and perimeter under the snow line.
	var source := preload("res://assets/shore/frozen_shoreline.glb").instantiate()
	var rock: Mesh = source.find_children("*","MeshInstance3D")[0].mesh
	var patches: Array[Transform3D] = []
	for p: Vector3 in [Vector3(-14.1,4.9,.34),Vector3(-6.8,3.6,.29),Vector3(5.6,3.1,.27),Vector3(14.8,4.6,.35)]:
		var at := Vector3(p.x,-.23,_edge(p.x)+1.22)
		var orientation := Basis(Vector3.UP,atan(-.042*p.x))*Basis(Vector3.RIGHT,-PI*.5+p.z)
		patches.append(Transform3D(orientation.scaled_local(Vector3(p.y,2.85,4.2)),at))
		for j in range(-1,2):
			var cap := at+orientation*Vector3(j*p.y*.34,2.84,.06)
			var size := Vector3(p.y*.295,.19+.08*cos(p.x+j),.56+.20*sin(p.x+j))
			poses.append(Transform3D(Basis(Vector3.UP,atan(-.042*p.x)).scaled_local(size),cap))
			colors.append(Color("dce7f9"))
	_batch(sphere,poses,colors,_opaque,true)
	_batch(rock,patches,[],null)
	source.free()

func _spruce(near: bool) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10 if near else 7
	var arms := 9 if near else 6
	for i in 5:
		var base := Vector3(.012,0,0).rotated(Vector3.UP,i*TAU/5)
		var next := base.rotated(Vector3.UP,TAU/5)
		_face(tool,base,next,Vector3.UP*.88,Color("372e35"))
	for level in rings:
		var t := float(level)/rings
		var y := .16+.82*t
		var width := (.179-.141*t)*(1.0+.09*sin(level*4.0))
		for i in arms:
			var angle := i*TAU/arms+.45*level+_rng.randf_range(-.15,.15)
			var direction := Vector3(cos(angle),0,sin(angle))
			var side := Vector3(-direction.z,0,direction.x)
			var length := width*_rng.randf_range(.71,1.18)
			var center := Vector3(0,y,0)
			var tip := center+direction*length-Vector3.UP*length*_rng.randf_range(.15,.58)
			var base := center+Vector3.UP*minf(.98-y,.102)
			var span := length*(.48 if near else .71)
			var l := center+direction*length*.65-side*span-Vector3.UP*length*_rng.randf_range(.03,.24)
			var r := center+direction*length*.67+side*span-Vector3.UP*length*_rng.randf_range(.03,.24)
			var crest := center+direction*length*.70+Vector3.UP*length*.10
			var shade := Color("263750").lerp(Color("42516a"),_rng.randf())
			var snow := Color("a0b7db").lerp(Color("f3f4ff"),_rng.randf())
			_face(tool,center,l,tip,shade)
			_face(tool,center,tip,r,shade)
			if near:
				var low_l := l-Vector3.UP*length*.24
				var low_r := r-Vector3.UP*length*.24
				_face(tool,tip,low_l,l,shade)
				_face(tool,tip,r,low_r,shade)
				_face(tool,base,l,crest,snow)
				_face(tool,base,crest,r,snow)
				_face(tool,crest,l,tip,snow.darkened(.16))
				_face(tool,crest,tip,r,snow.darkened(.09))
			else:
				_face(tool,base,l,tip,snow)
				_face(tool,base,tip,r,snow.darkened(.2))
	return tool.commit()

func _forest() -> void:
	var near := _spruce(true)
	var remote := _spruce(false)
	var needles := ShaderMaterial.new()
	needles.shader = Needles
	for tier in 3:
		var poses: Array[Transform3D] = []
		var shades: Array[Color] = []
		for i in [52,126,180][tier]:
			var x := _rng.randf_range(-22.0-tier*10,22.0+tier*10)
			if tier>0:
				x = lerpf(-31.0,31.0,float(i)/[52,126,180][tier])+_rng.randf_range(-.31,.31)
			var z := _edge(x)-_rng.randf_range(2.0,6.0) if tier==0 else -31.0-tier*7.0-_rng.randf_range(.0,9.0)
			if tier==0 and x>6.0 and x<15.5: continue
			var scale_y := _rng.randf_range(3.3,6.9)-tier*.45
			if tier==0 and absf(x)>10: scale_y *= 1.22
			if tier>0: scale_y *= .92
			if absf(x/(5.6-z)+.60)<.088: scale_y *= .69
			var scale_x := scale_y*_rng.randf_range(.72,1.14)
			var pose := Basis(Vector3.UP,_rng.randf()*TAU).scaled(Vector3(scale_x,scale_y,scale_x))
			poses.append(Transform3D(pose,Vector3(x,.13+tier*.8,z)))
			shades.append([Color("f2f5ff"),Color("acbadb"),Color("788bae")][tier])
		_batch(near if tier==0 else remote,poses,shades,needles,tier==0)

func _beam(local: Transform3D, at: Vector3, size: Vector3, tint: String, roll := 0.0) -> void:
	_box_poses.append(local*Transform3D(Basis(Vector3.BACK,roll)*Basis.from_scale(size),at))
	_box_colors.append(Color(tint))

func _lighted_window(local: Transform3D, x: float, y: float, z: float, width: float, height: float) -> void:
	_beam(local,Vector3(x,y,z),Vector3(width+.17,height+.17,.09),"36242a")
	_glass.append(local*Transform3D(Basis.from_scale(Vector3(width,height,.064)),Vector3(x,y,z+.055)))
	_beam(local,Vector3(x,y,z+.097),Vector3(.055,height,.044),"683925")
	_beam(local,Vector3(x,y,z+.097),Vector3(width,.055,.044),"683925")
	_beam(local,Vector3(x,y-height*.5-.05,z+.08),Vector3(width+.28,.10,.26),"c5d0df")

func _lodge() -> void:
	var home := Transform3D(Basis(Vector3.UP,-.88),Vector3(11.6,.37,-29.55))
	for i in 12:
		var tint := ["834527","a45b33","915030"][i%3] as String
		_beam(home,Vector3(0,i*.179,0),Vector3(4.5,.168,5.55),tint)
		_beam(home,Vector3(0,i*.179,0),Vector3(4.39,.19,5.39),"532e21")
	for i in 8:
		_beam(home,Vector3(0,2.12+i*.175,0),Vector3(4.5-i*.56,.176,5.55),"8d492a")
	for sign_x in [-1.0,1.0]:
		var angle: float = -.554*sign_x
		_beam(home,Vector3(sign_x*1.32,2.61,0),Vector3(3.22,.23,6.44),"553527",angle)
		_beam(home,Vector3(sign_x*1.32,2.78,0),Vector3(3.29,.25,6.49),"e5e9fa",angle)
		_beam(home,Vector3(sign_x*1.32,2.63,3.23),Vector3(3.28,.15,.12),"c18346",angle)
		_beam(home,Vector3(sign_x*2.18,1.02,2.79),Vector3(.17,2.17,.18),"5c3324")
	_beam(home,Vector3(0,.09,3.35),Vector3(5.55,.19,1.26),"6b4228")
	for i in 7:
		_beam(home,Vector3(-2.65+.88*i,.44,3.92),Vector3(.086,.93,.095),"533327")
	_beam(home,Vector3(0,.85,3.92),Vector3(5.55,.102,.12),"643722")
	_beam(home,Vector3(0,.93,3.92),Vector3(5.55,.065,.13),"d3e3ff")
	_beam(home,Vector3(0,.95,2.83),Vector3(.72,1.62,.10),"4d2d22")
	_beam(home,Vector3(0,.97,2.90),Vector3(.57,1.54,.07),"915335")
	_beam(home,Vector3(-.18,.95,2.95),Vector3(.08,.09,.07),"ebb965")
	for x: float in [-1.56,-.62,.62,1.56]:
		_lighted_window(home,x,1.20,2.805,.63,.89)
	_lighted_window(home,0,2.52,2.81,.47,.57)
	var side := home*Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO)
	for x: float in [-1.8,-.45,1.65]:
		_lighted_window(side,x,1.15,2.29,.69,.92)
	_beam(home,Vector3(1.05,3.40,-.87),Vector3(.53,1.55,.63),"63586a")
	for j in 5:
		_beam(home,Vector3(1.05,3.12+j*.21,-.87),Vector3(.56,.039,.66),"4d4657")
	_beam(home,Vector3(1.05,4.21,-.87),Vector3(.68,.14,.74),"d5def1")
	var box := BoxMesh.new()
	_batch(box,_box_poses,_box_colors,_opaque,true)
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Color("ffcb66")
	lit.emission_enabled = true
	lit.emission = Color("ff8e24")
	lit.emission_energy_multiplier = .42
	_batch(box,_glass,[],lit)
	var plume := MultiMeshInstance3D.new()
	var smoke := MultiMesh.new()
	smoke.transform_format = MultiMesh.TRANSFORM_3D
	smoke.use_custom_data = true
	smoke.mesh = QuadMesh.new()
	smoke.instance_count = 13
	for i in smoke.instance_count:
		smoke.set_instance_transform(i,Transform3D.IDENTITY)
		smoke.set_instance_custom_data(i,Color(float(i)/smoke.instance_count,0,0,0))
	plume.multimesh = smoke
	plume.position = home*Vector3(1.05,4.24,-.87)
	plume.custom_aabb = AABB(Vector3(-1,0,-1),Vector3(4,4,2))
	var vapor := ShaderMaterial.new()
	vapor.shader = Smoke
	plume.material_override = vapor
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plume)
