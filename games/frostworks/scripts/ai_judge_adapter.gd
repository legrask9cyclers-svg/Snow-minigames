extends Node
## Host-only HTTP client. Sends anonymous, validated build facts to a configured
## judging endpoint. The game never stores or transmits an OpenAI API key.

const Judge = preload("res://scripts/round_judge.gd")
const ENDPOINT_ENV := "FROSTWORKS_JUDGE_URL"
const TIMEOUT_SECONDS := 12.0
const MAX_RESPONSE_BYTES := 32768

static func configured_endpoint() -> String:
	return OS.get_environment(ENDPOINT_ENV).strip_edges()

func evaluate_standings(standings: Array, endpoint: String, timeout := TIMEOUT_SECONDS) -> Array:
	if endpoint.is_empty():
		return standings
	var request := HTTPRequest.new()
	request.timeout = timeout
	request.body_size_limit = MAX_RESPONSE_BYTES
	add_child(request)
	var payload := JSON.stringify(make_payload(standings))
	var error := request.request(endpoint,PackedStringArray(["Content-Type: application/json","Accept: application/json"]),HTTPClient.METHOD_POST,payload)
	if error != OK:
		request.queue_free()
		return fallback(standings)
	var response: Array = await request.request_completed
	request.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		return fallback(standings)
	var parsed: Variant = JSON.parse_string(response[3].get_string_from_utf8())
	var assessed := apply_response(standings,parsed)
	return fallback(standings) if assessed.is_empty() else assessed

static func make_payload(standings: Array) -> Dictionary:
	var entries: Array = []
	for index in standings.size():
		var row: Dictionary = standings[index]
		var facts: Dictionary = row.build.duplicate(true)
		# No player name, network ID, IP, key, or client-controlled text is sent.
		entries.append({"id":index+1,"build":facts,"objective_scores":{
			"size":row.judge.scores.Size,"shape":row.judge.scores.Shape,
			"balance":row.judge.scores.Balance,"finish":row.judge.scores.Finish
		},"completion_cap":row.judge.cap})
	return {"schema_version":1,"contestants":entries}

static func apply_response(standings: Array, response: Variant) -> Array:
	if not response is Dictionary or response.get("schema_version") != 1 or not response.get("designs") is Array:
		return []
	var source: Variant = response.get("source")
	if source != "openai" and source != "mock":
		return []
	var decisions: Array = response.designs
	if decisions.size() != standings.size():
		return []
	var assessed := standings.duplicate(true)
	var seen := {}
	for decision: Variant in decisions:
		if not decision is Dictionary or decision.size() != 3:
			return []
		var id: Variant = decision.get("id")
		var score: Variant = decision.get("design")
		var comment: Variant = decision.get("comment")
		if not whole_number(id,1,standings.size()) or not whole_number(score,0,15) or not comment is String:
			return []
		var index := int(id)-1
		if seen.has(index) or not valid_comment(comment):
			return []
		seen[index] = true
		var row: Dictionary = assessed[index]
		# A blank sculpture cannot acquire design points through AI.
		var design := int(score) if not row.build.balls.is_empty() else 0
		var label := Judge.AI_SOURCE if source == "openai" else Judge.MOCK_SOURCE
		row.judge = Judge.with_design_assessment(row.judge,design,comment,label)
		row.score = row.judge.total
	return assessed

static func whole_number(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and floorf(float(value)) == float(value) and value >= minimum and value <= maximum

static func valid_comment(comment: String) -> bool:
	if comment.is_empty() or comment.length() > 180:
		return false
	for index in comment.length():
		if comment.unicode_at(index) < 32 or comment.unicode_at(index) == 127:
			return false
	return true

static func fallback(standings: Array) -> Array:
	var offline := standings.duplicate(true)
	for row: Dictionary in offline:
		row.judge.source = Judge.OFFLINE_SOURCE+" (AI unavailable)"
	return offline
