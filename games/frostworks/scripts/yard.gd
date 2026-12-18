extends Node3D

const Builder = preload("res://scripts/snowman_builder.gd")
const Judge = preload("res://scripts/round_judge.gd")
const Finale = preload("res://scripts/ice_finale.gd")
const Network = preload("res://scripts/match_network.gd")
const Explorer = preload("res://scripts/explorer_actor.gd")
const TouchStick = preload("res://scripts/touch_stick.gd")
const StickChoice = preload("res://scripts/stick_choice.gd")
const Powder = preload("res://scripts/powder.gdshader")
const ROUND_SECONDS := 82.0
const ORNAMENT_SECONDS := 1.85
const DECOR_LABELS := ["Eyes", "Carrot nose", "Smile", "Buttons", "Left arm", "Right arm", "Scarf", "Hat", "Pipe", "Broom", "Pinecone"]
const SUPPLIES := {&"eyes":Vector3(-6.4,0,0),&"nose":Vector3(0,0,-6.4),&"mouth":Vector3(-6.4,0,0),&"buttons":Vector3(-6.4,0,0),&"left_arm":Vector3(6.4,0,0),&"right_arm":Vector3(6.4,0,0),&"scarf":Vector3(0,0,6.4),&"hat":Vector3(0,0,6.4),&"pipe":Vector3(-6.4,0,0),&"broom":Vector3(6.4,0,0),&"pinecone":Vector3(0,0,-6.4)}

var builder: Node3D
var finale: Node3D
var scenery := Node3D.new()
var camera := Camera3D.new()
var track: MultiMeshInstance3D
var cursor: MeshInstance3D
var round_time := ROUND_SECONDS
var started := false
var submitted := false
var inspecting := false
var pending_accessory: StringName = &""
var carried_accessory: StringName = &""
var collect_mode := false
var player := Node3D.new()
var explorer: Node3D
var accessory_left := 0.0
var highlight := 0.0
var trail_cursor := 0
var trail_count := 0
var stamp_distance := 0.0
var camera_focus := Vector3(0,0.9,1.5)
var camera_yaw := 0.42
var camera_distance := 14.0
var result: Dictionary = {}

var hud := CanvasLayer.new()
var layout := Control.new()
var timer_label: Label
var round_label: Label
var title_box: PanelContainer
var clock_box: PanelContainer
var task_label: Label
var progress_label: Label
var mass_label: Label
var grow_bar: ProgressBar
var context_label: Label
var accessory_buttons: Array[Button] = []
var palette_button: Button
var primary_button: Button
var inspect_button: Button
var result_panel: PanelContainer
var result_title: Label
var score_lines: Label
var result_notes: Label
var verdict_label: Label
var decor_panel: PanelContainer
var controls_panel: PanelContainer
var result_button: Button
var result_heading := ""
var network: Node
var online_mode := false
var lobby_panel: PanelContainer
var lobby_status: Label
var name_input: LineEdit
var address_input: LineEdit
var avatar_button: Button
var practice_look := 0
var subtitle: Label
var multiplayer_button: Button
var host_transport: OptionButton
var host_quick: Button
var host_large: Button
var lobby_controls: Array[Control] = []
var touch_mode := false
var touch_override := false
var touch_toggle: Button
var touch_stick: Control
var touch_status_panel: PanelContainer
var touch_status: Label
var touch_mass: Label
var touch_context_panel: PanelContainer
var touch_context: Label
var touch_main_panel: PanelContainer
var touch_selector: PanelContainer
var touch_selector_open := false
var touch_stack: Button
var touch_gather: Button
var touch_supplies: Button
var touch_inspect: Button
var touch_style: Button
var touch_ornaments: Array[Button] = []
var touch_actions: Dictionary = {}
var touch_last_press: Dictionary = {}
var owned_action_fingers: Dictionary = {}
var orbit_finger := -1
var stick_picker: PanelContainer
var stick_choices: Array[Button] = []
var stick_picker_title: Label
var stick_page := 0
var stick_arm: StringName = &""
var carried_stick_variant := -1
var best_show_name := ""
var best_show_reason := ""
var wind_clock := 0.0
var gust_strength := 0.0

func _ready() -> void:
	setup_light()
	add_child(scenery)
	create_landscape()
	builder = Builder.new()
	add_child(builder)
	add_child(player)
	create_player()
	player.position = builder.rolling_position+Vector3(-.55,0,0.65)
	create_supplies()
	finale = Finale.new()
	add_child(finale)
	finale.hide()
	finale.reveal.connect(on_reveal)
	finale.complete.connect(on_finale_complete)
	network = Network.new()
	network.name = "MatchNetwork"
	add_child(network)
	network.lobby_changed.connect(on_lobby_changed)
	network.match_started.connect(on_match_started)
	network.countdown_changed.connect(on_countdown)
	network.results_ready.connect(on_network_results)
	network.network_error.connect(on_network_error)
	network.match_aborted.connect(on_network_abort)
	add_child(camera)
	camera.fov = 56.0
	camera.current = true
	update_camera(1.0)
	create_ui()
	create_touch_ui()
	create_stick_picker()
	get_viewport().size_changed.connect(adapt_layout)
	adapt_layout()
	builder.changed.connect(mark_dirty)
	builder.ball_stacked.connect(on_stacked)
	refresh_ui()

func setup_light() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var atmosphere := ProceduralSkyMaterial.new()
	atmosphere.sky_top_color = Color("46667e")
	atmosphere.sky_horizon_color = Color("e2e3dd")
	atmosphere.ground_bottom_color = Color("829faf")
	atmosphere.ground_horizon_color = Color("d7e2e5")
	sky.sky_material = atmosphere
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c5d7eb")
	env.ambient_light_energy = 0.56
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.90
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	add_child(sun)
	sun.rotation_degrees = Vector3(-48,-29,0)

