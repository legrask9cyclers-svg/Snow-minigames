extends SceneTree
## Host the real game scene; separately connected loopback test clients
## exercise its lobby signal, authoritative timer, ranked result scene and export.
const Network = preload("res://scripts/match_network.gd")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, label: String) -> void:
	if not value:
		failures.append(label)
		push_error(label)

func wait_for(predicate: Callable, timeout_ms: int) -> bool:
	var end := Time.get_ticks_msec()+timeout_ms
	while Time.get_ticks_msec()<end:
		if predicate.call(): return true
		await create_timer(.025).timeout
	return predicate.call()

func run() -> void:
	if not OS.get_user_data_dir().contains("snowman-ui-net-godot-appdata"):
		quit(1)
		return
	var capacity := OS.get_environment("FROSTWORKS_QA_CAPACITY").to_int()
	if capacity not in [4,12]:
		capacity = 4
	var port := 24695 if capacity==4 else 24696
	var host_branch := Node.new()
	host_branch.name = "HostBranch"
	root.add_child(host_branch)
	set_multiplayer(SceneMultiplayer.new(),host_branch.get_path())
	var game: Node3D = load("res://yard.tscn").instantiate()
	host_branch.add_child(game)
	var host: Node = game.network
	var peers: Array[Node] = []
	for i in range(capacity-1):
		var branch := Node.new()
		branch.name = "GuestBranch%d" % i
		root.add_child(branch)
		set_multiplayer(SceneMultiplayer.new(),branch.get_path())
		var pretend_scene := Node.new()
		pretend_scene.name = "Frostworks"
		branch.add_child(pretend_scene)
		var peer := Network.new()
		peer.name = "MatchNetwork"
		pretend_scene.add_child(peer)
		peers.append(peer)
	game.open_lobby()
	check(host.host_match(capacity,"Host Player",port,3.0,Network.TRANSPORT_ENET,"127.0.0.1")==OK,"Real scene hosts")
	for i in range(capacity-2):
		check(peers[i].join_match("127.0.0.1","Guest%d" % i,port)==OK,"Guest connects")
	check(await wait_for(func(): return host.get_players().size()==capacity-1,8000),"All but one seat is filled")
	check(game.lobby_panel.visible and not game.online_mode,"Partial lobby keeps practice inactive")
	check(peers[-1].join_match("127.0.0.1","Guest%d" % (capacity-2),port)==OK,"Final guest joins")
	check(await wait_for(func(): return game.online_mode and not game.lobby_panel.visible,8000),"Full roster starts real build scene")
	for peer: Node in peers:
		var fixture := {"balls":[{"radius":.6,"squash":1.0,"offset":[0.0,0.0]}],"decorations":[],"palette":0,"yaw":0.0,"height":1.2}
		check(peer.submit_result(fixture),"Each connected test client submits")
	check(await wait_for(func(): return game.finale.standings.size()==capacity,9000),"Authoritative timer submits host and displays the full finale")
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://last_match_results.json"))
	check(report is Dictionary and report.contestants.size()==capacity,"Actual host result JSON exported")
	if report is Dictionary:
		for row: Dictionary in report.contestants:
			check(row.has("rank") and row.has("source") and row.has("scores") and not row.has("id"),"Result export excludes network IDs")
	for peer: Node in peers:
		peer.leave_match()
	host.leave_match()
	print("SNOWMAN UI NET ",capacity," seats, failures ",failures)
	quit(0 if failures.is_empty() else 1)
