extends Control
## A floating thumbstick that owns one finger while other fingers can use
## the construction buttons. This also accepts a desktop mouse for testing.

var axis := Vector2.ZERO
var finger := -1
var mouse_active := false
var active_origin := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(220,220)
	queue_redraw()

func _draw() -> void:
	var centre := size*.5
	var radius := minf(size.x,size.y)*.42
	var base := active_origin if finger>=0 or mouse_active else centre
	draw_circle(base,radius,Color("1d3844b0"))
	draw_arc(base,radius,0,TAU,72,Color("bfd5dfb5"),3.0,true)
	for i in range(4):
		var direction := Vector2.UP.rotated(float(i)*PI*.5)
		var tip := base+direction*radius*.82
		draw_line(tip,tip-direction.rotated(.35)*13.0,Color("d5e6e7cf"),3.0,true)
		draw_line(tip,tip-direction.rotated(-.35)*13.0,Color("d5e6e7cf"),3.0,true)
	var knob := base+axis*radius*.62
	draw_circle(knob,radius*.34,Color("d0e1e2d7"))
	draw_arc(knob,radius*.34,0,TAU,48,Color("edf7f7"),2.0,true)

func reset() -> void:
	finger = -1
	mouse_active = false
	axis = Vector2.ZERO
	queue_redraw()

func handle_touch(event: InputEvent) -> bool:
	if not is_visible_in_tree():
		return false
	if event is InputEventScreenTouch:
		if event.pressed and finger<0 and get_global_rect().has_point(event.position):
			finger = event.index
			active_origin = size*.5
			update_axis(event.position)
			return true
		if not event.pressed and event.index==finger:
			reset()
			return true
	if event is InputEventScreenDrag and event.index==finger:
		update_axis(event.position)
		return true
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device>=0 and finger<0:
		if event.pressed and get_global_rect().has_point(event.position):
			mouse_active = true
			active_origin = size*.5
			update_axis(event.position)
			return true
		if not event.pressed and mouse_active:
			reset()
			return true
	if event is InputEventMouseMotion and mouse_active:
		update_axis(event.position)
		return true
	return false

func update_axis(global_cursor: Vector2) -> void:
	var local := global_cursor-global_position
	var direction := (local-active_origin)/(minf(size.x,size.y)*.33)
	axis = direction.limit_length(1.0)
	if axis.length()<.10:
		axis = Vector2.ZERO
	queue_redraw()