func create_landscape() -> void:
	var ground := PlaneMesh.new()
	ground.size = Vector2(140,140)
	var white := ShaderMaterial.new()
	white.shader = Powder
	white.set_shader_parameter("tint",Color("bccdd6"))
	mesh_at(scenery,ground,white,Vector3(0,-0.025,0))
	var ring := TorusMesh.new()
	ring.inner_radius = 2.56
	ring.outer_radius = 2.7
	ring.rings = 80
	ring.ring_segments = 8
	var halo := Builder.material(Color("668f9f"),0.78)
	cursor = mesh_at(scenery,ring,halo,Vector3(0,0.025,0))
	cursor.scale.y = 0.18
	var small_ring := TorusMesh.new()
	small_ring.inner_radius = 0.14
	small_ring.outer_radius = 0.185
	small_ring.rings = 40
	var target := mesh_at(scenery,small_ring,halo,Vector3(0,0.017,0))
	target.scale.y = 0.18
	var stripe := BoxMesh.new()
	stripe.size = Vector3(0.05,0.024,0.45)
	for angle in [0.0,PI*0.5,PI,PI*1.5]:
		var mark := mesh_at(scenery,stripe,halo,Vector3(sin(angle)*2.35,0.012,cos(angle)*2.35))
		mark.rotation.y = angle
	var rng := RandomNumberGenerator.new()
	rng.seed = 29144
	# Instanced trees produce a layered, snow-laden boreal edge.
	var trees: Array[Transform3D] = []
	for i in range(92):
		var angle := i*TAU/92.0+rng.randf_range(-0.04,0.04)
		var distance := rng.randf_range(17.5,29.0)
		var at := Vector3(cos(angle)*distance,0,sin(angle)*distance)
		var ht := rng.randf_range(0.72,1.35)
		trees.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(ht,ht,ht)),at))
	var snowy_tree := ShaderMaterial.new()
	snowy_tree.shader = load("res://scripts/frontier_winter.gdshader")
	var mobile_lod := OS.has_feature("web") or (DisplayServer.get_name()!="headless" and DisplayServer.window_get_size().y<540)
	for type in range(2):
		var species := "evergreen" if type==0 else "pine"
		var resource: PackedScene = load("res://assets/%s%d.glb" % [species,1 if mobile_lod else 0])
		var imported := resource.instantiate()
		var surface: Mesh = imported.find_children("*","MeshInstance3D")[0].mesh
		var bounds := surface.get_aabb()
		var adjusted: Array[Transform3D] = []
		var size := 6.0/bounds.size.y
		for index in range(type,trees.size(),2):
			var pose := trees[index]
			pose.basis = pose.basis.scaled(Vector3.ONE*size)
			pose.origin.y -= bounds.position.y*pose.basis.y.length()
			adjusted.append(pose)
		make_tree_layer(surface,snowy_tree,adjusted,Vector3.ZERO)
		imported.free()
	var bank_mesh := SphereMesh.new()
	bank_mesh.radius = 1.0
	bank_mesh.height = 2.0
	bank_mesh.radial_segments = 24
	bank_mesh.rings = 12
	for i in range(15):
		var angle := TAU*float(i)/15.0
		var hill := mesh_at(scenery,bank_mesh,white,Vector3(cos(angle)*22.0,-1.2,sin(angle)*22.0))
		hill.scale = Vector3(rng.randf_range(3.0,6.0),rng.randf_range(1.4,3.0),rng.randf_range(3.0,5.0))
	var pole_material := Builder.material(Color("77594b"))
	var flag_material := Builder.material(Color("a92e39"))
	var pole := CylinderMesh.new()
	pole.top_radius = .035
	pole.bottom_radius = .047
	pole.height = 1.9
	var flag := BoxMesh.new()
	flag.size = Vector3(.44,.26,.045)
	for at: Vector3 in [Vector3(-11.4,0,-11.4),Vector3(-11.4,0,11.4),Vector3(11.4,0,-11.4),Vector3(11.4,0,11.4)]:
		mesh_at(scenery,pole,pole_material,at+Vector3.UP*.95)
		mesh_at(scenery,flag,flag_material,at+Vector3(.22,1.73,0))
	var trail_mesh := PlaneMesh.new()
	trail_mesh.size = Vector2.ONE
	track = MultiMeshInstance3D.new()
	track.multimesh = MultiMesh.new()
	track.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	track.multimesh.mesh = trail_mesh
	track.multimesh.instance_count = 640
	track.multimesh.visible_instance_count = 0
	var track_mat := ShaderMaterial.new()
	track_mat.shader = load("res://scripts/track.gdshader")
	track.material_override = track_mat
	scenery.add_child(track)

func create_player() -> void:
	explorer = Explorer.new()
	player.add_child(explorer)

func create_supplies() -> void:
	var wood := Builder.material(Color("a78869"),.92)
	wood.albedo_texture = load("res://assets/yard_wood_albedo.jpg")
	wood.normal_enabled = true
	wood.normal_texture = load("res://assets/yard_wood_normal.jpg")
	wood.normal_scale = .55
	wood.roughness_texture = load("res://assets/yard_wood_rough.jpg")
	var rail := Builder.material(Color("4b4140"),.8)
	var metal := Builder.material(Color("8a9aa0"),.55)
	var coal := Builder.material(Color("273032"),.88)
	var carrot := Builder.material(Color("d87932"),.83)
	var pinecone := Builder.material(Color("674430"),.96)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1735
	for index in range(4):
		var at: Vector3 = [SUPPLIES[&"eyes"],SUPPLIES[&"nose"],SUPPLIES[&"left_arm"],SUPPLIES[&"scarf"]][index]
		var station := Node3D.new()
		scenery.add_child(station)
		station.position = at
		station.rotation.y = atan2(-at.x,-at.z)
		var table: Node3D = preload("res://assets/supply_table.glb").instantiate()
		station.add_child(table)
		if index in [0,2]:
			var spare: Node3D = preload("res://assets/supply_barrel.glb").instantiate()
			station.add_child(spare)
			spare.position = Vector3(1.55,0,-.14)
		if index==0:
			for side in [-.52,.52]:
				var bucket: MeshInstance3D = builder.cylinder(station,Vector3(side,1.04,0),.28,.48,metal,.38)
				bucket.mesh.cap_top = false
				builder.cylinder(station,Vector3(side,1.26,0),.38,.042,rail,.38)
				builder.cylinder(station,Vector3(side,.85,0),.30,.04,rail,.30)
				for i in range(11):
					var p := Vector3(side+rng.randf_range(-.24,.24),1.28,rng.randf_range(-.19,.19))
					builder.ellipsoid(station,p,Vector3(.15,.09,.13),coal)
			var pipe: MeshInstance3D = builder.cylinder(station,Vector3(0,.94,.28),.075,.20,pinecone,.08)
			pipe.rotation.z = -.35
		elif index==1:
			for side in [-.52,.52]:
				builder.box(station,Vector3(side,.86,0),Vector3(.98,.10,.76),wood)
				for facing in [-1.0,1.0]:
					for layer in range(2):
						builder.box(station,Vector3(side,.97+layer*.13,facing*.35),Vector3(.98,.10,.075),wood)
						builder.box(station,Vector3(side+facing*.45,.97+layer*.13,0),Vector3(.075,.10,.69),wood)
					for facing_z in [-1.0,1.0]:
						builder.box(station,Vector3(side+facing*.45,1.04,facing_z*.35),Vector3(.1,.32,.1),wood)
			create_carrot_pile(station,carrot,rng)
			for i in range(13):
				builder.ellipsoid(station,Vector3(.52+rng.randf_range(-.34,.34),1.17,rng.randf_range(-.25,.25)),Vector3(.13,.22,.14),pinecone)
		elif index==2:
			var barrel: MeshInstance3D = builder.cylinder(station,Vector3(0,1.04,0),.40,.55,wood,.43)
			barrel.mesh.cap_top = false
			for h in [.85,1.22]:
				builder.cylinder(station,Vector3(0,h,0),.445,.045,rail,.445)
			create_stick_supply(station,wood,rng)
			builder.cylinder(station,Vector3(-.74,1.53,.17),.047,1.48,wood)
			builder.cylinder(station,Vector3(-.74,1.04,.17),.17,.37,pinecone,.11)
		else:
			for i in range(4):
				var accent := Builder.material(Builder.PALETTES[i],.94)
				var x := (float(i)-1.5)*.47
				builder.cylinder(station,Vector3(x,.92,0.15),.24,.065,coal)
				builder.cylinder(station,Vector3(x,1.10,.15),.15,.31,coal,.14)
				builder.box(station,Vector3(x,.99,.27),Vector3(.31,.09,.065),accent)
				builder.box(station,Vector3(x,1.26,-.30),Vector3(.29,.65,.075),accent)
		var label := Label3D.new()
		station.add_child(label)
		label.text = ["COAL & BUTTONS","CARROTS & PINECONES","BRANCHES & BROOMS","SCARVES & HATS"][index]
		label.position = Vector3(0,2.1,0)
		label.font_size = 42
		label.pixel_size = .008
		label.outline_size = 12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func create_carrot_pile(station: Node3D, finish: Material, rng: RandomNumberGenerator) -> void:
	# A plentiful heap of differently shaped carrots uses only four draw groups.
	# Picking up still transfers just one selected decoration to the carry slot.
	for variant in range(4):
		var vegetable := CylinderMesh.new()
		vegetable.bottom_radius = [.051,.071,.043,.057][variant]
		vegetable.top_radius = .008
		vegetable.height = [.34,.22,.48,.38][variant]
		vegetable.radial_segments = 11
		var pile := MultiMeshInstance3D.new()
		pile.multimesh = MultiMesh.new()
		pile.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		pile.multimesh.mesh = vegetable
		pile.multimesh.instance_count = 24
		pile.material_override = finish
		for index in range(24):
			var x := rng.randf_range(-.34,.34)
			var z := rng.randf_range(-.24,.24)
			var heap_height := 1.12+maxf(0.0,.24-(absf(x)*.42+absf(z)*.45))
			var at := Vector3(-.52+x,heap_height+rng.randf_range(-.075,.12),z)
			var twist := Basis.from_euler(Vector3(rng.randf_range(1.07,1.9),rng.randf()*TAU,rng.randf_range(-.62,.62)))
			pile.multimesh.set_instance_transform(index,Transform3D(twist,at))
		station.add_child(pile)

