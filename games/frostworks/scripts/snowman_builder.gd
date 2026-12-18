extends Node3D
## The reusable construction model. No timer, UI, network, score, or player input.

signal changed
signal ball_stacked(count: int)

const MAX_BALLS := 3
const MIN_RADIUS := 0.28
const MAX_RADIUS := 1.62
const PACKED_SNOW_KG_PER_M3 := 300.0
const PLACEMENT_REACH := 2.65
const DECORATIONS := [&"eyes", &"nose", &"mouth", &"buttons", &"left_arm", &"right_arm", &"scarf", &"hat", &"pipe", &"broom", &"pinecone"]
const PALETTES := [Color("b9363d"), Color("277b80"), Color("bf8532"), Color("66548b")]
const STYLE_NAMES := ["Hearth", "Glacier", "Harvest", "Twilight"]
const Powder = preload("res://scripts/powder.gdshader")

var balls: Array[Dictionary] = []
var accessories: Dictionary = {}
var arm_variants := {"left":0,"right":16}
var palette_index := 0
var display_yaw := 0.0
var rolling_radius := MIN_RADIUS
var rolling_squash := 1.0
var rolling_position := Vector3.ZERO
var rolling_distance := 0.0
var rolling_rotation := Quaternion.IDENTITY
var loose := Node3D.new()
var finished := Node3D.new()
var ornaments := Node3D.new()
var loose_mesh: MeshInstance3D
var snow_material: ShaderMaterial
var coal: StandardMaterial3D
var carrot: StandardMaterial3D
var bark: StandardMaterial3D
var hat_material: StandardMaterial3D
var cloth: StandardMaterial3D

func _ready() -> void:
	snow_material = ShaderMaterial.new()
	snow_material.shader = Powder
	snow_material.set_shader_parameter("sphere",1.0)
	snow_material.set_shader_parameter("tint",Color("d0e0e7"))
	coal = material(Color("262f33"),0.90)
	carrot = material(Color("d76c29"),0.75)
	bark = material(Color("604939"),0.95)
	hat_material = material(Color("29373d"),0.85)
	cloth = material(PALETTES[0],0.96)
	add_child(loose)
	add_child(finished)
	finished.add_child(ornaments)
	loose_mesh = snowball_mesh()
	loose.add_child(loose_mesh)
	reset()

static func material(col: Color, roughness := 0.8) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = roughness
	return mat

func snowball_mesh() -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 64
	sphere.rings = 32
	var mesh := MeshInstance3D.new()
	mesh.mesh = sphere
	mesh.material_override = snow_material
	return mesh

func reset() -> void:
	balls.clear()
	accessories.clear()
	arm_variants = {"left":0,"right":16}
	palette_index = 0
	display_yaw = 0.0
	finished.rotation = Vector3.ZERO
	cloth.albedo_color = PALETTES[0]
	for child in finished.get_children():
		if child != ornaments:
			finished.remove_child(child)
			child.queue_free()
	clear_ornaments()
	spawn_ball()
	changed.emit()

func spawn_ball() -> void:
	rolling_radius = MIN_RADIUS
	rolling_squash = 1.0
	rolling_distance = 0.0
	rolling_rotation = Quaternion.IDENTITY
	var starts := [Vector3(-5.8,0,6.6),Vector3(6.5,0,4.8),Vector3(-5.8,0,-6.0)]
	if balls.size() >= MAX_BALLS:
		loose.hide()
		return
	rolling_position = starts[balls.size()]
	loose.show()
	update_loose()

func update_loose() -> void:
	loose.position = rolling_position + Vector3.UP * rolling_radius * rolling_squash
	loose.scale = Vector3(rolling_radius,rolling_radius*rolling_squash,rolling_radius)
	loose_mesh.quaternion = rolling_rotation

## Roll on a flat surface. A host may project this displacement onto terrain first.
func roll(displacement: Vector3, yard_limit := 10.5) -> float:
	if not loose.visible:
		return 0.0
	var old := rolling_position
	rolling_position.x = clampf(rolling_position.x+displacement.x,-yard_limit,yard_limit)
	rolling_position.z = clampf(rolling_position.z+displacement.z,-yard_limit,yard_limit)
	var step := rolling_position-old
	var distance := step.length()
	if distance < 0.0001:
		return 0.0
	rolling_distance += distance
	# The sphere grows by volume. The smaller ball collects snow efficiently.
	rolling_radius = minf(MAX_RADIUS,pow(pow(rolling_radius,3.0)+distance*0.052,1.0/3.0))
	var axis := Vector3.UP.cross(step.normalized())
	rolling_rotation = (Quaternion(axis,distance/rolling_radius)*rolling_rotation).normalized()
	update_loose()
	changed.emit()
	return distance

