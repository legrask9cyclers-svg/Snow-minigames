extends Button

const Builder = preload("res://scripts/snowman_builder.gd")
var variant := 0

func set_variant(value: int) -> void:
	variant = value
	queue_redraw()

func _draw() -> void:
	# Draw the actual profile's projected branch geometry. The number identifies
	# an individual hand-selected stick rather than an interchangeable pair.
	var branches := Builder.stick_profile(variant)
	var widest := 1.0
	var low := 0.0
	var high := 0.0
	for row: Dictionary in branches:
		widest = maxf(widest,row.end.x)
		low = minf(low,minf(row.start.y,row.end.y))
		high = maxf(high,maxf(row.start.y,row.end.y))
	var scale_factor := minf((size.x-28)/widest,(size.y-42)/maxf(.1,high-low))
	var content_height := (high-low)*scale_factor
	var origin := Vector2((size.x-widest*scale_factor)*.5,8+(size.y-34-content_height)*.5+high*scale_factor)
	var shade := Color("af8253") if not disabled else Color("745c46")
	for row: Dictionary in branches:
		var a: Vector3 = row.start
		var b: Vector3 = row.end
		var p := origin+Vector2(a.x,-a.y)*scale_factor
		var q := origin+Vector2(b.x,-b.y)*scale_factor
		draw_line(p,q,shade,maxf(2.0,float(row.width)*scale_factor),true)
	var text_position := Vector2(8,size.y-8)
	draw_string(get_theme_default_font(),text_position,"Stick %02d" % [variant+1],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d8e6e5"))