func create_stick_supply(station: Node3D, finish: Material, rng: RandomNumberGenerator) -> void:
	var segments: Array[Transform3D] = []
	for variant in range(32):
		var at := Vector3(rng.randf_range(-.28,.28),.96,rng.randf_range(-.25,.25))
		var attitude := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.BACK,PI*.5+rng.randf_range(-.19,.19))
		for branch: Dictionary in Builder.stick_profile(variant):
			var a: Vector3 = attitude*branch.start+at
			var b: Vector3 = attitude*branch.end+at
			var width: float = branch.width*2.0
			var rotation := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
			segments.append(Transform3D(rotation.scaled(Vector3(width,a.distance_to(b),width)),(a+b)*.5))
	var bark_mesh := CylinderMesh.new()
	bark_mesh.bottom_radius = .5
	bark_mesh.top_radius = .33
	bark_mesh.height = 1.0
	bark_mesh.radial_segments = 9
	var pile := MultiMeshInstance3D.new()
	pile.multimesh = MultiMesh.new()
	pile.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	pile.multimesh.mesh = bark_mesh
	pile.multimesh.instance_count = segments.size()
	pile.material_override = finish
	for i in range(segments.size()):
		pile.multimesh.set_instance_transform(i,segments[i])
	station.add_child(pile)

