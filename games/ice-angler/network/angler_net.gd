extends Node
## One human seat in a dedicated Ice Angler room. Only button transitions
## travel upstream once the seat is reserved. The server owns every catch.
signal lobby_changed(names: Array, code: String)
signal round_started(mode: String, names: Array, seat: int)
signal state_changed(states: Array, remaining: float)
signal finished(rows: Array)
signal failed(message: String)

var _socket: WebSocketPeer
var _hello: Dictionary
var _last_rx := 0
var _playing := false
var _pressed := false
var _catches := []

func connect_game(url: String, nickname: String, kind: String, mode: String, code: String) -> void:
	leave_game()
	var endpoint := url.strip_edges()
	var display := nickname.strip_edges()
	if not (endpoint.begins_with("ws://") or endpoint.begins_with("wss://")):
		return _fail("Enter a ws:// or wss:// server address.")
	if display.is_empty() or display.length() > 24:
		return _fail("Choose a name from 1 to 24 characters.")
	_hello = {"op":"join", "v":1, "name":display, "kind":kind, "mode":mode, "code":code.strip_edges().to_upper()}
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 512 * 1024
	_last_rx = Time.get_ticks_msec()
	if _socket.connect_to_url(endpoint) != OK:
		_fail("Could not open the match server. Check the address.")

func leave_game() -> void:
	if _socket:
		_socket.close()
	_socket = null
	_hello = {}
	_playing = false
	_pressed = false
	_catches.clear()

func set_pressed(pressed: bool) -> void:
	if not _playing or _pressed == pressed:
		return
	_pressed = pressed
	_send({"op":"button", "down":pressed})

func start_private() -> void:
	if _socket and not _playing and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_send({"op":"start"})

func _exit_tree() -> void:
	leave_game()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_pressed(false)

func _fail(message: String) -> void:
	leave_game()
	failed.emit(message)

func _send(data: Dictionary) -> void:
	if not _socket or _socket.send_text(JSON.stringify(data)) != OK:
		_fail("Could not send to the match server.")

func _process(_delta: float) -> void:
	var current := _socket
	if not current:
		return
	current.poll()
	if current.get_ready_state() == WebSocketPeer.STATE_OPEN and not _hello.is_empty():
		_send(_hello)
		_hello = {}
	while current == _socket and current.get_available_packet_count() > 0:
		var packet := current.get_packet()
		if not current.was_string_packet() or packet.size() > 262144:
			return _fail("Invalid match server packet.")
		_last_rx = Time.get_ticks_msec()
		var data: Variant = JSON.parse_string(packet.get_string_from_utf8())
		if not data is Dictionary:
			return _fail("Invalid match server response.")
		_receive(data)
	if current != _socket:
		return
	if current.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_fail("Disconnected from the match server.")
	elif Time.get_ticks_msec() - _last_rx > 15000:
		_fail("No response from the match server. Check your connection.")

func _receive(data: Dictionary) -> void:
	const INVALID := "Invalid match server response."
	match data.get("op"):
		"lobby":
			if _playing or not _valid_names(data.get("names")) or not data.get("code") is String:
				return _fail(INVALID)
			lobby_changed.emit(data.names, data.code)
		"start":
			if _playing or not _valid_names(data.get("names")) or data.names.size() < 2:
				return _fail(INVALID)
			if data.get("mode") not in ["count","weight","value"] or not _integer(data.get("seat"),data.names.size()-1):
				return _fail(INVALID)
			_catches.resize(data.names.size())
			_playing = true
			round_started.emit(data.mode, data.names, int(data.seat))
		"state":
			if not _playing or not data.get("states") is Array or data.states.size() != _catches.size() or not _range(data.get("remaining"),120):
				return _fail(INVALID)
			for seat in data.states.size():
				var state: Variant = data.states[seat]
				if not state is Dictionary or not state.get("phase") is String or not _range(state.get("tension"),1) or not _range(state.get("progress"),1):
					return _fail(INVALID)
				if state.has("fish"):
					if not _restore_catch_units(state.fish):
						return _fail(INVALID)
					_catches[seat] = state.fish
				elif _catches[seat] == null:
					return _fail(INVALID)
				else:
					state.fish = _catches[seat]
			state_changed.emit(data.states, data.remaining)
		"result":
			if not _playing or not data.get("rows") is Array or data.rows.size() != _catches.size():
				return _fail(INVALID)
			for row: Variant in data.rows:
				if not row is Dictionary or not row.get("name") is String or not _restore_catch_units(row.get("fish")):
					return _fail(INVALID)
				if not _integer(row.get("seat"),_catches.size()-1) or not _integer(row.get("rank"),_catches.size()) or not _integer(row.get("score"),100000000):
					return _fail(INVALID)
				row.seat = int(row.seat)
				row.rank = int(row.rank)
				row.score = int(row.score)
			leave_game()
			finished.emit(data.rows)
		"error":
			_fail(data.message.left(140) if data.get("message") is String else INVALID)
		"ping":
			_send({"op":"pong"})
		_:
			_fail("Unexpected match server message.")

func _valid_names(names: Variant) -> bool:
	return names is Array and names.size() in range(1,6) and names.all(func(n):return n is String and n.length() in range(1,25))

func _range(value: Variant, upper: float) -> bool:
	return (value is int or value is float) and value >= 0 and value <= upper

func _integer(value: Variant, upper: int) -> bool:
	return _range(value, upper) and value == int(value)

func _restore_catch_units(fish: Variant) -> bool:
	# Godot's JSON decoder represents all numbers as floats. Restore the
	# integer gram and cent contract used by offline play and ranking.
	if not fish is Array or fish.size() > 120:
		return false
	for item: Variant in fish:
		if not item is Dictionary or not item.get("species") is String or not _integer(item.get("grams"),1000000) or not _integer(item.get("cents"),10000000):
			return false
		item.grams = int(item.grams)
		item.cents = int(item.cents)
	return true
