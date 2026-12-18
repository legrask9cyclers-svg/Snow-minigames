extends RefCounted
## The local origin is the waterline, 95 mm below the lake surface.
const RADIUS := .24
const SEGMENTS := 58

static func build(hole: Node3D) -> void:
	var water := CylinderMesh.new()
	water.top_radius = RADIUS+.004
	water.bottom_radius = RADIUS+.004
	water.height = .009
	water.radial_segments = SEGMENTS
	var surface := MeshInstance3D.new()
	surface.mesh = water
	var material := ShaderMaterial.new()
	material.shader = preload("res://scene/fishing_water.gdshader")
	surface.material_override = material
	hole.add_child(surface)

	var facets := SurfaceTool.new()
	facets.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 390001
	var edge: Array[PackedVector3Array] = []
	for i in SEGMENTS:
		var angle := TAU*i/SEGMENTS
		var axis := Vector3(cos(angle),0,sin(angle))
		var cut := RADIUS-rng.randf_range(.003,.014)
		edge.append(PackedVector3Array([
			axis*(RADIUS-.001)-Vector3.UP*.009,
			axis*(cut+.002)+Vector3.UP*.029,
			axis*cut+Vector3.UP*rng.randf_range(.077,.092),
			axis*(RADIUS+.004)+Vector3.UP*rng.randf_range(.096,.102),
			axis*rng.randf_range(.254,.274)+Vector3.UP*.094
		]))
	var tones := [Color("205066"),Color("4a8ba1"),Color("a0ccda"),Color("e4f5f7"),Color("b3d0db")]
	for i in SEGMENTS:
		var a := edge[i]
		var b := edge[(i+1)%SEGMENTS]
		for j in 4:
			var shade := rng.randf_range(.72,1.07)
			var low: Color = tones[j]*shade
			var high: Color = tones[j+1]*shade
			_triangle(facets,a[j],a[j+1],b[j],low,high,low)
			_triangle(facets,b[j],a[j+1],b[j+1],low,high,high)
	# The same draw call carries the loose chips on top of the cut edge.
	for i in 66:
		var angle := rng.randf_range(0,TAU)
		var axis := Vector3(cos(angle),0,sin(angle))
		var root := axis*(.254+.107*pow(rng.randf(),2.5))+Vector3.UP*.094
		var reach := rng.randf_range(.005,.024)
		var cross_axis := axis.cross(Vector3.UP)
		var a := root-axis*reach*.8
		var b := root+cross_axis*reach*.68
		var c := root+axis*reach
		var d := root-cross_axis*reach*.45
		var peak := root+Vector3.UP*reach*rng.randf_range(.28,.96)
		var rim := Color("bcdfed")
		var tip := Color("f8ffff")
		_triangle(facets,a,b,peak,rim,rim,tip)
		_triangle(facets,b,c,peak,tones[2],rim,tip)
		_triangle(facets,c,d,peak,tones[2],tones[1],rim)
		_triangle(facets,d,a,peak,tones[1],rim,tip)
	facets.generate_normals()
	var wall := MeshInstance3D.new()
	wall.name = "CutIce"
	wall.mesh = facets.commit()
	var ice := StandardMaterial3D.new()
	ice.cull_mode = BaseMaterial3D.CULL_DISABLED
	ice.vertex_color_use_as_albedo = true
	ice.vertex_color_is_srgb = true
	ice.roughness = .54
	wall.material_override = ice
	hole.add_child(wall)

static func _triangle(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3, ca: Color,cb: Color,cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)