func mesh_at(parent: Node3D, mesh: Mesh, finish: Material, at: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = finish
	parent.add_child(item)
	item.position = at
	return item

func make_tree_layer(mesh: Mesh, finish: Material, trees: Array[Transform3D], offset: Vector3) -> void:
	var group := MultiMeshInstance3D.new()
	group.multimesh = MultiMesh.new()
	group.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	group.multimesh.mesh = mesh
	group.multimesh.instance_count = trees.size()
	group.material_override = finish
	for i in range(trees.size()):
		var pose := trees[i]
		pose.origin += pose.basis*offset
		group.multimesh.set_instance_transform(i,pose)
	scenery.add_child(group)

func make_panel(parent: Node, rect: Rect2, tint := Color("223842ef")) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = Color("91acb6")
	style.set_border_width_all(1)
	style.set_corner_radius_all(11)
	style.content_margin_left = 15.0
	style.content_margin_right = 15.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	return panel

func text_line(parent: Node, value: String, size: int, color := Color("ecf4f4")) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func button(parent: Node, value: String, callback: Callable) -> Button:
	var out := Button.new()
	out.text = value
	out.custom_minimum_size.y = 39.0
	out.focus_mode = Control.FOCUS_NONE
	out.add_theme_font_size_override("font_size",15)
	parent.add_child(out)
	out.pressed.connect(callback)
	return out

func create_ui() -> void:
	add_child(hud)
	hud.add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box = make_panel(layout,Rect2(22,20,330,87))
	var title_col := VBoxContainer.new()
	title_box.add_child(title_col)
	text_line(title_col,"FROSTWORKS",28,Color("e9c97d"))
	subtitle = text_line(title_col,"SNOWMAN CHALLENGE  /  PRACTICE",13)
	clock_box = make_panel(layout,Rect2(553,20,175,86))
	var clock_col := VBoxContainer.new()
	clock_box.add_child(clock_col)
	round_label = text_line(clock_col,"READY TO ROLL",13,Color("a9cbd7"))
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label = text_line(clock_col,"1:22",38)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	decor_panel = make_panel(layout,Rect2(958,20,300,560))
	var side := VBoxContainer.new()
	decor_panel.add_child(side)
	text_line(side,"BUILD & FINISH",20,Color("e9c97d"))
	task_label = text_line(side,"BASE   /   0 OF 3",17)
	progress_label = text_line(side,"Diameter 0.56m",14,Color("a9cbd7"))
	mass_label = text_line(side,"",15,Color("e9c97d"))
	grow_bar = ProgressBar.new()
	grow_bar.min_value = Builder.MIN_RADIUS
	grow_bar.max_value = Builder.MAX_RADIUS
	grow_bar.show_percentage = false
	grow_bar.custom_minimum_size.y = 13
	side.add_child(grow_bar)
	var separator := HSeparator.new()
	side.add_child(separator)
	text_line(side,"DECORATIONS  /  1.85 SEC EACH",12,Color("a9cbd7"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",5)
	side.add_child(grid)
	for i in range(Builder.DECORATIONS.size()):
		var id: StringName = Builder.DECORATIONS[i]
		var control := button(grid,"%s  %s" % [decor_key(i),DECOR_LABELS[i]],func(): request_accessory(id))
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		accessory_buttons.append(control)
	palette_button = button(side,"C  Style family",cycle_palette)
	primary_button = button(side,"SPACE  Stack snowball",stack_ball)
	inspect_button = button(side,"F  Inspect sculpture",toggle_inspect)
	button(side,"ENTER   Finish / reveal score",submit)
	controls_panel = make_panel(layout,Rect2(22,578,900,120),Color("223842e8"))
	var bottom := VBoxContainer.new()
	controls_panel.add_child(bottom)
	context_label = text_line(bottom,"Roll toward the blue ring to stack each ball",20,Color("e9c97d"))
	text_line(bottom,"WASD / arrows  Move    •    Q/E  Shape    •    SPACE  Stack / place    •    TAB  Gather supplies",15)
	text_line(bottom,"1–9, 0, -  Pick up at station    •    F  Inspect    •    C  Color    •    ENTER  Submit",15)
	result_panel = make_panel(layout,Rect2(22,126,360,420),Color("223842ef"))
	var results := VBoxContainer.new()
	result_panel.add_child(results)
	result_title = text_line(results,"PRACTICE RESULT",28,Color("e9c97d"))
	score_lines = text_line(results,"",18)
	result_notes = text_line(results,"",15,Color("c8dddd"))
	result_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_button = button(results,"R  Play another round",reset_round)
	result_panel.hide()
	verdict_label = text_line(layout,"",25,Color("e9c97d"))
	verdict_label.position = Vector2(0,25)
	verdict_label.size.x = 1280.0
	verdict_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	verdict_label.add_theme_color_override("font_outline_color",Color("263846"))
	verdict_label.add_theme_constant_override("outline_size",8)
	avatar_button = button(layout,"B  Builder 01/12",cycle_builder)
	multiplayer_button = button(layout,"MULTIPLAYER",open_lobby)
	multiplayer_button.position = Vector2(22,114)
	multiplayer_button.custom_minimum_size.x = 155
	lobby_panel = make_panel(layout,Rect2(388,134,504,465),Color("20353ff8"))
	var lobby := VBoxContainer.new()
	lobby.add_theme_constant_override("separation",9)
	lobby_panel.add_child(lobby)
	text_line(lobby,"HUMAN COMPETITION",24,Color("e9c97d"))
	text_line(lobby,"The countdown starts when the lobby fills.",15)
	name_input = LineEdit.new()
	name_input.placeholder_text = "Display name"
	name_input.text = "Player"
	lobby.add_child(name_input)
	host_transport = OptionButton.new()
	host_transport.add_item("Desktop LAN  /  ENet UDP")
	host_transport.add_item("Browser + desktop  /  WebSocket TCP")
	host_transport.focus_mode = Control.FOCUS_NONE
	lobby.add_child(host_transport)
	host_quick = button(lobby,"HOST QUICK MATCH  /  4 HUMANS",func(): host_lobby(4))
	host_large = button(lobby,"HOST LARGE MATCH  /  12 HUMANS",func(): host_lobby(12))
	address_input = LineEdit.new()
	address_input.placeholder_text = "IP address or ws://HOST:24571"
	address_input.text = "ws://127.0.0.1:24571" if OS.has_feature("web") else "127.0.0.1"
	lobby.add_child(address_input)
	var join_button := button(lobby,"JOIN HOST",join_lobby)
	lobby_status = text_line(lobby,"Waiting for a host or direct connection.",15,Color("b8d8e4"))
	lobby_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back_button := button(lobby,"BACK TO PRACTICE",close_lobby)
	lobby_controls.assign([name_input,host_transport,host_quick,host_large,address_input,join_button,back_button])
	if OS.has_feature("web"):
		host_transport.hide()
		host_quick.hide()
		host_large.hide()
		lobby_status.text = "Join a reachable desktop WebSocket host. Browser hosting is unavailable."
	lobby_panel.hide()

func touch_button(parent: Node, value: String, callback: Callable) -> Button:
	var control := Button.new()
	control.text = value
	control.custom_minimum_size = Vector2(146,82)
	control.focus_mode = Control.FOCUS_NONE
	control.add_theme_font_size_override("font_size",22)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(control)
	touch_actions[control] = callback
	control.pressed.connect(func(): dispatch_touch_action(control))
	return control

func dispatch_touch_action(control: Button) -> void:
	if control.disabled or not control.is_visible_in_tree():
		return
	var now := Time.get_ticks_msec()
	# A browser can emit a synthetic mouse click after the real touch event.
	if now-int(touch_last_press.get(control,-999))<95:
		return
	touch_last_press[control] = now
	touch_actions[control].call()

func create_touch_ui() -> void:
	touch_toggle = button(layout,"TOUCH",func(): set_touch_mode(not touch_mode))
	touch_toggle.custom_minimum_size.x = 110
	touch_stick = TouchStick.new()
	layout.add_child(touch_stick)
	touch_stick.size = Vector2(220,220)
	touch_status_panel = make_panel(layout,Rect2(20,20,430,102))
	var status_col := VBoxContainer.new()
	touch_status_panel.add_child(status_col)
	text_line(status_col,"FROSTWORKS",23,Color("e9c97d"))
	touch_status = text_line(status_col,"BASE  /  0 OF 3",21)
	touch_mass = text_line(status_col,"",21,Color("e9c97d"))
	touch_context_panel = make_panel(layout,Rect2(250,596,540,100))
	touch_context = text_line(touch_context_panel,"Roll to the blue ring to stack.",21,Color("e9c97d"))
	touch_context.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	touch_main_panel = make_panel(layout,Rect2(776,446,486,255),Color("20353fe8"))
	var actions := GridContainer.new()
	actions.columns = 3
	actions.add_theme_constant_override("h_separation",8)
	actions.add_theme_constant_override("v_separation",8)
	touch_main_panel.add_child(actions)
	touch_button(actions,"Flatter",func(): touch_shape(-.12))
	touch_button(actions,"Taller",func(): touch_shape(.12))
	touch_button(actions,"Orbit",func(): camera_yaw += PI*.25)
	touch_gather = touch_button(actions,"Gather",toggle_collect)
	touch_supplies = touch_button(actions,"Supplies",show_touch_selector)
	touch_inspect = touch_button(actions,"Inspect",toggle_inspect)
	touch_stack = touch_button(actions,"STACK",stack_ball)
	touch_style = touch_button(actions,"Style",cycle_palette)
	touch_button(actions,"Finish",submit)
	touch_selector = make_panel(layout,Rect2(778,108,482,334),Color("20353ff8"))
	var supply_col := VBoxContainer.new()
	touch_selector.add_child(supply_col)
	var title_row := HBoxContainer.new()
	supply_col.add_child(title_row)
	var title := text_line(title_row,"SUPPLIES  /  Choose near table",22,Color("e9c97d"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := touch_button(title_row,"Close",hide_touch_selector)
	close.custom_minimum_size = Vector2(95,74)
	var supplies := GridContainer.new()
	supplies.columns = 3
	supplies.add_theme_constant_override("h_separation",6)
	supplies.add_theme_constant_override("v_separation",6)
	supply_col.add_child(supplies)
	for i in range(Builder.DECORATIONS.size()):
		var id: StringName = Builder.DECORATIONS[i]
		var option := touch_button(supplies,DECOR_LABELS[i],func():
			request_accessory(id)
			if carried_accessory==id: hide_touch_selector()
		)
		option.custom_minimum_size.y = 78
		touch_ornaments.append(option)
	touch_selector.hide()

func touch_shape(amount: float) -> void:
	if not submitted and pending_accessory==&"":
		start_round()
		builder.shape(amount)

func show_touch_selector() -> void:
	if not submitted and builder.balls.size()>=2:
		touch_selector_open = true
		update_touch_visibility()

func hide_touch_selector() -> void:
	touch_selector_open = false
	update_touch_visibility()

func create_stick_picker() -> void:
	stick_picker = make_panel(layout,Rect2(244,145,792,422),Color("20353ff8"))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",9)
	stick_picker.add_child(content)
	stick_picker_title = text_line(content,"HAND SELECT A BRANCH",24,Color("e9c97d"))
	var options := GridContainer.new()
	options.columns = 4
	options.add_theme_constant_override("h_separation",9)
	options.add_theme_constant_override("v_separation",8)
	content.add_child(options)
	for i in range(8):
		var choice: Button = StickChoice.new()
		choice.custom_minimum_size = Vector2(176,118)
		choice.focus_mode = Control.FOCUS_NONE
		options.add_child(choice)
		touch_actions[choice] = func(): choose_stick(choice.variant)
		choice.pressed.connect(func(): dispatch_touch_action(choice))
		stick_choices.append(choice)
	var nav := HBoxContainer.new()
	content.add_child(nav)
	touch_button(nav,"Previous",func(): change_stick_page(-1))
	touch_button(nav,"Next",func(): change_stick_page(1))
	var filler := Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(filler)
	touch_button(nav,"Back",close_stick_picker)
	stick_picker.hide()

func open_stick_picker(id: StringName) -> void:
	stick_arm = id
	stick_page = 0
	touch_selector_open = false
	stick_picker.show()
	refresh_stick_picker()
	update_touch_visibility()

func change_stick_page(amount: int) -> void:
	stick_page = posmod(stick_page+amount,4)
	refresh_stick_picker()

func refresh_stick_picker() -> void:
	var is_left := stick_arm==&"left_arm"
	var other := int(builder.arm_variants.right if is_left else builder.arm_variants.left)
	var other_id: StringName = &"right_arm" if is_left else &"left_arm"
	stick_picker_title.text = "CHOOSE %s ARM  /  %d–%d of 32" % ["LEFT" if is_left else "RIGHT",stick_page*8+1,stick_page*8+8]
	for i in range(stick_choices.size()):
		var choice: Button = stick_choices[i]
		var variant := stick_page*8+i
		choice.set_variant(variant)
		choice.disabled = builder.accessories.has(other_id) and variant==other

func choose_stick(variant: int) -> void:
	if not stick_picker.visible or stick_arm==&"" or carried_accessory!=&"" or submitted or player.position.distance_to(SUPPLIES[stick_arm])>2.15:
		return
	var is_left := stick_arm==&"left_arm"
	var other := int(builder.arm_variants.right if is_left else builder.arm_variants.left)
	var other_id: StringName = &"right_arm" if is_left else &"left_arm"
	if builder.accessories.has(other_id) and variant==other:
		return
	carried_accessory = stick_arm
	carried_stick_variant = variant
	close_stick_picker()

func close_stick_picker() -> void:
	stick_picker.hide()
	stick_arm = &""
	update_touch_visibility()

func set_touch_mode(enabled: bool) -> void:
	touch_override = true
	touch_mode = enabled
	adapt_layout()

func cycle_builder() -> void:
	if online_mode or submitted or lobby_panel.visible:
		return
	practice_look = (practice_look+1)%Explorer.APPEARANCES.size()
	explorer.set_appearance(practice_look)
	avatar_button.text = "B  Builder %02d/12" % (practice_look+1)

func adapt_layout() -> void:
	var screen := get_viewport().get_visible_rect().size
	if not touch_override and DisplayServer.get_name()!="headless":
		var device_size := DisplayServer.window_get_size()
		touch_mode = DisplayServer.is_touchscreen_available() or device_size.y<540
	if touch_mode:
		touch_toggle.text = "KEYBOARD"
	else:
		touch_toggle.text = "TOUCH"
	clock_box.position = Vector2((screen.x-175)*.5,20)
	decor_panel.position = Vector2(screen.x-322,20)
	controls_panel.position = Vector2(22,screen.y-142)
	controls_panel.size.x = minf(900.0,screen.x-44)
	verdict_label.size.x = screen.x
	touch_toggle.position = Vector2(screen.x-127,20 if touch_mode else screen.y-66)
	multiplayer_button.position = Vector2(screen.x-320,20) if touch_mode else Vector2(22,114)
	multiplayer_button.custom_minimum_size = Vector2(178 if touch_mode else 155,68 if touch_mode else 39)
	touch_toggle.custom_minimum_size.y = 68 if touch_mode else 39
	avatar_button.position = Vector2(screen.x-320,99) if touch_mode else Vector2(189,114)
	avatar_button.custom_minimum_size = Vector2(178,64 if touch_mode else 39)
	touch_stick.position = Vector2(18,screen.y-238)
	touch_status_panel.position = Vector2(20,20)
	touch_context_panel.position = Vector2(250,screen.y-120)
	touch_context_panel.size.x = maxf(280.0,screen.x-760)
	touch_main_panel.position = Vector2(screen.x-504,screen.y-302)
	touch_selector.position = Vector2(screen.x-504,105)
	if is_instance_valid(stick_picker):
		stick_picker.position = (screen-stick_picker.size)*.5
	var lobby_width := 750.0 if touch_mode else 540.0
	var lobby_height := 645.0 if touch_mode else 530.0
	lobby_panel.size = Vector2(lobby_width,lobby_height)
	lobby_panel.position = (screen-lobby_panel.size)*.5
	for control in lobby_controls:
		control.custom_minimum_size.y = 58 if touch_mode else 39
		control.add_theme_font_size_override("font_size",22 if touch_mode else 16)
	result_button.custom_minimum_size.y = 70 if touch_mode else 39
	result_panel.position = Vector2(22,115 if touch_mode else 126)
	if touch_mode:
		result_panel.size.x = 410
	else:
		result_panel.size.x = 360
	update_touch_visibility()

func update_touch_visibility() -> void:
	if not is_instance_valid(touch_stick):
		return
	var playing := not submitted and not lobby_panel.visible
	var picking := is_instance_valid(stick_picker) and stick_picker.visible
	title_box.visible = playing and not touch_mode and not picking
	decor_panel.visible = playing and not touch_mode and not picking
	controls_panel.visible = playing and not touch_mode and not picking
	touch_toggle.visible = playing and not picking
	avatar_button.visible = playing and not online_mode and not picking and not touch_selector_open and (not touch_mode or not started)
	multiplayer_button.visible = playing and not online_mode and not picking
	touch_status_panel.visible = playing and touch_mode and not picking
	touch_main_panel.visible = playing and touch_mode and not touch_selector_open and not picking
	touch_context_panel.visible = playing and touch_mode and not picking
	touch_stick.visible = playing and touch_mode and not picking
	touch_selector.visible = playing and touch_mode and touch_selector_open and not picking
	if not playing or not touch_mode or picking:
		touch_stick.reset()
		owned_action_fingers.clear()
		orbit_finger = -1

func open_lobby() -> void:
	if not online_mode and not submitted:
		lobby_panel.show()
		update_touch_visibility()

func host_lobby(capacity: int) -> void:
	if OS.has_feature("web"):
		lobby_status.text = "Browser players can join a desktop WebSocket host."
		return
	var transport := "websocket" if host_transport.selected==1 else "enet"
	var error: Error = network.host_match(capacity,name_input.text,24571,ROUND_SECONDS,transport)
	if error==OK:
		lobby_status.text = "Waiting for %d human players (%s 24571)." % [capacity,"TCP" if transport=="websocket" else "UDP"]

func join_lobby() -> void:
	var error: Error = network.join_match(address_input.text,name_input.text)
	if error==OK:
		lobby_status.text = "Connecting…"

func close_lobby() -> void:
	network.leave_match()
	lobby_panel.hide()
	lobby_status.text = "Waiting for a host or direct connection."
	update_touch_visibility()

func on_lobby_changed(players: Array, capacity: int) -> void:
	if capacity>0:
		var names: Array[String] = []
		for row: Dictionary in players:
			names.append(String(row.name))
		lobby_status.text = "%d / %d humans  •  %s" % [players.size(),capacity,", ".join(names)]

func on_match_started(duration: float) -> void:
	reset_build()
	online_mode = true
	var player_ids: Array[int] = []
	for row: Dictionary in network.get_players():
		player_ids.append(int(row.id))
	player_ids.sort()
	if explorer.has_method("set_appearance"):
		explorer.set_appearance(maxi(0,player_ids.find(network.get_player_id())))
	started = true
	round_time = duration
	lobby_panel.hide()
	multiplayer_button.hide()
	context_label.text = "Match started! Build while the host clock counts down."
	update_touch_visibility()

func on_countdown(seconds_left: float) -> void:
	if online_mode:
		round_time = seconds_left
		if seconds_left<=0.0 and not submitted:
			submit()

func on_network_error(message: String) -> void:
	if lobby_panel.visible:
		lobby_status.text = message
	else:
		verdict_label.text = message

func on_network_abort(message: String) -> void:
	reset_round()
	lobby_panel.show()
	lobby_status.text = message
	update_touch_visibility()

func on_network_results(rows: Array) -> void:
	var report: Array[Dictionary] = []
	for row: Dictionary in rows:
		var entry := {"rank":int(row.rank),"name":String(row.name),"total":int(row.score),"scores":row.judge.scores,"feedback":String(row.judge.get("feedback","")),"source":String(row.judge.get("source","Offline rubric"))}
		if not String(row.get("award","")).is_empty():
			entry.award = String(row.award)
			entry.award_reason = String(row.get("award_reason",""))
			best_show_name = String(row.name)
			best_show_reason = String(entry.award_reason)
		report.append(entry)
	var payload := {"schema_version":1,"contestants":report}
	if not best_show_name.is_empty():
		payload.best_in_show = {"name":best_show_name,"feedback":best_show_reason}
	var output := FileAccess.open("user://last_match_results.json",FileAccess.WRITE)
	if output != null:
		output.store_string(JSON.stringify(payload,"\t"))
	var id: int = network.get_player_id()
	for row: Dictionary in rows:
		if int(row.id)==id:
			result = row.judge
			result_heading = "RANK %d  •  %d / 100" % [row.rank,row.score]
			break
	verdict_label.text = "RANK REVEAL"
	show_finale()
	var ids := rows.map(func(row): return int(row.id))
	ids.sort()
	var cast := rows.duplicate(true)
	for row in cast:
		row.appearance = ids.find(int(row.id))
	finale.begin_contest(cast)

func mark_dirty() -> void:
	if is_instance_valid(timer_label):
		refresh_ui()

func start_round() -> void:
	if not submitted:
		started = true

func stack_ball() -> void:
	if submitted or pending_accessory!=&"":
		return
	start_round()
	if collect_mode:
		if carried_accessory!=&"" and player.position.length()<=Builder.PLACEMENT_REACH:
			pending_accessory = carried_accessory
			accessory_left = ORNAMENT_SECONDS
		refresh_ui()
		return
	if builder.stack():
		inspect_button.disabled = false
	else:
		highlight = 1.3
		if builder.balls.size()<3:
			context_label.text = "Roll into the blue circle before stacking"
	refresh_ui()

func on_stacked(_count: int) -> void:
	stamp_distance = 0.0
	if builder.balls.size()==Builder.MAX_BALLS:
		collect_mode = true
		player.position = Vector3(1.8,0,1.7)
	else:
		player.position = builder.rolling_position+Vector3(-.55,0,0.65)
	refresh_ui()

func request_accessory(id: StringName) -> void:
	if submitted or pending_accessory!=&"" or builder.balls.size()<builder.needs_balls(id):
		return
	start_round()
	collect_mode = true
	inspecting = false
	if carried_accessory==&"" and player.position.distance_to(SUPPLIES[id])<=2.15:
		if id in [&"left_arm",&"right_arm"]:
			open_stick_picker(id)
		else:
			carried_accessory = id
	else:
		context_label.text = "Go to the %s supply station and press %s" % [station_name(id),decor_key(Builder.DECORATIONS.find(id))]
		highlight = 2.5
	refresh_ui()

func station_name(id: StringName) -> String:
	var at: Vector3 = SUPPLIES[id]
	if at.x<0: return "coal and button"
	if at.x>0: return "branch and broom"
	if at.z<0: return "carrot and pinecone"
	return "scarf and hat"

func decor_key(i: int) -> String:
	return str(i+1) if i<9 else ("0" if i==9 else "-")

func toggle_collect() -> void:
	if submitted or pending_accessory!=&"" or builder.balls.size()<2 or not builder.loose.visible:
		return
	if carried_accessory==&"":
		collect_mode = not collect_mode
		inspecting = false
		if not collect_mode:
			player.position = builder.rolling_position+Vector3(-.55,0,0.65)

func cycle_palette() -> void:
	if not submitted:
		builder.cycle_palette()

func toggle_inspect() -> void:
	if not submitted:
		inspecting = not inspecting

func movement() -> Vector3:
	var x := float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var z := float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	if touch_mode and is_instance_valid(touch_stick):
		x += touch_stick.axis.x
		z += touch_stick.axis.y
	return Vector3(x,0,z).limit_length()

func _physics_process(delta: float) -> void:
	if not submitted and not lobby_panel.visible and not stick_picker.visible:
		var direction := movement()
		var is_moving := direction.length_squared()>0.01 and pending_accessory==&""
		explorer.animate(delta,is_moving,is_moving and not collect_mode and builder.loose.visible)
		if direction.length_squared()>0.01 and pending_accessory==&"":
			start_round()
			inspecting = false
			var world_direction := direction.rotated(Vector3.UP,camera_yaw)
			player.rotation.y = atan2(world_direction.x,world_direction.z)
			if collect_mode:
				player.position += world_direction*5.1*delta
				player.position.x = clampf(player.position.x,-10.5,10.5)
				player.position.z = clampf(player.position.z,-10.5,10.5)
				if player.position.length()<1.3 and builder.balls.size()>0:
					player.position = player.position.normalized()*1.3
			elif builder.loose.visible:
				var speed: float = builder.rolling_speed_mps()
				var distance: float = builder.roll(world_direction*speed*delta)
				player.position = builder.rolling_position-world_direction*(builder.rolling_radius+.26)
				stamp_distance += distance
				if stamp_distance>0.29:
					stamp_distance = 0.0
					stamp_trail(direction)
		if Input.is_physical_key_pressed(KEY_Q) and pending_accessory==&"":
			start_round()
			builder.shape(-delta*.27)
		if Input.is_physical_key_pressed(KEY_E) and pending_accessory==&"":
			start_round()
			builder.shape(delta*.27)
		if Input.is_physical_key_pressed(KEY_Z):
			builder.rotate_display(-delta*1.4)
		if Input.is_physical_key_pressed(KEY_X):
			builder.rotate_display(delta*1.4)

func _process(delta: float) -> void:
	if submitted:
		finale.advance(delta)
		return
	if lobby_panel.visible:
		return
	if online_mode:
		round_time = network.get_seconds_left()
	advance_round(delta)
	update_gust(delta)
	update_camera(delta)
	refresh_ui()

func update_gust(delta: float) -> void:
	wind_clock += delta
	var pulse := .5+.5*sin(wind_clock*1.7)
	gust_strength = smoothstep(.69,.98,pulse)
	var instability := 1.0-float(builder.stability_factor())
	var amplitude := gust_strength*(.007+.12*instability)
	builder.finished.rotation.x = sin(wind_clock*4.4)*amplitude
	builder.finished.rotation.z = cos(wind_clock*3.7)*amplitude*.65

func advance_round(delta: float) -> void:
	if not started or submitted:
		return
	if pending_accessory!=&"":
		accessory_left -= delta
		if accessory_left<=0.0 and round_time>delta:
			if pending_accessory in [&"left_arm",&"right_arm"] and carried_stick_variant>=0:
				var was_attached: bool = builder.accessories.has(pending_accessory)
				builder.set_arm_variant(pending_accessory,carried_stick_variant)
				if not was_attached: builder.toggle_decoration(pending_accessory)
			else:
				builder.toggle_decoration(pending_accessory)
			pending_accessory = &""
			carried_accessory = &""
			carried_stick_variant = -1
			accessory_left = 0.0
	if not online_mode:
		round_time = maxf(0.0,round_time-delta)
	highlight = maxf(0.0,highlight-delta)
	if is_zero_approx(round_time):
		submit()

func _unhandled_key_input(event: InputEvent) -> void:
	if lobby_panel.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode==KEY_R:
		if submitted: reset_round()
		return
	if submitted:
		return
	if stick_picker.visible:
		if event.keycode==KEY_ESCAPE: close_stick_picker()
		elif event.keycode>=KEY_1 and event.keycode<=KEY_8: choose_stick(stick_page*8+event.keycode-KEY_1)
		return
	if event.keycode==KEY_B:
		cycle_builder()
	elif event.keycode==KEY_SPACE:
		stack_ball()
	elif event.keycode==KEY_TAB:
		toggle_collect()
	elif event.keycode==KEY_F:
		toggle_inspect()
	elif event.keycode==KEY_C:
		cycle_palette()
	elif event.keycode==KEY_ENTER:
		submit()
	elif event.keycode>=KEY_1 and event.keycode<=KEY_9:
		request_accessory(Builder.DECORATIONS[event.keycode-KEY_1])
	elif event.keycode==KEY_0:
		request_accessory(&"broom")
	elif event.keycode==KEY_MINUS:
		request_accessory(&"pinecone")

func _input(event: InputEvent) -> void:
	if not touch_mode or not is_instance_valid(touch_stick) or submitted or lobby_panel.visible:
		return
	if touch_stick.handle_touch(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for control: Button in touch_actions:
				if control.is_visible_in_tree() and control.get_global_rect().has_point(event.position):
					owned_action_fingers[event.index] = true
					dispatch_touch_action(control)
					get_viewport().set_input_as_handled()
					return
			if inspecting and orbit_finger<0:
				orbit_finger = event.index
				get_viewport().set_input_as_handled()
		elif owned_action_fingers.has(event.index):
			owned_action_fingers.erase(event.index)
			get_viewport().set_input_as_handled()
		elif orbit_finger==event.index:
			orbit_finger = -1
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index==orbit_finger:
		camera_yaw -= event.relative.x*.009
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if submitted or lobby_panel.visible:
		return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		camera_yaw -= event.relative.x*.007
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			camera_distance = maxf(9.0,camera_distance-1.0)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = minf(24.0,camera_distance+1.0)

func stamp_trail(direction: Vector3) -> void:
	var r: float = builder.rolling_radius
	var position: Vector3 = builder.rolling_position
	position.y = .009
	var axis := atan2(direction.x,direction.z)+camera_yaw
	var stamp := Transform3D(Basis(Vector3.UP,axis).scaled(Vector3(maxf(.33,r*.82),1.0,.69)),position)
	track.multimesh.set_instance_transform(trail_cursor,stamp)
	trail_cursor = (trail_cursor+1)%track.multimesh.instance_count
	trail_count = mini(trail_count+1,track.multimesh.instance_count)
	track.multimesh.visible_instance_count = trail_count

func update_camera(delta: float) -> void:
	var target: Vector3 = Vector3(0,maxf(0.8,builder.height()*.53),0)
	if not inspecting:
		var actor_focus: Vector3 = player.position+Vector3.UP*.8 if collect_mode else builder.rolling_position+Vector3.UP*.8
		target = target.lerp(actor_focus,.52)
	camera_focus = camera_focus.lerp(target,1.0-exp(-delta*4.5))
	var length := camera_distance if not inspecting else maxf(9.7,builder.height()+6.0)
	var offset := Vector3(0,length*.64,length).rotated(Vector3.UP,camera_yaw)
	camera.position = camera_focus+offset
	camera.look_at(camera_focus)

func format_mass(kg: float) -> String:
	var digits := str(roundi(kg))
	if digits.length()>3:
		digits = digits.insert(digits.length()-3,",")
	return digits+" kg"

func refresh_ui() -> void:
	if submitted:
		return
	var secs := ceili(round_time)
	timer_label.text = "%d:%02d" % [secs/60,secs%60]
	timer_label.add_theme_color_override("font_color",Color("f0a098") if secs<15 else Color("ecf4f4"))
	subtitle.text = "SNOWMAN CHALLENGE  /  MATCH" if online_mode else "SNOWMAN CHALLENGE  /  PRACTICE"
	round_label.text = "MATCH TIME" if online_mode else ("ROUND TIME" if started else "READY TO ROLL")
	var count: int = builder.balls.size()
	task_label.text = "%s  /  %d OF 3" % [["BASE","BODY","HEAD","COMPLETE"][count],count]
	if builder.loose.visible:
		progress_label.text = "Diameter %.2f m  |  shape %.0f%%" % [2.0*builder.rolling_radius,builder.rolling_squash*100.0]
		mass_label.text = "Ball "+format_mass(builder.rolling_mass_kg())
		if count>0:
			mass_label.text += "  •  Total "+format_mass(builder.total_mass_kg())
		grow_bar.value = builder.rolling_radius
	else:
		progress_label.text = "Height %.2f m  |  decorate now" % builder.height()
		mass_label.text = "Total snow "+format_mass(builder.total_mass_kg())
		grow_bar.value = Builder.MAX_RADIUS
	var waiting := pending_accessory!=&""
	primary_button.disabled = waiting or (count==3 and carried_accessory==&"")
	primary_button.text = "SPACE  Place decoration" if collect_mode else "SPACE  Stack snowball"
	for i in range(accessory_buttons.size()):
		var id: StringName = Builder.DECORATIONS[i]
		var control: Button = accessory_buttons[i]
		control.disabled = waiting or count < builder.needs_balls(id)
		control.text = "%s  %s%s" % [decor_key(i),DECOR_LABELS[i]," ✓" if builder.accessories.has(id) else ""]
	palette_button.text = "C  Style: %s" % Builder.STYLE_NAMES[builder.palette_index]
	if waiting:
		context_label.text = "Adding %s  •  %.1f s" % [DECOR_LABELS[Builder.DECORATIONS.find(pending_accessory)],maxf(0.0,accessory_left)]
	elif carried_accessory!=&"":
		context_label.text = "Carrying %s   •   Return to the ring and press SPACE" % DECOR_LABELS[Builder.DECORATIONS.find(carried_accessory)]
	elif collect_mode and highlight<=0.0:
		context_label.text = "Walk to a supply table, pick an item, then return to the blue ring."
	elif count==3:
		context_label.text = "All three balls placed. Finish the face and both arms before time runs out."
	elif builder.can_stack():
		context_label.text = "SPACE  Stack now  •  or keep rolling for size points"
	elif highlight<=0.0:
		context_label.text = "Roll to the blue ring to place the %s. Leave time for decorations." % ["base","body","head"][count]
	if is_instance_valid(touch_status):
		touch_status.text = task_label.text+"\n"+progress_label.text
		touch_mass.text = mass_label.text
		touch_context.text = context_label.text.replace("SPACE","STACK / PLACE")
		if touch_mode and collect_mode and carried_accessory==&"" and not waiting:
			touch_context.text = "Walk to a supply table, tap Supplies, then choose an item." if highlight<=0.0 else touch_context.text
		touch_stack.text = "PLACE" if collect_mode else "STACK"
		touch_stack.disabled = primary_button.disabled
		touch_gather.text = "ROLL" if collect_mode and builder.loose.visible else "GATHER"
		touch_gather.disabled = count<2 or not builder.loose.visible or waiting or carried_accessory!=&""
		touch_supplies.disabled = count<2 or waiting
		touch_inspect.text = "RESUME" if inspecting else "INSPECT"
		touch_style.text = Builder.STYLE_NAMES[builder.palette_index]
		for i in range(touch_ornaments.size()):
			var item: StringName = Builder.DECORATIONS[i]
			touch_ornaments[i].disabled = waiting or count<builder.needs_balls(item)
			touch_ornaments[i].text = DECOR_LABELS[i]+(" ✓" if builder.accessories.has(item) else "")
	if builder.balls.size()>1 and gust_strength>.6 and builder.stability_factor()<.75:
		if not waiting and carried_accessory==&"":
			context_label.text = "Wind gust — unstable stack. Smaller, centered upper balls hold better."
			if is_instance_valid(touch_context): touch_context.text = context_label.text

func submit() -> void:
	if submitted:
		return
	if online_mode and not network.submit_result(builder.snapshot()):
		return
	submitted = true
	stick_picker.hide()
	stick_arm = &""
	carried_stick_variant = -1
	touch_selector_open = false
	update_touch_visibility()
	pending_accessory = &""
	carried_accessory = &""
	decor_panel.hide()
	controls_panel.hide()
	multiplayer_button.hide()
	if online_mode:
		verdict_label.text = "SUBMITTED  •  WAITING FOR THE MATCH"
		round_label.text = "SUBMITTED"
		return
	result = Judge.evaluate(builder.snapshot())
	result_heading = "PRACTICE  •  %d / 100" % result.total
	show_finale()
	finale.begin(builder.snapshot(),practice_look)

func show_finale() -> void:
	title_box.hide()
	clock_box.hide()
	decor_panel.hide()
	controls_panel.hide()
	multiplayer_button.hide()
	result_panel.hide()
	touch_toggle.hide()
	touch_status_panel.hide()
	touch_context_panel.hide()
	touch_stick.hide()
	touch_main_panel.hide()
	touch_selector.hide()
	stick_picker.hide()
	scenery.hide()
	builder.hide()
	player.hide()

func show_result(title: String) -> void:
	result_title.text = title
	var lines: Array[String] = []
	for i in range(Judge.KEYS.size()):
		var key: String = Judge.KEYS[i]
		lines.append("%s    %d / %d" % [key,result.scores[key],Judge.MAX_POINTS[i]])
	score_lines.text = "\n".join(lines)
	result_notes.text = "\n".join(result.notes)
	if result.has("source"):
		result_notes.text += "\n" + String(result.source)
	if result.has("feedback") and not String(result.feedback).is_empty():
		result_notes.text += "\n" + String(result.feedback)
	result_panel.show()
	decor_panel.hide()
	controls_panel.hide()

func on_reveal(rank: int, contestant: String, score: int, winner: bool) -> void:
	verdict_label.text = "SCORE REVEAL  •  %d / 100" % score if finale.standings.size()==1 else ("WINNER  •  %s  •  %d / 100" % [contestant,score] if winner else "#%d  %s  •  %d / 100" % [rank,contestant,score])

func on_finale_complete(_winner: String) -> void:
	if not result_heading.is_empty():
		show_result(result_heading)
	if not best_show_name.is_empty():
		verdict_label.text += "\nBEST IN SHOW  •  "+best_show_name
		if not best_show_reason.is_empty():
			result_notes.text += "\nBest in Show — "+best_show_reason

func reset_round() -> void:
	online_mode = false
	network.leave_match()
	reset_build()
	multiplayer_button.show()

func reset_build() -> void:
	finale.running = false
	finale.hide()
	scenery.show()
	builder.show()
	builder.reset()
	player.show()
	if explorer.has_method("set_appearance"):
		explorer.set_appearance(practice_look)
	player.position = builder.rolling_position+Vector3(-.55,0,0.65)
	camera.make_current()
	started = false
	submitted = false
	inspecting = false
	round_time = ROUND_SECONDS
	pending_accessory = &""
	carried_accessory = &""
	carried_stick_variant = -1
	stick_picker.hide()
	stick_arm = &""
	collect_mode = false
	trail_cursor = 0
	trail_count = 0
	stamp_distance = 0.0
	track.multimesh.visible_instance_count = 0
	result_panel.hide()
	title_box.show()
	clock_box.show()
	decor_panel.show()
	controls_panel.show()
	verdict_label.text = ""
	result_heading = ""
	best_show_name = ""
	best_show_reason = ""
	wind_clock = 0.0
	gust_strength = 0.0
	touch_selector_open = false
	update_touch_visibility()
	refresh_ui()
