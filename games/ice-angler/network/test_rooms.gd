extends SceneTree
## Real WebSocket connections with a controllable monotonic host clock. All
## simulated input lives here, never in the server or in the released game.
const Client = preload("res://network/angler_net.gd")
const Rooms = preload("res://network/rooms.gd")
const Tournament = preload("res://core/tournament.gd")
const URL := "ws://127.0.0.1:24673"
var server := Rooms.new()
var players := []
var now := 100
var failures := []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures.append(detail)
		push_error(detail)

func enter(kind: String, mode: String, code := "") -> Dictionary:
	var net := Client.new()
	root.add_child(net)
	net.set_process(false)
	var p := {"net":net,"names":[],"code":"","mode":"","seat":-1,"states":[],"rows":[],"error":"","remaining":-1.0,"first":-1.0}
	net.lobby_changed.connect(func(names, invite):
		p.names=names
		p.code=invite)
	net.round_started.connect(func(rule,names,seat):
		p.mode=rule
		p.names=names
		p.seat=seat)
	net.state_changed.connect(func(states,seconds):
		if p.first < 0: p.first=seconds
		else: check(seconds<=p.remaining,"Clock must never increase")
		p.states=states
		p.remaining=seconds)
	net.finished.connect(func(rows): p.rows=rows)
	net.failed.connect(func(message): p.error=message)
	players.append(p)
	net.connect_game(URL,"Fisher",kind,mode,code)
	return p

func pump() -> void:
	for _pass in 2:
		server.poll(now)
		for p: Dictionary in players:
			p.net._process(0.0)

func until(condition: Callable, label: String) -> bool:
	for step in 300:
		pump()
		if condition.call(): return true
		await process_frame
	check(false,label)
	return false

func clear() -> void:
	for p: Dictionary in players:
		p.net.leave_game()
		p.net.queue_free()
	players.clear()
	server.stop()
	await process_frame

func prepare() -> bool:
	if server.listen(24673) != OK:
		check(false,"Cannot bind loopback test server")
		return false
	return true

func boundaries() -> void:
	if not prepare(): return
	var owner := enter("create","value")
	if not await until(func():return not owner.code.is_empty(),"Private invite"): return
	var pub := enter("public","value")
	var other := enter("public","count")
	var invalid := enter("join","value","BAD")
	var guest := enter("join","weight",owner.code.to_lower())
	if not await until(func():return owner.names.size()==2 and pub.names.size()==1 and other.names.size()==1 and invalid.error!="","Separate queues and invalid invite"): return
	check(pub.code=="" and other.code=="" and owner.code.length()==6,"Private codes stay private")
	guest.net.start_private()
	if not await until(func():return owner.names.size()==1,"Release waiting seat"): return
	check(guest.error!="" and owner.seat==-1,"Only creator can start a private room")
	owner.net.start_private()
	now+=11000
	pump()
	check(owner.seat==-1 and pub.seat==-1 and other.seat==-1,"One person cannot start a match")
	var second := enter("join","value",owner.code)
	if not await until(func():return owner.names.size()==2,"Rejoin"): return
	now+=11000
	pump()
	check(owner.seat==-1,"Private room waits past public join window")
	owner.net.start_private()
	if not await until(func():return owner.seat==0 and second.seat==1,"Private creator starts two-seat room"): return
	var late := enter("join","value",owner.code)
	if not await until(func():return late.error!="","Late join blocked"): return
	second.net._socket.send_text(JSON.stringify({"op":"score","score":99999}))
	await until(func():return owner.error!="" and second.error!="","Forged score rejected and incomplete room cancelled")
	check(owner.rows.is_empty() and second.rows.is_empty(),"Aborted room never ranks")
	check(pub.error.is_empty() and other.error.is_empty(),"Invalid input isolated from other rooms")
	var opponent := enter("public","count")
	if not await until(func():return other.names.size()==2,"Public room fills"): return
	now+=9999
	pump()
	check(other.seat==-1,"Public lobby window remains open")
	now+=1
	if not await until(func():return other.seat==0 and opponent.seat==1,"Public room starts at deadline"): return
	opponent.net.leave_game()
	await until(func():return other.error!="","Lost connection cancels the round")
	print("Ice Angler queue and authority checks complete")

func shared_win() -> void:
	if not prepare(): return
	var creator := enter("create","count")
	if not await until(func():return creator.code!="","Shared win invite"): return
	var guest := enter("join","value",creator.code)
	if not await until(func():return creator.names.size()==2,"Shared win guest"): return
	creator.net.start_private()
	if not await until(func():return guest.mode=="count","Invite selects creator's rules"): return
	for step in 120:
		now+=1000
		pump()
		await process_frame
	if not await until(func():return guest.rows.size()==2 and creator.rows.size()==2,"Tied results"): return
	check(creator.rows==guest.rows and guest.rows[0].rank==1 and guest.rows[1].rank==1,"Tied catches share first place")

func full_round(mode: String, private: bool) -> void:
	if not prepare(): return
	var first := enter("create" if private else "public",mode)
	if not await until(func():return first.names.size()==1,"First seat registered"): return
	for seat in range(1,5):
		enter("join" if private else "public",mode,first.code)
	if private:
		if not await until(func():return first.names.size()==5,"Private room filled"): return
		now+=11000
		pump()
		check(first.seat==-1,"Even a full private lobby needs creator start")
		first.net.start_private()
	if not await until(func():return players.all(func(p):return p.first==120.0),"Five start signals and 120-second initial states"): return
	var seats := {}
	var names := {}
	for p: Dictionary in players:
		check(p.mode==mode and p.names.size()==5 and p.states.size()==5,"Shared rules, roster and state")
		seats[p.seat]=true
		names[p.names[p.seat]]=true
	check(seats.size()==5 and names.size()==5,"Distinct seat assignments and names")
	# Drive four rods, leave one idle. Advance the actual 7,200 host physics ticks.
	for step in 1200:
		for p: Dictionary in players:
			if p.seat==4: continue
			var state: Dictionary = p.states[p.seat]
			var down: bool = state.phase=="bite" or (state.phase=="reeling" and state.tension<.55+.04*p.seat)
			p.net.set_pressed(down)
		pump()
		if step==1199:
			now+=99
			pump()
			check(first.rows.is_empty(),"No results before 120 seconds")
			now+=1
		else:
			now+=100
		pump()
		if step%8==0: await process_frame
	if not await until(func():return players.all(func(p):return p.rows.size()==5),"Five full results for "+mode): return
	var expected: Array = Tournament.rank(first.names,first.states,mode)
	for p: Dictionary in players:
		check(p.remaining==0.0 and p.error=="","Whistle and clean finish")
		check(p.rows==first.rows,"Identical authoritative rankings")
		check(JSON.stringify(p.rows)==JSON.stringify(expected),"Standings equal last server state")
	check(first.rows[0].score>0 and first.rows[-1].score==0 and first.rows[-1].seat==4,"Only active rods caught fish")
	print("Ice Angler ",mode," private=",private," players=5 seconds=120 top=",first.rows[0].score)

func run() -> void:
	await boundaries()
	await clear()
	await shared_win()
	await clear()
	for mode in ["count","weight","value"]:
		await full_round(mode,mode=="weight")
		await clear()
	print("ICE_ANGLER_NETWORK failures ",failures)
	quit(0 if failures.is_empty() else 1)
