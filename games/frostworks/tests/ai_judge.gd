extends SceneTree
## Exercise the Godot host HTTP adapter with an in-process loopback server.
## No API key, external network, or paid generation is required.

const Adapter = preload("res://scripts/ai_judge_adapter.gd")
const Judge = preload("res://scripts/round_judge.gd")

class MockEndpoint extends Node:
	var listener := TCPServer.new()
	var client: StreamPeerTCP
	var received := PackedByteArray()
	var reply := ""
	var request_body: Variant
	var hold_open := false
	var served := false

	func start(port: int, answer: Variant, stall := false) -> Error:
		reply = JSON.stringify(answer)
		hold_open = stall
		return listener.listen(port,"127.0.0.1")

	func _process(_delta: float) -> void:
		if not is_instance_valid(client) and listener.is_connection_available():
			client = listener.take_connection()
		if not is_instance_valid(client) or served:
			return
		client.poll()
		if client.get_available_bytes() > 0:
			var packet := client.get_data(client.get_available_bytes())
			if packet[0] == OK:
				received.append_array(packet[1])
		var text := received.get_string_from_utf8()
		var split := text.find("\r\n\r\n")
		if split < 0:
			return
		var content_length := 0
		for line in text.left(split).split("\r\n"):
			if line.to_lower().begins_with("content-length:"):
				content_length = line.get_slice(":",1).strip_edges().to_int()
		var body := text.substr(split+4)
		if body.to_utf8_buffer().size() < content_length:
			return
		request_body = JSON.parse_string(body)
		served = true
		if hold_open:
			return
		var answer := "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\nContent-Length: %d\r\n\r\n%s" % [reply.to_utf8_buffer().size(),reply]
		client.put_data(answer.to_utf8_buffer())

	func _exit_tree() -> void:
		if is_instance_valid(client):
			client.disconnect_from_host()
		listener.stop()

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func make_standings() -> Array:
	var standings: Array = []
	for i in 4:
		var radii := [1.4,1.0,.7] if i == 0 else ([1.1,0.8] if i == 1 else ([.5] if i == 2 else []))
		var balls: Array = []
		var y := 0.0
		var height := 0.0
		for radius: float in radii:
			balls.append({"radius":radius,"squash":1.0,"offset":[0.0,0.0]})
			height = y+2.0*radius
			y = height-.12*radius
		var decorations := ["eyes","nose","mouth","hat","scarf","left_arm","right_arm"] if i == 0 else []
		var build := {"balls":balls,"decorations":decorations,"palette":i,"yaw":0.0,"height":height}
		var judged := Judge.evaluate(build)
		standings.append({"id":1099+i,"name":"private-name-%d"%i,"build":build,"judge":judged,"score":judged.total})
	return standings

func valid_answer() -> Dictionary:
	var rows: Array = []
	for i in 4:
		rows.append({"id":i+1,"design":15,"comment":"Mock comparison by the same design rubric."})
	return {"schema_version":1,"source":"mock","designs":rows}

func run() -> void:
	var adapter := Adapter.new()
	root.add_child(adapter)
	var standings := make_standings()
	var offline: Array = await adapter.evaluate_standings(standings,"")
	check(offline[0].judge.source == Judge.OFFLINE_SOURCE,"Unconfigured judge preserves offline rubric")

	var endpoint := MockEndpoint.new()
	root.add_child(endpoint)
	check(endpoint.start(24694,valid_answer())==OK,"Mock HTTP endpoint listens")
	var result: Array = await adapter.evaluate_standings(standings,"http://127.0.0.1:24694/judge",2.0)
	check(result[0].judge.source == Judge.MOCK_SOURCE and result[0].judge.scores.Design == 8,"Mock service applies design score within uniform-style cap")
	check(result[0].judge.feedback.length()>0,"Judge feedback is preserved")
	check(result[3].score==0 and result[3].judge.scores.Design==0,"Empty sculpture cannot gain points")
	for i in 4:
		for key in ["Size","Shape","Balance","Finish"]:
			check(result[i].judge.scores[key]==standings[i].judge.scores[key],"AI cannot change objective score")
		check(result[i].judge.cap==standings[i].judge.cap and result[i].score<=standings[i].judge.cap,"Completion cap survives design judging")
	check(endpoint.request_body is Dictionary,"Mock received the request")
	if endpoint.request_body is Dictionary:
		var serialized := JSON.stringify(endpoint.request_body)
		check(not serialized.contains("private-name") and not serialized.contains("1099"),"No names or network IDs sent")
		check(endpoint.request_body.contestants.size()==4,"One anonymous batch covers all contestants")
	endpoint.queue_free()
	await process_frame

	var invalid := valid_answer()
	invalid.designs[1].id = invalid.designs[0].id
	var malformed := MockEndpoint.new()
	root.add_child(malformed)
	check(malformed.start(24695,invalid)==OK,"Malformed response endpoint listens")
	var failed: Array = await adapter.evaluate_standings(standings,"http://127.0.0.1:24695/judge",2.0)
	check(failed[0].judge.source.ends_with("(AI unavailable)") and failed[0].score==standings[0].score,"Invalid batch falls back for everyone")
	malformed.queue_free()
	await process_frame

	var stalled := MockEndpoint.new()
	root.add_child(stalled)
	check(stalled.start(24696,{},true)==OK,"Timeout endpoint listens")
	var began := Time.get_ticks_msec()
	var timed_out: Array = await adapter.evaluate_standings(standings,"http://127.0.0.1:24696/judge",.15)
	check(Time.get_ticks_msec()-began<2000 and timed_out[0].judge.source.ends_with("(AI unavailable)"),"Timeout falls back promptly")
	stalled.queue_free()
	await process_frame
	print("AI_JUDGE failures ",failures)
	quit(0 if failures.is_empty() else 1)
