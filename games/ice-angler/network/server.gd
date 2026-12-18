extends SceneTree
## Run with Godot 4.7 --headless --script res://network/server.gd
const Rooms = preload("res://network/rooms.gd")
var server := Rooms.new()

func _initialize() -> void:
	var address := OS.get_environment("ICE_ANGLER_BIND_IP").strip_edges()
	if address.is_empty():
		address = "127.0.0.1"
	var port_text := OS.get_environment("ICE_ANGLER_PORT")
	var port := 24573 if port_text.is_empty() else port_text.to_int()
	var error := server.listen(port, address)
	if error != OK:
		push_error("Could not listen at %s:%d (%s)." % [address, port, error_string(error)])
		quit(1)
		return
	Engine.max_fps = 120
	print("Ice Angler match server listening on %s:%d" % [address,port])

func _process(_delta: float) -> bool:
	server.poll(Time.get_ticks_msec())
	return false

func _finalize() -> void:
	server.stop()
