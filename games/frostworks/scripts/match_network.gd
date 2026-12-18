class_name SnowmanMatchNetwork
extends Node
## Native ENet and WebSocket host/join lobby. One host owns the roster, round clock and ranking.
## A client supplies only its finished build facts; the host applies the shared rubric.

signal lobby_changed(players: Array, capacity: int)
signal match_started(duration_seconds: float)
signal countdown_changed(seconds_left: float)
signal results_ready(results: Array)
signal submission_accepted
signal network_error(message: String)
signal match_aborted(message: String)

const Builder = preload("res://scripts/snowman_builder.gd")
const Judge = preload("res://scripts/round_judge.gd")
const DesignJudge = preload("res://scripts/ai_judge_adapter.gd")
const DEFAULT_PORT := 24571
const QUICK_CAPACITY := 4
const GRAND_CAPACITY := 12
const DEFAULT_DURATION := 82.0
const SUBMISSION_GRACE_MS := 10000
const REGISTER_GRACE_MS := 8000
const TRANSPORT_ENET := "enet"
const TRANSPORT_WEBSOCKET := "websocket"

enum Phase { IDLE, CONNECTING, LOBBY, BUILDING, SCORING, JUDGING, FINISHED, ABORTED }

var _peer: MultiplayerPeer
var _transport := ""
var _server := false
var _phase := Phase.IDLE
var _capacity := 0
var _duration := DEFAULT_DURATION
var _display_name := ""
var _players := {}
var _pending := {}
var _submissions := {}
var _results: Array = []
var _deadline_ms := 0
var _next_sync_ms := 0
var _seconds_left := 0.0
var _last_countdown := -1
var _submitted_local := false
var _session_serial := 0
var _judge_endpoint := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_match(capacity: int, display_name: String, port := DEFAULT_PORT, duration_seconds := DEFAULT_DURATION, transport := TRANSPORT_ENET, bind_address := "*") -> Error:
	if capacity != QUICK_CAPACITY and capacity != GRAND_CAPACITY:
		return ERR_INVALID_PARAMETER
	if port < 1 or port > 65535 or not is_finite(duration_seconds) or duration_seconds < 1.0 or duration_seconds > 300.0:
		return ERR_INVALID_PARAMETER
	if transport != TRANSPORT_ENET and transport != TRANSPORT_WEBSOCKET:
		return ERR_INVALID_PARAMETER
	if bind_address != "*" and not bind_address.is_valid_ip_address():
		return ERR_INVALID_PARAMETER
	if OS.has_feature("web"):
		network_error.emit("Browser players join a WebSocket match. Run the host on desktop.")
		return ERR_UNAVAILABLE
	var name := _clean_name(display_name)
	if name.is_empty():
		network_error.emit("Choose a display name.")
		return ERR_INVALID_PARAMETER
	leave_match()
	var peer: MultiplayerPeer
	var error: Error
	if transport == TRANSPORT_WEBSOCKET:
		var websocket := WebSocketMultiplayerPeer.new()
		error = websocket.create_server(port,bind_address)
		peer = websocket
	else:
		var enet := ENetMultiplayerPeer.new()
		enet.set_bind_ip(bind_address)
		error = enet.create_server(port, capacity - 1)
		peer = enet
	if error != OK:
		var protocol := "TCP/WebSocket" if transport == TRANSPORT_WEBSOCKET else "UDP"
		network_error.emit("Could not host on %s port %d." % [protocol,port])
		return error
	_peer = peer
	_transport = transport
	_server = true
	_phase = Phase.LOBBY
	_capacity = capacity
	_duration = duration_seconds
	_judge_endpoint = DesignJudge.configured_endpoint()
	multiplayer.multiplayer_peer = peer
	_players[1] = {"id":1,"name":name}
	_publish_lobby()
	return OK

func join_match(address: String, display_name: String, port := DEFAULT_PORT) -> Error:
	var name := _clean_name(display_name)
	var endpoint := address.strip_edges()
	var lower := endpoint.to_lower()
	var use_websocket := lower.begins_with("ws://") or lower.begins_with("wss://")
	if endpoint.is_empty() or name.is_empty() or (not use_websocket and (port < 1 or port > 65535)):
		network_error.emit("Enter a host address or WebSocket URL and a display name.")
		return ERR_INVALID_PARAMETER
	if not use_websocket and (OS.has_feature("web") or "://" in endpoint):
		network_error.emit("Browser and URL joins require a ws:// or wss:// WebSocket endpoint.")
		return ERR_INVALID_PARAMETER
	leave_match()
	var peer: MultiplayerPeer
	var error: Error
	if use_websocket:
		var websocket := WebSocketMultiplayerPeer.new()
		# Use Godot's normal certificate verification for secure wss:// endpoints.
		error = websocket.create_client(endpoint)
		peer = websocket
	else:
		var enet := ENetMultiplayerPeer.new()
		error = enet.create_client(endpoint,port)
		peer = enet
	if error != OK:
		network_error.emit("Could not connect to the named WebSocket host." if use_websocket else "Could not connect to the named host.")
		return error
	_peer = peer
	_transport = TRANSPORT_WEBSOCKET if use_websocket else TRANSPORT_ENET
	_phase = Phase.CONNECTING
	_display_name = name
	_deadline_ms = Time.get_ticks_msec()+REGISTER_GRACE_MS
	multiplayer.multiplayer_peer = peer
	lobby_changed.emit([],0)
	return OK

