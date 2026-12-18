extends SceneTree
## Loopback integration test: independent SceneMultiplayer branches with real
## ENet UDP and WebSocket TCP connections. No bots, UI, or external service.
const Network = preload("res://scripts/match_network.gd")
var sessions: Array = []
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures.append(message)
func build(radius: float) -> Dictionary:
	return {"balls":[{"radius":radius,"squash":1.0,"offset":[0.0,0.0]}],"decorations":[],"palette":0,"yaw":0.0,"height":2.0*radius}
func create_sessions(count: int) -> Array:
	var peers: Array = []
	for i in count:
		var branch := Node.new()
		branch.name="Peer%d" % sessions.size()
		root.add_child(branch)
		set_multiplayer(SceneMultiplayer.new(),branch.get_path())
		var node := Network.new()
		node.name="MatchNetwork"
		branch.add_child(node)
		peers.append(node)
		sessions.append(branch)
	return peers
func wait_for(predicate: Callable, milliseconds: int) -> bool:
	var until := Time.get_ticks_msec()+milliseconds
	while Time.get_ticks_msec()<until:
		if predicate.call():
			return true
		await create_timer(.015).timeout
	return predicate.call()
func endpoint(transport: String, port: int) -> String:
	return "ws://127.0.0.1:%d"%port if transport==Network.TRANSPORT_WEBSOCKET else "127.0.0.1"
func one_round(capacity: int, port: int, transport: String) -> void:
	var peers := create_sessions(capacity)
	var starts: Array = []
	var all_results: Dictionary = {}
	var clocks: Dictionary = {}
	for i in capacity:
		peers[i].match_started.connect(func(_duration:float): starts.append(i))
		peers[i].countdown_changed.connect(func(seconds:float): clocks[i] = seconds)
		peers[i].results_ready.connect(func(results:Array): all_results[i] = results)
	check(peers[0].host_match(capacity,"Player",port,1.0,transport,"127.0.0.1")==OK,"Host starts: %s"%transport)
	check(peers[0].get_transport()==transport,"Host selects the requested transport")
	for i in range(1,capacity-1):
		check(peers[i].join_match(endpoint(transport,port),"Player",port)==OK,"Client begins joining")
		check(peers[i].get_transport()==transport,"Client detects the requested transport")
	check(await wait_for(func(): return peers[0].get_players().size()==capacity-1,4000),"Partial %d roster connects"%capacity)
	check(starts.is_empty() and peers[0].is_in_lobby(),"Partial lobby cannot start")
	check(peers[-1].join_match(endpoint(transport,port),"Player",port)==OK,"Last joins")
	check(await wait_for(func(): return starts.size()==capacity,5000),"All humans start %d-player match"%capacity)
	check(peers[0].get_players().size()==capacity and not peers[0].is_in_lobby(),"Exact capacity starts")
	var extra: Node = create_sessions(1)[0]
	extra.join_match(endpoint(transport,port),"Late guest",port)
	await create_timer(.15).timeout
	check(peers[0].get_players().size()==capacity and not extra.is_active_match(),"Full lobby excludes another connection")
	extra.leave_match()
	var seen := {}
	for row:Dictionary in peers[0].get_players():
		seen[row.name] = true
	check(seen.size()==capacity,"Duplicate names disambiguated")
	var tampered := build(1.0)
	tampered.height = 8.0
	check(peers[1].validate_snapshot(tampered).is_empty(),"Impossible height rejected")
	tampered = build(1.0)
	tampered.balls[0].offset=[.2,.1]
	check(peers[1].validate_snapshot(tampered).is_empty(),"Off-center first ball rejected")
	tampered = build(1.0)
	tampered.score=100
	check(peers[1].validate_snapshot(tampered).is_empty(),"Client score rejected")
	var legacy := peers[1].validate_snapshot(build(.5)) as Dictionary
	check(legacy.get("arm_variants")=={"left":0,"right":16},"Older snowmen retain distinct arm defaults")
	var branches := build(.5)
	branches.balls.append({"radius":.5,"squash":1.0,"offset":[0.0,0.0]})
	branches.height = 1.94
	branches.decorations = ["left_arm","right_arm"]
	branches.arm_variants = {"left":7,"right":23}
	var valid_branches := peers[1].validate_snapshot(branches) as Dictionary
	check(valid_branches.get("arm_variants")==branches.arm_variants,"Selected sticks survive authoritative validation")
	branches.arm_variants.right = 7
	check(peers[1].validate_snapshot(branches).is_empty(),"Identical installed sticks rejected")
	branches.arm_variants.right = 32
	check(peers[1].validate_snapshot(branches).is_empty(),"Out-of-range stick rejected")
	for i in capacity:
		var radius:float = .32+float(i)*.1
		check(peers[i].submit_result(build(radius)),"Valid snapshot submitted")
		check(not peers[i].submit_result(build(radius)),"Duplicate submission rejected")
	check(await wait_for(func(): return all_results.size()==capacity,5000),"Every player receives ranks")
	check(all_results.size()==capacity,"Result count is full")
	if all_results.size()==capacity:
		var expected_source := OS.get_environment("FROSTWORKS_TEST_JUDGE_SOURCE")
		for i in capacity:
			var rows:Array=all_results[i]
			check(rows.size()==capacity and rows==all_results[0],"Consistent authoritative results")
			if rows.size()>0:
				check(rows[0].rank==1 and rows[-1].rank==capacity,"Sequential ranks")
			if not expected_source.is_empty():
				for standing: Dictionary in rows:
					check(standing.judge.source==expected_source,"Every result uses the same judging source")
		for i in capacity:
			check(is_zero_approx(float(clocks.get(i,-1.0))),"Every timer reaches zero")
	print("ROUND ",transport," ",capacity," players, ",starts.size()," starts, ",all_results.size()," rankings")
	for peer:Node in peers:
		peer.leave_match()
	await create_timer(.1).timeout