## Radius tracks the volume collected by roll(). Shaping redistributes the
## same snow, so neither the vertical stretch nor stack overlap changes mass.
static func ball_mass_kg(radius: float) -> float:
	return (4.0 * PI / 3.0) * radius * radius * radius * PACKED_SNOW_KG_PER_M3

func rolling_mass_kg() -> float:
	return ball_mass_kg(rolling_radius) if loose.visible else 0.0

func total_mass_kg() -> float:
	var total := rolling_mass_kg()
	for piece: Dictionary in balls:
		total += ball_mass_kg(piece.radius)
	return total

func rolling_speed_mps() -> float:
	if not loose.visible:
		return 0.0
	# Ease into resistance as snow accumulates. Keep a positive floor even
	# when the active ball reaches the cap, independent of the parked stack.
	var t := clampf(inverse_lerp(ball_mass_kg(MIN_RADIUS),ball_mass_kg(MAX_RADIUS),rolling_mass_kg()),0.0,1.0)
	return lerpf(5.0,2.8,2.0*t/(1.0+t))

func shape(amount: float) -> void:
	if loose.visible:
		rolling_squash = clampf(rolling_squash+amount,0.76,1.24)
		update_loose()
	elif not balls.is_empty():
		balls[-1].squash = clampf(float(balls[-1].squash)+amount,0.76,1.24)
		rebuild_stack()
	changed.emit()

func can_stack() -> bool:
	return loose.visible and rolling_position.length() <= PLACEMENT_REACH and balls.size() < MAX_BALLS

func stack() -> bool:
	if not can_stack():
		return false
	# A slight offset records how accurately the player aimed at the marker.
	# First ball anchors the sculpture; later balls are centered by the same target.
	var offset := Vector2.ZERO if balls.is_empty() else Vector2(rolling_position.x,rolling_position.z)*0.13
	balls.append({"radius":rolling_radius,"squash":rolling_squash,"offset":offset})
	rebuild_stack()
	spawn_ball()
	ball_stacked.emit(balls.size())
	changed.emit()
	return true

static func needs_balls(id: StringName) -> int:
	return 3 if id in [&"eyes",&"nose",&"mouth",&"hat",&"scarf",&"pipe"] else 2

func toggle_decoration(id: StringName) -> bool:
	if id not in DECORATIONS or balls.size() < needs_balls(id):
		return false
	if accessories.has(id):
		accessories.erase(id)
	else:
		accessories[id] = true
	rebuild_ornaments()
	changed.emit()
	return true

func set_arm_variant(id: StringName, variant: int) -> bool:
	if id not in [&"left_arm",&"right_arm"] or variant<0 or variant>31:
		return false
	var side := "left" if id==&"left_arm" else "right"
	var other := "right" if side=="left" else "left"
	var other_id: StringName = &"right_arm" if side=="left" else &"left_arm"
	if accessories.has(other_id) and int(arm_variants[other])==variant:
		return false
	arm_variants[side] = variant
	rebuild_ornaments()
	changed.emit()
	return true

func cycle_palette() -> void:
	palette_index = (palette_index+1)%PALETTES.size()
	cloth.albedo_color = PALETTES[palette_index]
	rebuild_ornaments()
	changed.emit()

func rotate_display(radians: float) -> void:
	display_yaw = fposmod(display_yaw+radians,TAU)
	finished.rotation.y = display_yaw
	changed.emit()

func clear_ornaments() -> void:
	for child in ornaments.get_children():
		ornaments.remove_child(child)
		child.queue_free()

func rebuild_stack() -> void:
	for child in finished.get_children():
		if child != ornaments:
			finished.remove_child(child)
			child.queue_free()
	var y := 0.0
	for row: Dictionary in balls:
		var r: float = row.radius
		var h: float = r*row.squash
		var offset: Vector2 = row.offset
		var piece := snowball_mesh()
		finished.add_child(piece)
		piece.position = Vector3(offset.x,y+h,offset.y)
		piece.scale = Vector3(r,h,r)
		row.center = piece.position
		y += 2.0*h-r*0.12
	rebuild_ornaments()

func ellipsoid(parent: Node3D, pos: Vector3, size: Vector3, finish: Material) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 20
	sphere.rings = 10
	var node := MeshInstance3D.new()
	node.mesh = sphere
	node.material_override = finish
	parent.add_child(node)
	node.position = pos
	node.scale = size
	return node

func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, finish: Material, top_radius := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top_radius<0 else top_radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 28
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = finish
	parent.add_child(node)
	node.position = pos
	return node

func stick(start: Vector3, end: Vector3, width: float) -> void:
	var branch := cylinder(ornaments,(start+end)*0.5,width,(end-start).length(),bark,width*0.55)
	branch.basis = Basis(Quaternion(Vector3.UP,start.direction_to(end)))

