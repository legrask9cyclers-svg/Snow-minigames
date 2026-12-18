extends SceneTree

const Judge = preload("res://scripts/round_judge.gd")

func _initialize() -> void:
	var plain := {"balls":[{"radius":1.6,"squash":1.0,"offset":[0.0,0.0]},{"radius":1.22,"squash":1.0,"offset":[0.0,0.0]},{"radius":.88,"squash":1.0,"offset":[0.0,0.0]}],"decorations":["eyes","nose","mouth","buttons","left_arm","right_arm","scarf","hat"],"palette":0}
	var original := plain.duplicate(true)
	original.balls[1].squash = .90
	original.balls[2].offset = [.10,0.0]
	original.decorations.append("pipe")
	original.palette = 2
	var unstable := plain.duplicate(true)
	unstable.balls[0].radius = .65
	unstable.balls[1].offset = [.28,0.0]
	unstable.balls[2].offset = [.28,0.0]
	var plain_score := Judge.evaluate(plain)
	var original_score := Judge.evaluate(original)
	var rows := [{"id":1,"name":"Classic","build":plain,"score":plain_score.total,"judge":plain_score},{"id":2,"name":"Original","build":original,"score":original_score.total,"judge":original_score}]
	Judge.award_best_in_show(rows)
	var passed: bool = plain_score.scores.Design<=8 and original_score.scores.Design>plain_score.scores.Design and rows[0].get("award","").is_empty() and rows[1].get("award","")=="Best in Show" and not rows[1].award_reason.is_empty()
	passed = passed and Judge.wind_instability(unstable)>Judge.wind_instability(plain) and Judge.evaluate(unstable).scores.Balance<plain_score.scores.Balance
	print("STABILITY CHECK: centered ",Judge.wind_instability(plain)," / top-heavy ",Judge.wind_instability(unstable))
	print("CREATIVITY CHECK: classic design ",plain_score.scores.Design," / original design ",original_score.scores.Design," awarded ",rows[1].get("award","none"))
	quit(0 if passed else 1)
