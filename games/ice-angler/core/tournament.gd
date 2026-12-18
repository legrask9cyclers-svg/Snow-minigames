extends RefCounted

const DURATION := 120.0
const MODES := {"count":"Most fish", "weight":"Total weight", "value":"Market value"}

static func score(fish: Array, mode: String) -> int:
	if mode == "count":
		return fish.size()
	var total := 0
	for item in fish:
		total += int(item.grams if mode == "weight" else item.cents)
	return total

static func display(value: int, mode: String) -> String:
	if mode == "weight":
		return "%.3f kg" % (value/1000.0)
	if mode == "value":
		return "$%.2f" % (value/100.0)
	return "%d fish" % value

static func rank(names: Array, states: Array, mode: String) -> Array:
	var rows := []
	for i in names.size():
		var fish: Array = states[i].fish.duplicate(true)
		rows.append({"name":names[i],"seat":i,"fish":fish,"score":score(fish, mode)})
	rows.sort_custom(func(a,b): return a.score > b.score if a.score != b.score else a.seat < b.seat)
	for i in rows.size():
		rows[i].rank = rows[i-1].rank if i > 0 and rows[i].score == rows[i-1].score else i+1
	return rows
