extends Node3D

const Fishing = preload("res://core/fishing.gd")
const Rules = preload("res://core/tournament.gd")
const Spot = preload("res://scene/fishing_spot.gd")
const Shore = preload("res://scene/shore.gd")
const Network = preload("res://network/angler_net.gd")
const Judge = preload("res://presentation/judging.gd")
const INK := Color("102f3bf5")
const GOLD := Color("ffca67")
const IVORY := Color("fff6df")
var net := Network.new()
var rod := Fishing.new()
var spots := []
var states := []
var anglers := []
var seat := 0
var mode := "count"
var kind := "practice"
var stage := "menu"
var clock := 120.0
var cast_choice := 0
var last_phase := ""
var down := false
var ice := ShaderMaterial.new()
var hud := Control.new()
var menu := VBoxContainer.new()
var nickname := LineEdit.new()
var endpoint := LineEdit.new()
var invite := LineEdit.new()
var lobby_label: Label
var start_private: Button
var play := Control.new()
var clock_label: Label
var score_label: Label
var hint: Label
var catch_label: Label
var reel: Button
var gauge := ProgressBar.new()
var progress := ProgressBar.new()
var sound := AudioStreamPlayer.new()
var judge: Control
var menu_panel: PanelContainer
var camera := Camera3D.new()

func _ready() -> void:
	add_child(Shore.new())
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-27,28,0)
	fill.light_cull_mask=2
	fill.light_energy=.52
	fill.light_color=Color("ffedd8")
	add_child(fill)
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100,100)
	sheet.mesh = plane
	ice.shader = preload("res://scene/ice.gdshader")
	ice.set_shader_parameter("ice_detail",preload("res://assets/lake_detail.png"))
	sheet.material_override = ice
	add_child(sheet)
	add_child(camera)
	camera.fov=48
	camera.position=Vector3(0,2,5.6)
	camera.look_at(Vector3(0,.83,0))
	camera.make_current()
	add_child(net)
	add_child(sound)
	net.lobby_changed.connect(lobby_changed)
	net.round_started.connect(begin_round)
	net.state_changed.connect(receive)
	net.finished.connect(finish)
	net.failed.connect(go_home)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_panel=PanelContainer.new()
	hud.add_child(menu_panel)
	menu_panel.add_theme_stylebox_override("panel",style(INK,22))
	menu_panel.add_child(menu)
	menu.add_theme_constant_override("separation",10)
	nickname.text="Angler"
	nickname.max_length=24
	endpoint.text="ws://127.0.0.1:24573"
	invite.placeholder_text="Friend code"
	invite.max_length=6
	for edit in [nickname,endpoint,invite]:
		edit.custom_minimum_size.y=53
		edit.add_theme_font_size_override("font_size",21)
	hud.add_child(play)
	play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_hud()
	hud.resized.connect(layout)
	go_home()

func _exit_tree() -> void:
	for edit in [nickname,endpoint,invite]:
		if not edit.get_parent(): edit.free()