func leave_match() -> void:
	var had_session := _phase != Phase.IDLE
	_reset_session()
	if had_session:
		lobby_changed.emit([],0)

func _reset_session() -> void:
	# Clear the state before closing, because close/disconnect can fire signals.
	_session_serial += 1
	_phase = Phase.IDLE
	_server = false
	if is_instance_valid(_peer):
		_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_peer = null
	_transport = ""
	_capacity = 0
	_players.clear()
	_pending.clear()
	_submissions.clear()
	_results.clear()
	_deadline_ms = 0
	_next_sync_ms = 0
	_seconds_left = 0.0
	_last_countdown = -1
	_submitted_local = false
	_judge_endpoint = ""

func is_host() -> bool:
	return _server

func is_in_lobby() -> bool:
	return _phase == Phase.CONNECTING or _phase == Phase.LOBBY

func is_active_match() -> bool:
	return _phase == Phase.BUILDING or _phase == Phase.SCORING or _phase == Phase.JUDGING

func get_player_id() -> int:
	return 0 if _phase == Phase.IDLE else multiplayer.get_unique_id()

func get_seconds_left() -> float:
	return _seconds_left

func get_players() -> Array:
	return _players.values().duplicate(true)

func get_capacity() -> int:
	return _capacity

func get_transport() -> String:
	return _transport

func _clean_name(value: String) -> String:
	var name := value.strip_edges().substr(0,24)
	for index in name.length():
		if name.unicode_at(index) < 32 or name.unicode_at(index) == 127:
			return ""
	return name

func _unique_name(name: String) -> String:
	var used: Array[String] = []
	for row: Dictionary in _players.values():
		used.append(String(row.name).to_lower())
	var candidate := name
	var number := 2
	while candidate.to_lower() in used:
		candidate = "%s (%d)" % [name,number]
		number += 1
	return candidate

func _on_peer_connected(id: int) -> void:
	if not _server:
		return
	# WebSocket's server constructor has no client-capacity parameter. Count
	# unregistered connections as reserved seats, exactly as ENet's socket does.
	if _phase != Phase.LOBBY or _players.size()+_pending.size() >= _capacity:
		_peer.disconnect_peer(id)
		return
	_pending[id] = Time.get_ticks_msec()+REGISTER_GRACE_MS

func _on_connected() -> void:
	if _phase == Phase.CONNECTING:
		_register_name.rpc_id(1,_display_name)

func _on_connection_failed() -> void:
	if _phase != Phase.IDLE:
		_reset_session()
		network_error.emit("Connection failed. Check the host address and port, then retry.")

func _on_server_disconnected() -> void:
	if _phase == Phase.IDLE:
		return
	var was_finished := _phase == Phase.FINISHED or _phase == Phase.ABORTED
	_reset_session()
	if not was_finished:
		match_aborted.emit("The host disconnected. This match has ended.")

func _on_peer_disconnected(id: int) -> void:
	if not _server:
		return
	_pending.erase(id)
	if not _players.has(id):
		return
	var name: String = _players[id].name
	_players.erase(id)
	if _phase == Phase.LOBBY:
		_publish_lobby()
	elif is_active_match():
		_abort("%s disconnected. The full-human match has ended." % name)

@rpc("any_peer", "call_remote", "reliable")
func _register_name(value: String) -> void:
	if not _server or _phase != Phase.LOBBY:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not _pending.has(sender) or _players.has(sender):
		return
	var name := _clean_name(value)
	if name.is_empty() or _players.size() >= _capacity:
		_pending.erase(sender)
		_peer.disconnect_peer(sender)
		return
	_pending.erase(sender)
	_players[sender] = {"id":sender,"name":_unique_name(name)}
	_publish_lobby()
	if _players.size() == _capacity:
		_start_match()

func _publish_lobby() -> void:
	var rows := get_players()
	lobby_changed.emit(rows,_capacity)
	if _server and not multiplayer.get_peers().is_empty():
		_receive_lobby.rpc(rows,_capacity)

