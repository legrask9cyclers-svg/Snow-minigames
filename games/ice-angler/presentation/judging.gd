extends Control
## Names, catches, ranks and scores are authoritative match data. The animation
## consumes the submitted order in reverse, preserving every shared placement.
signal replay_requested

const INK := Color("09212b")
const WATER := Color("103745")
const FOAM := Color("c0dfda")
const CREAM := Color("fff3ce")
const GOLD := Color("f5be61")
const Tournament = preload("res://core/tournament.gd")
const CANVAS := Vector2(1280,720)

var rows: Array
var mode: String
var cursor := -1
var elapsed := 0.0
var revealed := 0
var running := 0
var final := false
var advance_button := Button.new()
var replay_button := Button.new()
var face := SystemFont.new()
var tick := AudioStreamPlayer.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	face.font_names = PackedStringArray(["Georgia","DejaVu Serif","serif"])
	face.font_weight = 700
	for button: Button in [advance_button,replay_button]:
		add_child(button)
		button.add_theme_color_override("font_color",INK)
		button.add_theme_color_override("font_hover_color",INK)
		button.add_theme_color_override("font_pressed_color",INK)
		button.add_theme_color_override("font_focus_color",INK)
		for state in ["normal","hover","pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = CREAM if state=="hover" else GOLD.darkened(.14 if state=="pressed" else .0)
			style.set_corner_radius_all(15)
			style.set_border_width_all(2)
			style.border_color = Color("ac712b")
			button.add_theme_stylebox_override(state,style)
	advance_button.pressed.connect(finish)
	replay_button.pressed.connect(func(): replay_requested.emit())
	advance_button.text = "Show results"
	replay_button.text = "Play again"
	replay_button.hide()
	resized.connect(layout)
	layout()
	add_child(tick)
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	samples.resize(4410)
	for i in 2205:
		var t := i/22050.0
		var note := sin(TAU*t*730.0)+.27*sin(TAU*t*1460.0)
		samples.encode_s16(i*2,int(4800*note*exp(-37*t)*smoothstep(0,.004,t)))
	wave.data = samples
	tick.stream = wave
	set_process(false)

func layout() -> void:
	var ratio := minf(size.x/CANVAS.x,size.y/CANVAS.y)
	for button: Button in [advance_button,replay_button]:
		button.add_theme_font_size_override("font_size",maxi(17,roundi(23*ratio)))
		button.size = Vector2(246,70)*ratio
		button.position = (size-CANVAS*ratio)*.5+Vector2(932,584)*ratio
	queue_redraw()

func begin(standings: Array, scoring: String) -> void:
	rows = standings.duplicate(true)
	mode = scoring
	cursor = rows.size()-1
	elapsed = 0
	revealed = 0
	running = 0
	final = false
	advance_button.show()
	replay_button.hide()
	show()
	layout()
	set_process(true)
	var file := FileAccess.open("user://ice_angler_results.json",FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"schema_version":1,"mode":mode,"rows":rows},"  "))
		file.close()
	if rows.is_empty():
		finish()

func finish() -> void:
	final = true
	cursor = -1
	advance_button.hide()
	replay_button.show()
	replay_button.grab_focus()
	tick.pitch_scale = 1.5
	tick.play()
	set_process(false)
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		get_viewport().set_input_as_handled()
		if final:
			replay_requested.emit()
		else:
			finish()

func interval() -> float:
	return .18 if mode=="weight" else (.66 if mode=="value" else .41)

func _process(delta: float) -> void:
	if final or cursor<0:
		return
	elapsed += delta
	var fish: Array = rows[cursor].fish
	var count := clampi(floori((elapsed-.52)/interval()),0,fish.size())
	while revealed<count:
		var item: Dictionary = fish[revealed]
		running += 1 if mode=="count" else int(item.grams if mode=="weight" else item.cents)
		revealed += 1
		tick.pitch_scale = .8+.07*(revealed%6)
		tick.play()
	if elapsed>=1.68+fish.size()*interval():
		cursor -= 1
		if cursor<0:
			finish()
			return
		elapsed = 0
		revealed = 0
		running = 0
	queue_redraw()

func score_text(value: int) -> String:
	return Tournament.display(value,mode)

