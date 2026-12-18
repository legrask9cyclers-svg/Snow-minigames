extends RefCounted
## In-process matchmaking and authoritative fishing simulation. This type is
## used unchanged by the dedicated server and the accelerated socket tests.
const Fishing = preload("res://core/fishing.gd")
const Tournament = preload("res://core/tournament.gd")
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const MAX_PLAYERS := 5
const LOBBY_MS := 10000
const ROUND_MS := int(Tournament.DURATION * 1000.0)
const HZ := 60
const MAX_CONNECTIONS := 128
const MAX_MESSAGES_PER_SECOND := 60
const SNAPSHOT_MS := 100

var _listener := TCPServer.new()
var _crypto := Crypto.new()
var _clients := {}
var _rooms := {}
var _next_id := 1
var _now := 0

func listen(port := 24573, bind_ip := "127.0.0.1") -> Error:
	if port < 1 or port > 65535 or not bind_ip.is_valid_ip_address():
		return ERR_INVALID_PARAMETER
	return _listener.listen(port, bind_ip)

func stop() -> void:
	_listener.stop()
	for client: Dictionary in _clients.values():
		client.ws.close()
	_clients.clear()
	_rooms.clear()

func poll(now_ms: int) -> void:
	_now = now_ms
	# Charge elapsed time to the previous input before accepting new events.
	# No client event received on or after the whistle can change a result.
	for room: Dictionary in _rooms.values():
		if room.playing:
			_advance(room)
		elif room.starts_at > 0 and _now >= room.starts_at:
			_start(room)
	while _listener.is_connection_available() and _clients.size() < MAX_CONNECTIONS:
		var tcp := _listener.take_connection()
		tcp.set_no_delay(true)
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = 4096
		ws.outbound_buffer_size = 512 * 1024
		ws.max_queued_packets = 64
		if ws.accept_stream(tcp) != OK:
			continue
		_clients[_next_id] = {"id":_next_id, "ws":ws, "room":"", "name":"",
			"deadline":_now+10000, "ping":_now+5000, "closing":false, "messages":0, "reset":_now+1000}
		_next_id += 1
	for client: Dictionary in _clients.values():
		_poll_client(client)

func _poll_client(client: Dictionary) -> void:
	var ws: WebSocketPeer = client.ws
	ws.poll()
	if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED or _now >= client.deadline:
		_depart(client)
		_clients.erase(client.id)
		return
	if client.closing or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if _now >= client.reset:
		client.reset = _now+1000
		client.messages = 0
	while not client.closing and ws.get_available_packet_count() > 0:
		var bytes := ws.get_packet()
		client.messages += 1
		if bytes.size() > 512 or not ws.was_string_packet() or client.messages > MAX_MESSAGES_PER_SECOND:
			return _reject(client, "Match input limit exceeded.")
		var data: Variant = JSON.parse_string(bytes.get_string_from_utf8())
		if not data is Dictionary:
			return _reject(client, "Invalid match message.")
		if client.room.is_empty():
			_register(client, data)
		elif data.get("op") == "pong":
			client.deadline = _now+20000
		elif data.get("op") == "start":
			var room: Dictionary = _rooms[client.room]
			if not room.private or room.ids[0] != client.id:
				return _reject(client, "Only the private room creator may start play.")
			if not room.playing and room.ids.size() >= 2:
				_start(room)
		elif data.get("op") == "button" and data.size() == 2 and data.get("down") is bool:
			var room: Dictionary = _rooms[client.room]
			if room.playing:
				room.games[room.ids.find(client.id)].set_pressed(data.down)
		else:
			return _reject(client, "Only button input is accepted during play.")
	if not client.closing and not client.room.is_empty() and _now >= client.ping:
		client.ping = _now+5000
		_send(client, {"op":"ping"})