## Thirty-two repeatable hand-selectable sticks. Each profile contains a crooked
## main stem plus asymmetric forks/twigs. The same geometry is rendered in the
## supply barrel, the picker and the installed arm, so selection is meaningful.
static func stick_profile(variant: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7301+clampi(variant,0,31)*7919
	var length := .85+float(variant%8)*.082+rng.randf_range(.0,.04)
	var start := Vector3.ZERO
	var knee := Vector3(length*.46,rng.randf_range(-.11,.24),rng.randf_range(-.15,.17))
	var tip := Vector3(length,rng.randf_range(-.20,.48),rng.randf_range(-.22,.25))
	var width := .038+rng.randf_range(0,.019)
	var segments: Array[Dictionary] = [
		{"start":start,"end":knee,"width":width},
		{"start":knee,"end":tip,"width":width*.76}
	]
	var fork := knee.lerp(tip,rng.randf_range(.33,.67))
	var fork_end := fork+Vector3(rng.randf_range(.14,.37),rng.randf_range(.17,.43),rng.randf_range(-.17,.19))
	segments.append({"start":fork,"end":fork_end,"width":width*.53})
	if variant%3!=0:
		var lower := knee.lerp(tip,rng.randf_range(.12,.45))
		var lower_end := lower+Vector3(rng.randf_range(.12,.28),rng.randf_range(-.34,-.10),rng.randf_range(-.15,.18))
		segments.append({"start":lower,"end":lower_end,"width":width*.39})
	if variant%5==0:
		var twig := start.lerp(knee,.63)
		segments.append({"start":twig,"end":twig+Vector3(.13,.18,-.13),"width":width*.35})
	return segments

func installed_stick(start: Vector3, variant: int, side: float, scale_factor: float) -> void:
	for branch: Dictionary in stick_profile(variant):
		var a: Vector3 = branch.start*scale_factor
		var b: Vector3 = branch.end*scale_factor
		a.x *= side
		b.x *= side
		stick(start+a,start+b,float(branch.width)*clampf(scale_factor,.75,1.25))

func box(parent: Node3D, pos: Vector3, size: Vector3, finish: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = finish
	parent.add_child(node)
	node.position = pos
	return node

func rebuild_ornaments() -> void:
	clear_ornaments()
	if balls.size() < 2:
		return
	var torso: Dictionary = balls[1]
	var tr: float = torso.radius
	var th: float = tr*torso.squash
	var tc: Vector3 = torso.center
	if accessories.has(&"buttons"):
		for step in [-0.42,0.0,0.42]:
			var forward := sqrt(1.0-step*step)*tr
			var diameter := maxf(0.11,tr*[.16,.13,.19,.14][palette_index])
			var shape := Vector3(diameter,diameter,diameter*.73)
			ellipsoid(ornaments,tc+Vector3(0,step*th,forward),shape,bark if palette_index==2 else coal)
	for side in [-1.0,1.0]:
		if accessories.has(&"left_arm" if side < 0.0 else &"right_arm"):
			var root := tc+Vector3(side*tr*0.84,th*0.25,0)
			var variant: int = arm_variants.left if side<0.0 else arm_variants.right
			installed_stick(root,variant,side,maxf(.58,tr))
	if accessories.has(&"broom"):
		var end := tc+Vector3(-tr*1.30,th*.70,0.16)
		stick(Vector3(end.x-0.30,0.25,end.z),end,0.042)
		for i in range(13):
			var angle := float(i)*TAU/13.0
			stick(Vector3(end.x-0.30,0.27,end.z),Vector3(end.x-0.30+cos(angle)*.19,.05,end.z+sin(angle)*.19),.018)
	if accessories.has(&"pinecone"):
		ellipsoid(ornaments,tc+Vector3(tr*.36,-th*.27,tr*.90),Vector3(.19,.30,.19),bark)
	if balls.size() < 3:
		return
	var head: Dictionary = balls[2]
	var r: float = head.radius
	var h: float = r*head.squash
	var centre: Vector3 = head.center
	if accessories.has(&"eyes"):
		for sign in [-1.0,1.0]:
			ellipsoid(ornaments,centre+Vector3(sign*r*0.32,h*0.18,r*0.926),Vector3.ONE*maxf(0.1,r*0.23),coal)
	if accessories.has(&"nose"):
		var nose_length := maxf(.22,r*[.60,.43,.83,.65][palette_index])
		var nose_radius := maxf(.055,r*[.19,.24,.14,.17][palette_index])
		var start := centre+Vector3(0,-h*.12,r*.88)
		var tip := start+Vector3(0,0,nose_length)
		if palette_index==3:
			var bend_at := start+Vector3(-nose_radius*.23,0,nose_length*.47)
			carrot_section(start,bend_at,nose_radius,nose_radius*.57)
			carrot_section(bend_at,tip+Vector3(nose_radius*.55,nose_radius*.35,0),nose_radius*.57,.012)
		else:
			carrot_section(start,tip,nose_radius,.012)
	if accessories.has(&"mouth"):
		for i in range(5):
			var x := (float(i)-2.0)*r*0.19
			var dy := (-0.45+0.045*absf(float(i)-2.0))*h
			ellipsoid(ornaments,centre+Vector3(x,dy,r*0.90),Vector3.ONE*maxf(0.07,r*0.12),coal)
	if accessories.has(&"pipe"):
		var pipe_end := centre+Vector3(r*.45,-h*.42,r*1.12)
		stick(centre+Vector3(r*.23,-h*.42,r*.91),pipe_end,.03)
		cylinder(ornaments,pipe_end+Vector3.UP*.08,.066,.16,bark,.072)
	if accessories.has(&"scarf"):
		var neck_y := centre.y-h*0.69
		var ring := TorusMesh.new()
		ring.inner_radius = r*0.52
		ring.outer_radius = r*0.92
		ring.rings = 36
		ring.ring_segments = 14
		var scarf := MeshInstance3D.new()
		scarf.mesh = ring
		scarf.material_override = cloth
		ornaments.add_child(scarf)
		scarf.position = Vector3(centre.x,neck_y,centre.z)
		scarf.scale.y = 0.48
		var tail := box(ornaments,Vector3(centre.x+r*0.58,neck_y-th*0.40,tc.z+tr*0.87),Vector3(maxf(0.13,r*0.25),th*0.78,0.085),cloth)
		tail.rotation.z = 0.12
		var stripe_mat := material(PALETTES[palette_index].lightened(.32),.94)
		for stripe in range(2 if palette_index==0 else 3):
			box(ornaments,tail.position+Vector3(.016,-th*.25+float(stripe)*th*.17,.046),Vector3(maxf(.13,r*.23),.041,.025),stripe_mat)
	if accessories.has(&"hat"):
		var brim_y := centre.y+h*0.93
		var brim: float = r*[.84,.72,.94,.82][palette_index]
		var hat_height: float = r*[.74,.53,.87,.67][palette_index]
		cylinder(ornaments,Vector3(centre.x,brim_y,centre.z),brim,0.09,hat_material)
		cylinder(ornaments,Vector3(centre.x,brim_y+hat_height*.5,centre.z),r*0.55,hat_height,hat_material,r*[.46,.51,.39,.50][palette_index])
		cylinder(ornaments,Vector3(centre.x,brim_y+r*0.15,centre.z),r*0.566,r*0.18,cloth)

func carrot_section(start: Vector3, end: Vector3, width: float, tapered: float) -> void:
	var section := cylinder(ornaments,(start+end)*.5,width,start.distance_to(end),carrot,tapered)
	section.basis = Basis(Quaternion(Vector3.UP,start.direction_to(end)))

func height() -> float:
	if balls.is_empty():
		return 0.0
	var last: Dictionary = balls[-1]
	return float(last.center.y)+float(last.radius*last.squash)

## Preview how the actual stack stands in a gust. This is a visual cue; the
## multiplayer judge remains authoritative and uses the serialized geometry.
func stability_factor() -> float:
	return 1.0-preload("res://scripts/round_judge.gd").wind_instability(snapshot())

## Serializable, host-independent geometry facts for local or future server scoring.
func snapshot() -> Dictionary:
	var pieces: Array[Dictionary] = []
	for row: Dictionary in balls:
		pieces.append({"radius":row.radius,"squash":row.squash,"offset":[row.offset.x,row.offset.y]})
	var ids: Array[String] = []
	for id in DECORATIONS:
		if accessories.has(id):
			ids.append(String(id))
	return {"balls":pieces,"decorations":ids,"palette":palette_index,"yaw":display_yaw,"height":height(),"arm_variants":arm_variants.duplicate()}

## Reconstruct the displayed sculpture from a validated local snapshot.
func showcase(build: Dictionary) -> void:
	reset()
	for row: Dictionary in build.balls:
		balls.append({"radius":float(row.radius),"squash":float(row.squash),"offset":Vector2(float(row.offset[0]),float(row.offset[1]))})
	for id in build.decorations:
		accessories[StringName(id)] = true
	var variants: Dictionary = build.get("arm_variants",{"left":0,"right":16})
	arm_variants = {"left":clampi(int(variants.get("left",0)),0,31),"right":clampi(int(variants.get("right",16)),0,31)}
	palette_index = clampi(int(build.palette),0,PALETTES.size()-1)
	cloth.albedo_color = PALETTES[palette_index]
	finished.rotation.y = float(build.yaw)
	rebuild_stack()
	loose.hide()
	changed.emit()