func line_of_text(content: String, x: float, baseline: float, width: float, pixels: int, tint := CREAM, align := HORIZONTAL_ALIGNMENT_CENTER, serif := false) -> void:
	var font: Font = face if serif else ThemeDB.fallback_font
	var measured := font.get_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	if measured>width:
		pixels = maxi(14,floori(pixels*width/measured))
	draw_string(font,Vector2(x,baseline),content,align,width,pixels,tint)

func plaque(rect: Rect2, fill: Color, edge: Color, radius := 22) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.set_border_width_all(2)
	style.border_color = edge
	draw_style_box(style,rect)

func shape(points: Array, color: Color) -> void:
	var polygon := PackedVector2Array()
	for i in range(0,points.size(),2):
		polygon.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(polygon,color)

var origin := Vector2.ZERO
var zoom := 1.0

func transform_art(at: Vector2, angle := 0.0, factor := 1.0) -> void:
	draw_set_transform(origin+at*zoom,angle,Vector2.ONE*zoom*factor)

func catch_art(at: Vector2, species: String, factor: float, angle := 0.0) -> void:
	transform_art(at,angle,factor)
	var colors := {"Yellow perch":Color("dfab42"),"Northern pike":Color("82a674"),"Brook trout":Color("68afa7")}
	var back: Color = colors.get(species,FOAM)
	shape([-49,-3,-77,-22,-71,0,-77,21,-48,4],back.darkened(.08))
	shape([-29,-12,-18,-30,7,-24,16,-10],back)
	shape([-18,13,-30,28,-5,21,2,12],Color("ea824b"))
	shape([-56,0,-38,-12,-15,-19,12,-20,35,-16,57,-7,64,1,54,9,25,17,-4,19,-31,13],back)
	shape([-51,1,-18,9,9,10,38,6,63,1,53,10,26,18,-4,19,-31,13],CREAM)
	for i in 5:
		var x := -30.0+i*12.0
		if species=="Yellow perch":
			shape([x,-12,x+6,-14,x+2,5],Color("76562b"))
		else:
			draw_circle(Vector2(x,-5-(i%2)*5),2.7,CREAM)
			draw_circle(Vector2(x+5,2),2,Color("d45a37"))
	draw_arc(Vector2(45,-3),15,2.15,3.85,12,INK,1.7,true)
	draw_circle(Vector2(47,-5),5,CREAM)
	draw_circle(Vector2(48,-5),3.3,INK)
	draw_line(Vector2(52,3),Vector2(62,1),INK,1.5,true)
	transform_art(Vector2.ZERO)

func basket(at: Vector2, angle: float) -> void:
	transform_art(at,angle)
	draw_arc(Vector2(0,-4),61,PI,TAU,28,Color("ca8643"),8,true)
	shape([-74,-9,74,-9,54,69,-54,69],Color("a65927"))
	for i in 6:
		draw_line(Vector2(-69+i*3,i*12),Vector2(69-i*3,i*12),Color("dc9843"),6,true)
	for i in range(-3,4):
		draw_line(Vector2(i*20,-10),Vector2(i*15,65),Color("f6bb70"),4,true)
	draw_line(Vector2(-78,-10),Vector2(78,-10),GOLD,11,true)
	transform_art(Vector2.ZERO)

func draw_scale(fish: Array) -> void:
	var progress := smoothstep(0.0,.56,elapsed)
	basket(Vector2(206,312),1.94*progress)
	var bounce := sin(minf(1,fposmod(maxf(0,elapsed-.52),interval())/interval())*PI)*3 if revealed>0 and revealed<fish.size() else 0.0
	plaque(Rect2(292,463,298,88),INK,GOLD,18)
	shape([247,436+bounce,635,436+bounce,599,473,282,473],Color("899ea1"))
	draw_line(Vector2(247,437+bounce),Vector2(635,437+bounce),CREAM,7,true)
	for i in range(maxi(0,revealed-15),mini(fish.size(),revealed+1)):
		var pct := clampf((elapsed-.52)/interval()-i,0,1)
		if pct<=0:
			continue
		var end := Vector2(325+(i%3)*113,418-(i%15/3)*22+bounce)
		var pos := Vector2(260,277).lerp(end,pct)
		pos.y -= sin(pct*PI)*38.0
		catch_art(pos,fish[i].species,.78,(1.0-pct)*1.45+.05*sin(i))
	line_of_text(score_text(running),304,523,274,43,GOLD,HORIZONTAL_ALIGNMENT_CENTER,true)
	line_of_text("%d of %d fish on the scale" % [revealed,fish.size()],84,600,606,23,FOAM)

