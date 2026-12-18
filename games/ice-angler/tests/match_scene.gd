extends SceneTree
## Five actual game scenes on independent viewports, sharing only loopback sockets.
const Rooms = preload("res://network/rooms.gd")
const Rules = preload("res://core/tournament.gd")
const Lake = preload("res://lake.tscn")
const URL := "ws://127.0.0.1:24674"
var games := []
var server := Rooms.new()
var now := 100
var invitation := ""
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> bool:
	if not ok:
		failed=true
		push_error(detail)
	return ok

func pump() -> void:
	for cycle in 2:
		server.poll(now)
		for game in games:
			game.net._process(0.0)

func until(predicate: Callable, label: String) -> bool:
	for tick in 250:
		pump()
		if predicate.call(): return true
		await process_frame
	return check(false,label)

func play() -> void:
	for i in 5:
		var view := SubViewport.new()
		view.size=Vector2i(1280,720)
		view.own_world_3d=true
		root.add_child(view)
		var game := Lake.instantiate()
		view.add_child(game)
		games.append(game)
		game.net.set_process(false)
		game.nickname.text="Tester %d"%i
		game.endpoint.text=URL
		if i==0:
			game.net.lobby_changed.connect(func(_names,code):invitation=code)
			game.choose("create")
			game.enter("weight")
			if not await until(func():return invitation!="","Private code shown"): return
			check(game.start_private.disabled,"Creator cannot start alone")
		else:
			game.choose("join")
			game.invite.text=invitation
			game.enter("count")
	if not await until(func():return games[0].lobby_label.text.contains("5 / 5"),"All game lobbies register"): return
	check(games.all(func(g):return g.stage=="lobby"),"No private autostart")
	check(not games[0].start_private.disabled,"Creator button enabled")
	games[0].start_private.pressed.emit()
	if not await until(func():return games.all(func(g):return g.stage=="playing"),"All games start"): return
	var seats := {}
	for game in games:
		seats[game.seat]=true
		check(game.mode=="weight" and game.spots.size()==5 and game.states.size()==5,"5 anglers and correct rules")
		check(game.play.visible and not game.menu_panel.visible,"Play HUD replaces lobby")
	check(seats.size()==5,"Five unique local seats")
	for step in 1200:
		for game in games:
			var state: Dictionary = game.states[game.seat]
			# Stagger first bites to check score ordering as well as tied catches.
			var down: bool = step>=game.seat*110 and (state.phase=="bite" or (state.phase=="reeling" and state.tension<.54+.03*game.seat))
			if game.down!=down:
				if down: game.reel.button_down.emit()
				else: game.reel.button_up.emit()
		pump()
		now+=100
		pump()
		if step%15==0: await process_frame
	if not await until(func():return games.all(func(g):return g.stage=="judging"),"All games enter judging"): return
	var expected: Array = Rules.rank(games[0].anglers,games[0].states,"weight")
	for game in games:
		check(game.clock==0.0 and game.judge.rows==expected,"Shared authoritative whistle and judging order")
		check(game.states[game.seat].fish.size()>0,"Each local angler landed a catch")
		game.judge.advance_button.pressed.emit()
		check(game.judge.final and game.judge.replay_button.visible,"Results and replay")
		game.judge.replay_button.pressed.emit()
		check(game.stage=="menu" and game.spots.size()==1,"Replay restores one practice angler")
	print("ICE_MATCH_SCENE 5 seats, 120s, grams ",expected.map(func(r):return r.score))

func run() -> void:
	if not OS.get_user_data_dir().contains("ice-match-scene-godot-appdata") or server.listen(24674)!=OK:
		quit(1)
		return
	await play()
	server.stop()
	for game in games:
		game.get_parent().queue_free()
	games.clear()
	await process_frame
	await process_frame
	print("ICE_MATCH_SCENE failed=",failed)
	quit(1 if failed else 0)
