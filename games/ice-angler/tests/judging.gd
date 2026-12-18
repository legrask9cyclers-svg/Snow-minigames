extends SceneTree
const Judging = preload("res://presentation/judging.gd")
var failures := 0
var replays := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func capture(title: String) -> void:
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://"+title+".png")==OK,"Capture "+title)

func run() -> void:
	if not OS.get_user_data_dir().contains("ice-judging-godot-appdata"):
		quit(1)
		return
	var board := Judging.new()
	root.add_child(board)
	board.replay_requested.connect(func(): replays += 1)
	await process_frame
	var fish := [{"species":"Brook trout","grams":701,"cents":472},{"species":"Northern pike","grams":1326,"cents":888},{"species":"Yellow perch","grams":406,"cents":220}]
	for mode in ["count","weight","value"]:
		var rows := []
		var score: int = {"count":3,"weight":2433,"value":1580}[mode]
		for i in 5:
			rows.append({"name":["Sage","Maya","Very Long Expedition Name","Leo","Robin"][i],"rank":1,"seat":i,"fish":fish,"score":score})
		board.begin(rows,mode)
		board.set_process(false)
		board._process(.52+board.interval()*1.1)
		check(board.revealed==1 and board.running=={"count":1,"weight":701,"value":472}[mode],"First fish "+mode)
		board._process(board.interval()*1.4)
		await capture(mode)
		board._process(board.interval())
		check(board.running==score and board.revealed==3,"Three cumulative catches "+mode)
		for step in 400:
			if board.final:
				break
			board._process(.1)
		check(board.final and board.replay_button.visible and not board.advance_button.visible,"Complete "+mode)
		check(board.rows==rows,"Preserve authoritative rows and ties")
		await capture(mode+"-tie")
		board.replay_button.pressed.emit()
	check(replays==3,"Replay signal")
	board.begin([{"name":"Practice","rank":1,"seat":0,"fish":[],"score":0}],"count")
	board._process(1.8)
	check(board.final,"Empty solo catch")
	var saved := FileAccess.get_file_as_string("user://ice_angler_results.json")
	check(JSON.parse_string(saved).rows.size()==1,"Export last match")
	print("JUDGING failures=",failures)
	quit(0 if failures==0 else 1)
