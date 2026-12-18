extends RefCounted
## Reference rubric. The authoritative host evaluates build facts and may
## request a separate AI assessment of the design category.

const KEYS := ["Size", "Shape", "Design", "Balance", "Finish"]
const MAX_POINTS := [30,20,15,15,20]
const OFFLINE_SOURCE := "Offline rubric"
const AI_SOURCE := "AI design judge (build facts)"
const MOCK_SOURCE := "Mock design judge (test)"

static func evaluate(build: Dictionary) -> Dictionary:
	var balls: Array = build.balls
	var decorations: Array = build.decorations
	var count := balls.size()
	var scores := {"Size":0,"Shape":0,"Design":0,"Balance":0,"Finish":0}
	var notes: Array[String] = []
	if count == 0:
		return {"scores":scores,"total":0,"cap":100,"notes":["No snowball reached the stand."],"source":OFFLINE_SOURCE,"feedback":""}
	var snow_volume := 0.0
	var offset_sum := 0.0
	var shape_points := 0.0
	var shape_variation := 0.0
	for i in range(count):
		var row: Dictionary = balls[i]
		snow_volume += pow(float(row.radius),3.0)
		var offset := Vector2(float(row.offset[0]),float(row.offset[1]))
		offset_sum += offset.length()
		shape_points += 1.0-absf(float(row.squash)-1.0)*2.2
		shape_variation += absf(float(row.squash)-1.0)
	# Full size credit approaches a huge, three-piece build. Proportion is
	# separately scored so players may choose whether to maximize every ball.
	scores.Size = roundi(30.0*minf(1.0,snow_volume/8.9))
	var proportions := 0.0
	for i in range(1,count):
		var ratio := float(balls[i].radius)/float(balls[i-1].radius)
		var ideal := 0.76 if i==1 else 0.72
		proportions += clampf(1.0-absf(ratio-ideal)*2.5,0.0,1.0)
	scores.Shape = roundi(8.0*shape_points/3.0+6.0*proportions)
	var coverage := float(count)/3.0
	var balance := clampf(1.0-offset_sum/0.65-wind_instability(build)*.30,0.0,1.0)
	scores.Balance = roundi(15.0*coverage*balance)
	var design := 0.0
	for id in ["eyes","nose","mouth","buttons","left_arm","right_arm","scarf","hat"]:
		if id in decorations:
			design += 1.0
	var cohesive := ("scarf" in decorations and "hat" in decorations)
	# Coordinated accessories and the complete facial design reward choices.
	var creativity := 0.0
	for id in ["pipe","broom","pinecone"]:
		if id in decorations:
			creativity += 1.0
	if shape_variation>.065 and shape_variation<.28:
		creativity += 1.0
	if offset_sum>.065 and offset_sum<.28:
		creativity += 1.0
	if int(build.get("palette",0))!=0:
		creativity += 1.0
	scores.Design = mini(15,roundi(10.0*design/8.0+(3.0 if cohesive else 0.0)+creativity))
	if count==3 and shape_variation<.035 and offset_sum<.035 and int(build.get("palette",0))==0:
		scores.Design = mini(scores.Design,8)
		notes.append("Very uniform styling — creativity is limited")
	var finished := 5.0*count
	if "eyes" in decorations:
		finished += 2.0
	if "nose" in decorations and "mouth" in decorations:
		finished += 1.0
	if "left_arm" in decorations and "right_arm" in decorations:
		finished += 2.0
	scores.Finish = roundi(finished)
	var cap := 100
	if count < 3:
		cap = 58 if count==2 else 32
		notes.append("No head" if count==2 else "Only the base was finished")
	if count == 3 and "eyes" not in decorations:
		cap = mini(cap,76)
		notes.append("The head has no eyes")
	if count >= 2 and not ("left_arm" in decorations and "right_arm" in decorations):
		cap = mini(cap,89)
		notes.append("One or both arms are missing")
	if count==3 and not ("nose" in decorations and "mouth" in decorations):
		notes.append("The face needs a nose and smile")
	if balance<0.68:
		notes.append("Stack more centrally for a steadier silhouette")
	if snow_volume<5.0:
		notes.append("Rolling longer would earn more size points")
	if notes.is_empty():
		notes.append("A complete, balanced winter sculpture")
	var total := 0
	for value in scores.values():
		total += int(value)
	return {"scores":scores,"total":mini(cap,total),"cap":cap,"notes":notes,"source":OFFLINE_SOURCE,"feedback":""}

static func with_design_assessment(reference: Dictionary, score: int, comment: String, source: String) -> Dictionary:
	var result := reference.duplicate(true)
	result.scores.Design = clampi(score,0,8 if "Very uniform styling — creativity is limited" in result.notes else 15)
	var total := 0
	for value: int in result.scores.values():
		total += value
	result.total = mini(int(result.cap),total)
	result.source = source
	result.feedback = comment
	return result


## An additional concept prize. Overall rank still uses the five-category rubric.
static func award_best_in_show(standings: Array) -> void:
	var recipient: Dictionary = {}
	var highest := -1.0
	var award_reason := ""
	for row: Dictionary in standings:
		var build: Dictionary = row.build
		if build.balls.size()!=3:
			continue
		var decorations: Array = build.decorations
		var concept := 0.0
		var reason := "A distinctive silhouette and personal styling"
		for id in ["pipe","broom","pinecone"]:
			if id in decorations:
				concept += 1.75
				reason = "A memorable character created with unusual decorations"
		for ball: Dictionary in build.balls:
			concept += minf(absf(float(ball.squash)-1.0),.15)*6.0
			concept += minf(Vector2(float(ball.offset[0]),float(ball.offset[1])).length(),.18)*5.0
		if int(build.get("palette",0))!=0:
			concept += .75
		var similar := 0
		for other: Dictionary in standings:
			if other.id==row.id:
				continue
			var same_style: bool = other.build.get("palette",0)==build.get("palette",0)
			var same_decor: bool = other.build.decorations.size()==decorations.size()
			for id: Variant in decorations:
				same_decor = same_decor and id in other.build.decorations
			if same_style and same_decor:
				similar += 1
		if concept<1.25:
			continue
		var craft := float(row.judge.scores.Finish+row.judge.scores.Balance)/35.0
		var design := float(row.judge.scores.Design)/15.0
		var merit := concept+design*2.0+craft*2.0-float(similar)*.8
		if merit>highest:
			highest = merit
			recipient = row
			award_reason = reason
	if not recipient.is_empty():
		recipient.award = "Best in Show"
		recipient.award_reason = award_reason

## The same susceptibility drives balance judging and the gust animation.
static func wind_instability(build: Dictionary) -> float:
	var rows: Array = build.balls
	if rows.size()<2:
		return 0.0
	var base_radius := maxf(float(rows[0].radius),.28)
	var position := Vector2.ZERO
	var weighted_center := Vector2.ZERO
	var mass := 0.0
	var top_weight := 0.0
	for index in rows.size():
		var ball: Dictionary = rows[index]
		position += Vector2(float(ball.offset[0]),float(ball.offset[1]))
		var radius := float(ball.radius)
		var volume := pow(radius,3.0)
		weighted_center += position*volume
		mass += volume
		if index>0:
			top_weight += maxf(0.0,radius/base_radius-.80)*.55
	var lean := (weighted_center/maxf(mass,.01)).length()/base_radius
	return clampf(lean*3.8+top_weight,0.0,1.0)