func style(color: Color, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=color
	s.set_corner_radius_all(14)
	s.set_content_margin_all(pad)
	s.border_color=Color("dab26a")
	s.set_border_width_all(2)
	return s

func label(parent: Control, value: String, px: int, tint := IVORY) -> Label:
	var l := Label.new()
	l.text=value
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	parent.add_child(l)
	return l

func button(parent: Control, value: String, action: Callable, gold := false) -> Button:
	var b := Button.new()
	b.text=value
	b.custom_minimum_size.y=62
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",23)
	for state in ["normal","hover","pressed","disabled"]:
		var color := GOLD if gold else Color("214956")
		if state=="hover": color=color.lightened(.12)
		if state=="pressed" or state=="disabled": color=color.darkened(.22)
		b.add_theme_stylebox_override(state,style(color,10))
		b.add_theme_color_override("font_"+state+"_color",INK if gold else IVORY)
	b.add_theme_color_override("font_color",INK if gold else IVORY)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func layout() -> void:
	var size := hud.size
	menu_panel.position=Vector2(size.x-480, maxf(18,(size.y-menu_panel.size.y)*.5))
	clock_label.position=Vector2((size.x-180)*.5,22)
	score_label.position=Vector2(size.x-300,22)
	reel.position=size-Vector2(252,167)
	hint.position=Vector2(28,size.y-110)
	gauge.position=size-Vector2(538,133)
	progress.position=size-Vector2(538,81)
	catch_label.position=Vector2(size.x-540,size.y-182)

func clear_menu() -> void:
	for child in menu.get_children():
		menu.remove_child(child)
		if child not in [nickname,endpoint,invite]:
			child.queue_free()
	menu_panel.custom_minimum_size.x=435
	menu_panel.size=Vector2(435,0)
	menu_panel.show()
	label(menu,"ICE ANGLER",43,GOLD)
	layout.call_deferred()

func go_home(error := "") -> void:
	net.leave_game()
	stage="menu"
	play.hide()
	if is_instance_valid(judge):
		judge.queue_free()
		judge=null
	clear_menu()
	label(menu,"NORTHERN FRONTIER",17)
	button(menu,"Solo practice",choose.bind("practice"),true)
	button(menu,"Public match",choose.bind("public"))
	button(menu,"Create private match",choose.bind("create"))
	button(menu,"Join with code",choose.bind("join"))
	button(menu,"Angler   %02d / 05    ›"%(cast_choice+1),cycle_cast)
	var info := label(menu,"Hold to reel. Release to ease tension." if error.is_empty() else error,18)
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	set_seats(1,0)
	states=[{"phase":"waiting","fish":[],"progress":0,"tension":0}]

func cycle_cast() -> void:
	cast_choice=(cast_choice+1)%5
	go_home()

func choose(selected: String) -> void:
	kind=selected
	clear_menu()
	if kind!="practice":
		label(menu,"Your name and match server",18)
		menu.add_child(nickname)
		menu.add_child(endpoint)
	if kind=="join":
		menu.add_child(invite)
		button(menu,"Join friends",enter.bind("count"),true)
	else:
		label(menu,"TWO MINUTES   /   CHOOSE A MODE",17)
		for key in Rules.MODES:
			button(menu,Rules.MODES[key],enter.bind(key),key=="count")
	button(menu,"Back",go_home)

func enter(selected: String) -> void:
	if kind=="practice":
		rod.start(randi())
		begin_round(selected,["You"],0)
		return
	stage="lobby"
	clear_menu()
	lobby_label=label(menu,"Connecting…",22)
	lobby_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	start_private=button(menu,"Start match",net.start_private,true)
	start_private.visible=kind=="create"
	start_private.disabled=true
	button(menu,"Leave",go_home)
	net.connect_game(endpoint.text,nickname.text,kind,selected,invite.text)

func lobby_changed(names: Array, code: String) -> void:
	var caption := "PUBLIC MATCH" if code.is_empty() else "INVITE    "+code
	lobby_label.text="%s\n%d / 5 anglers\n%s"%[caption,names.size(),"   ·   ".join(names)]
	start_private.disabled=names.size()<2
	menu_panel.reset_size()
	layout.call_deferred()

func set_seats(n: int, local: int) -> void:
	for old in spots:
		remove_child(old)
		old.queue_free()
	spots.clear()
	var holes := PackedVector2Array()
	var other := 0
	for i in n:
		var s := Spot.new()
		add_child(s)
		s.assemble(cast_choice if n==1 else i, i==local)
		if i==local:
			s.position=Vector3(-1.68,0,1.52)
			s.rotation.y=1.43
		else:
			s.position=Vector3((other-(n-2)*.5)*2.6,0,-3.3)
			s.rotation.y=-s.position.x*.072
			other+=1
		spots.append(s)
		var at := s.to_global(Spot.HOLE)
		holes.append(Vector2(at.x,at.z))
	while holes.size()<5:
		holes.append(Vector2(-100,-100))
	ice.set_shader_parameter("holes",holes)

func begin_round(rule: String, names: Array, local: int) -> void:
	mode=rule
	seat=local
	anglers=names
	stage="playing"
	clock=Rules.DURATION
	last_phase=""
	down=false
	menu_panel.hide()
	play.show()
	states=[]
	for i in names.size():
		states.append({"phase":"waiting","fish":[],"progress":0.0,"tension":0.0})
	set_seats(names.size(),seat)
	update_ui()

func receive(snapshot: Array, remaining: float) -> void:
	if stage=="playing":
		states=snapshot
		clock=remaining
		update_ui()

func build_hud() -> void:
	clock_label=label(play,"02:00",39)
	score_label=label(play,"0 fish",27,GOLD)
	hint=label(play,"",23)
	catch_label=label(play,"",17)
	for l in [clock_label,score_label,hint,catch_label]:
		l.add_theme_stylebox_override("normal",style(INK,9))
	clock_label.size=Vector2(180,70)
	score_label.size=Vector2(275,70)
	hint.size=Vector2(530,74)
	catch_label.size=Vector2(266,41)
	var back := button(play,"Leave",go_home)
	back.position=Vector2(25,22)
	back.size=Vector2(142,62)
	reel=button(play,"REEL",func():pass,true)
	reel.add_theme_font_size_override("font_size",33)
	reel.size=Vector2(221,134)
	reel.button_down.connect(set_rod.bind(true))
	reel.button_up.connect(set_rod.bind(false))
	for bar in [gauge,progress]:
		play.add_child(bar)
		bar.max_value=1
		bar.step=.001
		bar.show_percentage=false
		bar.size=Vector2(266,38)
		bar.add_theme_stylebox_override("background",style(INK,0))
		bar.add_theme_stylebox_override("fill",style(Color("73ba96") if bar==gauge else GOLD,0))

func _input(event: InputEvent) -> void:
	if stage!="playing": return
	if event is InputEventKey and not event.echo:
		if event.keycode==KEY_SPACE: set_rod(event.pressed)
		if event.keycode==KEY_ESCAPE and event.pressed: go_home()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and stage=="playing": set_rod(false)

func set_rod(pressed: bool) -> void:
	if stage!="playing" or down==pressed: return
	down=pressed
	if kind=="practice": rod.set_pressed(pressed)
	else: net.set_pressed(pressed)

func _physics_process(delta: float) -> void:
	if stage=="playing" and kind=="practice":
		rod.advance(minf(clock,delta))
		clock=maxf(0.0,clock-delta)
		states[0]=rod.snapshot()
		update_ui()
		if clock<.00001:
			finish(Rules.rank(anglers,states,mode))

func _process(delta: float) -> void:
	if stage in ["menu","playing","lobby"]:
		for i in mini(states.size(),spots.size()):
			spots[i].update_spot(states[i],delta)

func update_ui() -> void:
	var state: Dictionary=states[seat]
	var phase: String=state.phase
	if phase!=last_phase:
		if phase=="bite": tone(1090,.145)
		if phase=="caught": tone(740,.32)
		if phase in ["escaped","snapped","missed"]: tone(235,.19)
		last_phase=phase
	var sec:=ceili(clock)
	clock_label.text="%02d:%02d"%[sec/60,sec%60]
	score_label.text=Rules.display(Rules.score(state.fish,mode),mode)
	reel.text="HOOK!" if phase=="bite" else ("EASE" if state.tension>.76 else "REEL")
	gauge.visible=phase=="reeling"
	progress.visible=gauge.visible
	gauge.value=state.tension
	progress.value=state.progress
	var band := gauge.get_theme_stylebox("fill") as StyleBoxFlat
	band.bg_color=Color("e65b41") if state.tension>.76 else (Color("79d591") if state.tension>=.35 else Color("66b9dc"))
	catch_label.position.y=hud.size.y-(182 if gauge.visible else 92)
	catch_label.text="Tension   /   Landing" if phase=="reeling" else Rules.MODES[mode]
	var help := {"waiting":"Watch the float. Wait for a bite…","bite":"Bite!   Press Space or tap HOOK!",
		"reeling":"Hold to reel. Release to ease tension.","missed":"Missed bite. Watch the next pass.",
		"snapped":"Line snapped! Release earlier.","escaped":"Fish escaped. Keep the line taut."}
	if phase=="caught":
		var fish: Dictionary=state.fish.back()
		hint.text="%s    %.3f kg    $%.2f"%[fish.species,fish.grams/1000.0,fish.cents/100.0]
	else:
		hint.text=help.get(phase,"")
	if down and phase=="waiting": hint.text="Release first. Press again at the bite."

func finish(rows: Array) -> void:
	if stage!="playing": return
	stage="judging"
	clock=0
	down=false
	play.hide()
	tone(2270,.76)
	judge=Judge.new()
	hud.add_child(judge)
	judge.replay_requested.connect(go_home)
	judge.begin(rows,mode)

func tone(hz: float, duration: float) -> void:
	var stream := AudioStreamWAV.new()
	stream.mix_rate=22050
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	var pcm := PackedByteArray()
	var frames := int(22050*duration)
	pcm.resize(frames*2)
	for i in frames:
		var t:=i/22050.0
		var note:=sin(TAU*hz*t+.8*sin(41*t))+.17*sin(TAU*hz*2*t)
		pcm.encode_s16(2*i,int(7900*note*smoothstep(0,.008,t)*smoothstep(0,.055,duration-t)))
	stream.data=pcm
	sound.stream=stream
	sound.play()