@rpc("authority", "call_remote", "reliable")
func _receive_lobby(rows: Array, capacity: int) -> void:
	if _server or (_phase != Phase.CONNECTING and _phase != Phase.LOBBY):
		return
	_players.clear()
	for row: Dictionary in rows:
		_players[int(row.id)] = row
	_capacity = capacity
	if _players.has(multiplayer.get_unique_id()):
		_phase = Phase.LOBBY
		_deadline_ms = 0
	lobby_changed.emit(get_players(),capacity)

func _start_match() -> void:
	_peer.refuse_new_connections = true
	_submissions.clear()
	_results.clear()
	_receive_start.rpc(_duration)
	_begin_build(_duration)

@rpc("authority", "call_remote", "reliable")
func _receive_start(duration: float) -> void:
	if not _server and _phase == Phase.LOBBY:
		_begin_build(duration)

func _begin_build(duration: float) -> void:
	_phase = Phase.BUILDING
	_duration = duration
	_seconds_left = duration
	_deadline_ms = Time.get_ticks_msec()+roundi(duration*1000.0)
	_next_sync_ms = 0
	_last_countdown = -1
	_submitted_local = false
	match_started.emit(duration)
	_emit_countdown()

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _phase == Phase.CONNECTING and now >= _deadline_ms:
		_on_connection_failed()
	if _server and _phase == Phase.LOBBY:
		for id: int in _pending.keys():
			if now >= _pending[id]:
				_pending.erase(id)
				_peer.disconnect_peer(id)
	if _phase == Phase.BUILDING:
		_seconds_left = maxf(0.0,float(_deadline_ms-now)/1000.0)
		if _server and now >= _next_sync_ms:
			_next_sync_ms = now+500
			_sync_clock.rpc(_seconds_left)
		if _server and _seconds_left <= 0.0:
			_receive_scoring.rpc()
			_enter_scoring()
		else:
			_emit_countdown()
	elif _server and _phase == Phase.SCORING:
		if now >= _deadline_ms:
			_abort("A player did not submit a valid snowman in time. The match was not ranked.")

func _emit_countdown() -> void:
	var second := ceili(_seconds_left)
	if second != _last_countdown:
		_last_countdown = second
		countdown_changed.emit(_seconds_left)

@rpc("authority", "call_remote", "reliable")
func _sync_clock(seconds: float) -> void:
	if not _server and _phase == Phase.BUILDING:
		_deadline_ms = mini(_deadline_ms,Time.get_ticks_msec()+roundi(maxf(0.0,seconds)*1000.0))

@rpc("authority", "call_remote", "reliable")
func _receive_scoring() -> void:
	if not _server and _phase == Phase.BUILDING:
		_enter_scoring()

func _enter_scoring() -> void:
	_phase = Phase.SCORING
	_seconds_left = 0.0
	_deadline_ms = Time.get_ticks_msec()+SUBMISSION_GRACE_MS
	_emit_countdown()
	if _server:
		_finish_if_complete()

func submit_result(payload: Dictionary) -> bool:
	if not is_active_match() or _submitted_local:
		return false
	var build := validate_snapshot(payload)
	if build.is_empty():
		network_error.emit("The snowman result was invalid.")
		return false
	_submitted_local = true
	if _server:
		_accept_result(1,build)
		submission_accepted.emit()
	else:
		_submit_remote.rpc_id(1,build)
	return true

@rpc("any_peer", "call_remote", "reliable")
func _submit_remote(payload: Dictionary) -> void:
	if not _server or not is_active_match():
		return
	var sender := multiplayer.get_remote_sender_id()
	if not _players.has(sender) or _submissions.has(sender):
		return
	var build := validate_snapshot(payload)
	if build.is_empty():
		_result_rejected.rpc_id(sender)
		return
	_ack_result.rpc_id(sender)
	_accept_result(sender,build)

@rpc("authority", "call_remote", "reliable")
func _ack_result() -> void:
	submission_accepted.emit()

@rpc("authority", "call_remote", "reliable")
func _result_rejected() -> void:
	_submitted_local = false
	network_error.emit("The host rejected an invalid snowman result.")

func _accept_result(id: int, build: Dictionary) -> void:
	_submissions[id] = build
	if _phase == Phase.SCORING:
		_finish_if_complete()

