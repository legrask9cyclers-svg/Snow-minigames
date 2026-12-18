extends SceneTree
## Test-only room for tools/browser_match.mjs. The last seat belongs to the
## unmodified Web export. All other seats run native loopback clients.
const Network = preload("res://scripts/match_network.gd")
const LOOPBACK := "127.0.0.1"
const PORT := 24571
var peers: Array[Node] = []
var reports: Array = []

func _initialize() -> void:
	run.call_deferred()

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func wait_for(predicate: Callable, seconds: int) -> bool:
	var deadline := Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await create_timer(.03).timeout
	return predicate.call()

func make_peer(index: int) -> Node:
	var branch := Node.new()
	branch.name = "Native%d" % index
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(),branch.get_path())
	var scene := Node.new()
	scene.name = "Frostworks"
	branch.add_child(scene)
	var peer := Network.new()
	peer.name = "MatchNetwork"
	scene.add_child(peer)
	peer.network_error.connect(fail)
	peer.match_aborted.connect(fail)
	peer.results_ready.connect(func(rows: Array): reports.append(rows))
	peers.append(peer)
	return peer

func run() -> void:
	var capacity := OS.get_environment("FROSTWORKS_QA_CAPACITY").to_int()
	if not OS.get_user_data_dir().contains("snowman-browser-godot-appdata") or capacity not in [4,12] or not OS.get_environment("FROSTWORKS_JUDGE_URL").is_empty():
		return fail("Use an isolated offline browser test profile.")
	var host := make_peer(0)
	if host.host_match(capacity,"Native host",PORT,8.0,Network.TRANSPORT_WEBSOCKET,LOOPBACK)!=OK:
		return fail("Cannot bind browser test room on localhost.")
	for i in range(1,capacity-1):
		if make_peer(i).join_match("ws://%s:%d" % [LOOPBACK,PORT],"Native %d" % i)!=OK:
			return fail("Native registration failed.")
	if not await wait_for(func(): return host.get_players().size()==capacity-1,6):
		return fail("Native seats did not register.")
	print("WEB_ROOM_READY")
	if not await wait_for(func(): return host.is_active_match(),90):
		return fail("Browser did not join.")
	print("WEB_ROOM_STARTED")
	for i in peers.size():
		var radius := .4+.1*i
		var build := {"balls":[{"radius":radius,"squash":1.0,"offset":[0.0,0.0]}],"decorations":[],"palette":0,"yaw":0.0,"height":radius*2}
		if not peers[i].submit_result(build):
			return fail("Native submission failed.")
	if not await wait_for(func(): return reports.size()==peers.size(),24):
		return fail("Missing submissions or native results.")
	var expected := []
	var found_web := false
	for report: Array in reports:
		if report.size()!=capacity or report!=reports[0]:
			return fail("Divergent native standings.")
	for row: Dictionary in reports[0]:
		if row.name=="Player":
			found_web = row.build.palette==1
		expected.append({"name":row.name,"total":row.score,"rank":row.rank,"scores":row.judge.scores,"source":row.judge.source})
	if not found_web:
		return fail("Missing browser input in the host-validated snapshot.")
	print("WEB_ROOM_RESULTS ",JSON.stringify(expected))
	# Allow the WebSocket send queue to flush before closing the native host.
	await create_timer(2.0).timeout
	for peer: Node in peers:
		peer.leave_match()
	quit(0)