func presentation() -> void:
	var row: Dictionary = rows[cursor]
	var fish: Array = row.fish
	line_of_text(row.name,90,223,605,42,CREAM,HORIZONTAL_ALIGNMENT_CENTER,true)
	if fish.is_empty():
		line_of_text("Empty basket",95,363,590,45,FOAM)
		line_of_text(score_text(0),95,469,590,66,GOLD,HORIZONTAL_ALIGNMENT_CENTER,true)
		return
	if mode=="weight":
		draw_scale(fish)
		return
	var current := clampi(revealed-1,0,fish.size()-1)
	var phase := clampf((elapsed-.52)/interval()-revealed,0.0,1.0)
	var pop := sin(phase*PI)
	if revealed>0:
		catch_art(Vector2(391,325-8*pop),fish[current].species,2.08+pop*.14,-.09)
		line_of_text(fish[current].species,90,424,605,28,FOAM)
		if mode=="value":
			line_of_text("+ "+score_text(int(fish[current].cents)),484,383,180,30,GOLD)
	line_of_text(score_text(running),90,523,605,76,GOLD,HORIZONTAL_ALIGNMENT_CENTER,true)
	line_of_text("Fish %d of %d    ·    %s" % [revealed,fish.size(),"Running total" if mode=="value" else "Basket count"],90,591,605,24,FOAM)

func winners() -> void:
	var names: Array[String] = []
	for row in rows:
		if int(row.rank)==1:
			names.append(str(row.name))
	var title := "Practice complete" if rows.size()<=1 else ("Shared first place" if names.size()>1 else "Winner")
	line_of_text(title.to_upper(),92,223,596,26,GOLD)
	if rows.is_empty():
		line_of_text("No results",90,392,600,52,CREAM)
		return
	if names.size()<=2:
		draw_circle(Vector2(390,315),66,Color("96632c"))
		draw_circle(Vector2(390,311),65,GOLD)
		draw_circle(Vector2(390,311),57,INK)
		catch_art(Vector2(390,311),"Yellow perch",.81,-.39)
	for i in names.size():
		var top := 455 if names.size()<=2 else 305
		line_of_text(names[i],88,top+i*52,604,55 if names.size()==1 else 41,CREAM,HORIZONTAL_ALIGNMENT_CENTER,true)
	line_of_text(score_text(int(rows[0].score)),90,599,600,55,GOLD,HORIZONTAL_ALIGNMENT_CENTER,true)

func _draw() -> void:
	zoom = minf(size.x/CANVAS.x,size.y/CANVAS.y)
	origin = (size-CANVAS*zoom)*.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("041219c9"))
	transform_art(Vector2.ZERO)
	plaque(Rect2(43,42,1194,635),INK,GOLD,31)
	line_of_text("ICE ANGLER",87,108,480,43,CREAM,HORIZONTAL_ALIGNMENT_LEFT,true)
	line_of_text(Tournament.MODES.get(mode,"Results").to_upper(),587,102,599,26,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(85,139),Vector2(1195,139),Color("b58a48"),2,true)
	plaque(Rect2(70,164,642,479),WATER,Color("2c5158"))
	if final:
		winners()
	elif cursor>=0:
		presentation()
	line_of_text("FINAL STANDINGS" if final else "CATCH REPORT",760,205,415,23,FOAM,HORIZONTAL_ALIGNMENT_LEFT)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := 226+i*65
		var color := GOLD if (final and int(row.rank)==1) or i==cursor else CREAM
		if final or i>=cursor:
			line_of_text(str(int(row.rank)) if final else "•",748,y+37,42,25,color)
			var short_name: String = row.name
			if short_name.length()>18:
				short_name = short_name.left(17)+"…"
			line_of_text(short_name,802,y+37,216,25,color,HORIZONTAL_ALIGNMENT_LEFT)
			line_of_text(score_text(running if i==cursor else int(row.score)),1025,y+37,160,25,color,HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			line_of_text("Awaiting basket",802,y+37,353,22,Color("749699"),HORIZONTAL_ALIGNMENT_LEFT)
		draw_line(Vector2(760,y+56),Vector2(1185,y+56),Color("29515d"),1.6)