func _finish_if_complete() -> void:
	if _phase != Phase.SCORING or _submissions.size() != _capacity:
		return
	var standings: Array = []
	for id: int in _players:
		var build: Dictionary = _submissions[id]
		var result := Judge.evaluate(build)
		standings.append({"id":id,"name":_players[id].name,"build":build,"score":result.total,"judge":result})
	if not _judge_endpoint.is_empty():
		_phase = Phase.JUDGING
		var session := _session_serial
		var adapter := DesignJudge.new()
		add_child(adapter)
		standings = await adapter.evaluate_standings(standings,_judge_endpoint)
		adapter.queue_free()
		if session != _session_serial or _phase != Phase.JUDGING:
			return
	_publish_results(standings)

func _publish_results(standings: Array) -> void:
	standings.sort_custom(_higher_rank)
	for index in standings.size():
		standings[index].rank = index+1
	Judge.award_best_in_show(standings)
	_phase = Phase.FINISHED
	_results = standings
	_receive_results.rpc(standings)
	results_ready.emit(_results.duplicate(true))

static func _higher_rank(a: Dictionary, b: Dictionary) -> bool:
	if a.score != b.score:
		return a.score > b.score
	for category in ["Shape","Balance","Finish","Design","Size"]:
		if a.judge.scores[category] != b.judge.scores[category]:
			return a.judge.scores[category] > b.judge.scores[category]
	return int(a.id) < int(b.id)

@rpc("authority", "call_remote", "reliable")
func _receive_results(standings: Array) -> void:
	if not _server and is_active_match():
		_phase = Phase.FINISHED
		_results = standings
		results_ready.emit(_results.duplicate(true))

func _abort(message: String) -> void:
	_phase = Phase.ABORTED
	_seconds_left = 0.0
	if _server:
		_receive_abort.rpc(message)
	match_aborted.emit(message)

@rpc("authority", "call_remote", "reliable")
func _receive_abort(message: String) -> void:
	if not _server and _phase != Phase.IDLE:
		_abort(message)

## Copy only validated gameplay facts. Never trust client-provided score/rank.
func validate_snapshot(payload: Dictionary) -> Dictionary:
	if payload.size() != (6 if payload.has("arm_variants") else 5) or not payload.get("balls") is Array or not payload.get("decorations") is Array:
		return {}
	var rows: Array = payload.balls
	var ids: Array = payload.decorations
	if rows.size() > Builder.MAX_BALLS or ids.size() > Builder.DECORATIONS.size():
		return {}
	var palette: Variant = payload.get("palette")
	var yaw: Variant = payload.get("yaw")
	var height: Variant = payload.get("height")
	if not palette is int or palette < 0 or palette >= Builder.PALETTES.size() or not _valid_number(yaw,0.0,TAU) or not _valid_number(height,0.0,16.0):
		return {}
	var arm_variants: Variant = payload.get("arm_variants", {"left":0,"right":16})
	if not arm_variants is Dictionary or arm_variants.size() != 2:
		return {}
	for side in ["left", "right"]:
		var index: Variant = arm_variants.get(side)
		if not index is int or index < 0 or index > 31:
			return {}
	var balls: Array = []
	var y := 0.0
	var expected_height := 0.0
	for item: Variant in rows:
		if not item is Dictionary or item.size() != 3:
			return {}
		var radius: Variant = item.get("radius")
		var squash: Variant = item.get("squash")
		var offset: Variant = item.get("offset")
		if not _valid_number(radius,Builder.MIN_RADIUS,Builder.MAX_RADIUS) or not _valid_number(squash,.76,1.24) or not offset is Array or offset.size() != 2:
			return {}
		if not _valid_number(offset[0],-.35,.35) or not _valid_number(offset[1],-.35,.35):
			return {}
		var placement := Vector2(float(offset[0]),float(offset[1]))
		if placement.length() > Builder.PLACEMENT_REACH*.13+.0001 or (balls.is_empty() and not placement.is_zero_approx()):
			return {}
		var half_height := float(radius)*float(squash)
		expected_height = y+half_height*2.0
		y += half_height*2.0-float(radius)*.12
		balls.append({"radius":float(radius),"squash":float(squash),"offset":[placement.x,placement.y]})
	if absf(float(height)-expected_height) > .002:
		return {}
	var decorations: Array[String] = []
	for value: Variant in ids:
		if not value is String and not value is StringName:
			return {}
		var id := StringName(value)
		if id not in Builder.DECORATIONS or String(id) in decorations or balls.size() < Builder.needs_balls(id):
			return {}
		decorations.append(String(id))
	if "left_arm" in decorations and "right_arm" in decorations and arm_variants.left == arm_variants.right:
		return {}
	return {"balls":balls,"decorations":decorations,"palette":palette,"yaw":float(yaw),"height":expected_height,"arm_variants":{"left":arm_variants.left,"right":arm_variants.right}}

static func _valid_number(value: Variant, minimum: float, maximum: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and float(value)>=minimum and float(value)<=maximum