func _register(client: Dictionary, data: Dictionary) -> void:
	if data.get("op") != "join" or data.get("v") != 1 or data.get("kind") not in ["create","join","public"]:
		return _reject(client, "Incompatible match request.")
	if not data.get("name") is String or not data.get("code") is String or data.get("mode") not in Tournament.MODES:
		return _reject(client, "Check the display name and match rules.")
	var nickname: String = data.name.strip_edges()
	if nickname.is_empty() or nickname.length() > 24 or nickname != nickname.strip_escapes():
		return _reject(client, "Choose a name from 1 to 24 printable characters.")
	var key := ""
	if data.kind == "join":
		key = data.code.strip_edges().to_upper()
		if not _rooms.has(key) or not _rooms[key].private or _rooms[key].playing:
			return _reject(client, "Invite unavailable. Check the code or ask for a new room.")
	elif data.kind == "public":
		for room: Dictionary in _rooms.values():
			if not room.private and not room.playing and room.mode == data.mode:
				key = room.key
				break
	if key.is_empty():
		key = _invite()
		_rooms[key] = {"key":key, "private":data.kind == "create", "mode":data.mode,
			"ids":[], "names":[], "playing":false, "starts_at":0, "games":[]}
	var target: Dictionary = _rooms[key]
	if target.ids.size() >= MAX_PLAYERS:
		return _reject(client, "Room full.")
	var used := {}
	for display: String in target.names:
		used[display.to_lower()] = true
	var suffix := 2
	var unique := nickname
	while used.has(unique.to_lower()):
		unique = nickname.left(20)+" (%d)" % suffix
		suffix += 1
	client.name = unique
	client.room = key
	client.deadline = _now+20000
	target.ids.append(client.id)
	target.names.append(unique)
	_lobby(target)
	if not target.private and target.ids.size() == MAX_PLAYERS:
		_start(target)

func _invite() -> String:
	while true:
		var key := ""
		for byte in _crypto.generate_random_bytes(6):
			key += CODE_CHARS[byte % CODE_CHARS.length()]
		if key.length() == 6 and not _rooms.has(key):
			return key
	return ""

func _lobby(room: Dictionary) -> void:
	if room.private or room.ids.size() < 2:
		room.starts_at = 0
	elif room.starts_at == 0:
		room.starts_at = _now+LOBBY_MS
	_broadcast(room, {"op":"lobby", "names":room.names, "code":room.key if room.private else ""})

func _start(room: Dictionary) -> void:
	room.playing = true
	room.started = _now
	room.ticks = 0
	room.next_state = _now
	room.last_counts = []
	var seed_value := _crypto.generate_random_bytes(4).decode_u32(0)
	for seat in room.ids.size():
		var game := Fishing.new()
		game.start(seed_value)
		room.games.append(game)
		room.last_counts.append(-1)
		_send(_clients[room.ids[seat]], {"op":"start", "mode":room.mode, "names":room.names, "seat":seat})
	_advance(room)

func _advance(room: Dictionary) -> void:
	var elapsed := mini(ROUND_MS, _now-room.started)
	var due := floori(float(elapsed)*HZ/1000.0)
	while room.ticks < due:
		for game in room.games:
			game.advance(1.0/HZ)
		room.ticks += 1
	if _now < room.next_state and elapsed < ROUND_MS:
		return
	room.next_state = _now+SNAPSHOT_MS
	var states := []
	for seat in room.games.size():
		var state: Dictionary = room.games[seat].snapshot()
		# WebSocket delivery is ordered and reliable. Avoid repeating five
		# growing catch lists ten times per second on a phone connection.
		if elapsed < ROUND_MS and room.last_counts[seat] == state.fish.size():
			state.erase("fish")
		else:
			room.last_counts[seat] = state.fish.size()
		states.append(state)
	_broadcast(room, {"op":"state", "states":states, "remaining":float(ROUND_MS-elapsed)/1000.0})
	if elapsed == ROUND_MS:
		_close_room(room, {"op":"result", "rows":Tournament.rank(room.names,states,room.mode)})

func _send(client: Dictionary, message: Dictionary) -> void:
	if client.ws.send_text(JSON.stringify(message)) != OK:
		client.deadline = _now

func _broadcast(room: Dictionary, message: Dictionary) -> void:
	var payload := JSON.stringify(message)
	for id: int in room.ids:
		var client: Dictionary = _clients[id]
		if client.ws.send_text(payload) != OK:
			client.deadline = _now

func _retire(client: Dictionary) -> void:
	client.closing = true
	client.room = ""
	client.deadline = _now+2000

func _close_room(room: Dictionary, message: Dictionary) -> void:
	_broadcast(room,message)
	for id: int in room.ids:
		_retire(_clients[id])
	_rooms.erase(room.key)

func _depart(client: Dictionary) -> void:
	if client.room.is_empty():
		return
	var room: Dictionary = _rooms[client.room]
	var seat: int = room.ids.find(client.id)
	room.ids.remove_at(seat)
	room.names.remove_at(seat)
	client.room = ""
	if room.ids.is_empty():
		_rooms.erase(room.key)
	elif room.playing:
		_close_room(room, {"op":"error","message":"A player left. The tournament has ended without a ranking."})
	elif room.private and seat == 0:
		_close_room(room, {"op":"error","message":"The room creator left. Ask for a new invite."})
	else:
		_lobby(room)

func _reject(client: Dictionary, message: String) -> void:
	_depart(client)
	_send(client, {"op":"error", "message":message})
	_retire(client)