func disconnect_round(port: int, transport: String) -> void:
	var peers := create_sessions(4)
	var starts: Array = []
	var aborted: Array = []
	for i in peers.size():
		peers[i].match_started.connect(func(_duration:float): starts.append(i))
		peers[i].match_aborted.connect(func(_message:String): aborted.append(i))
	check(peers[0].host_match(4,"Host",port,10.0,transport,"127.0.0.1")==OK,"Disconnect test hosts")
	check(peers[1].join_match(endpoint(transport,port),"Guest A",port)==OK,"Guest joins")
	check(await wait_for(func():return peers[0].get_players().size()==2,3000),"Guest joined")
	peers[1].leave_match()
	check(await wait_for(func():return peers[0].get_players().size()==1,3000),"Prestart exit removes human seat")
	check(starts.is_empty(),"No match started")
	for i in range(1,4):
		check(peers[i].join_match(endpoint(transport,port),"Guest %d"%i,port)==OK,"Rejoin")
	check(await wait_for(func():return starts.size()==4,5000),"Refilled match starts")
	peers[1].leave_match()
	check(await wait_for(func():return aborted.size()>=3,5000),"All remaining humans see abort")
	print("DISCONNECT ",transport," ",aborted.size()," remaining peers notified")
	for peer:Node in peers:
		peer.leave_match()
func run() -> void:
	await one_round(4,24691,Network.TRANSPORT_ENET)
	await one_round(12,24692,Network.TRANSPORT_ENET)
	await disconnect_round(24693,Network.TRANSPORT_ENET)
	await one_round(4,24694,Network.TRANSPORT_WEBSOCKET)
	await one_round(12,24695,Network.TRANSPORT_WEBSOCKET)
	await disconnect_round(24696,Network.TRANSPORT_WEBSOCKET)
	print("MATCH_NET failures ",failures)
	quit(0 if failures.is_empty() else 1)
