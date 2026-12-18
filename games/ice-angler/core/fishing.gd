extends RefCounted
## One rod, independent of clocks, networks and tournament scoring.
signal landed(catch_data: Dictionary)
const STOCK = preload("res://core/species.json")
var phase := "waiting"
var tension := 0.0
var progress := 0.0
var fish: Array = []
var pressed := false
var time_left := 0.0
var fight_time := 0.0
var target: Dictionary
var rng := RandomNumberGenerator.new()

func start(seed_value: int) -> void:
	rng.seed = seed_value
	fish.clear()
	pressed = false
	_cast()

func _cast() -> void:
	phase = "waiting"
	tension = 0.0
	progress = 0.0
	fight_time = 0.0
	time_left = rng.randf_range(1.55, 3.65)
	var total := 0
	for entry in STOCK.data:
		total += int(entry.frequency)
	var pick := rng.randi_range(1, total)
	for entry in STOCK.data:
		pick -= int(entry.frequency)
		if pick <= 0:
			target = entry
			break

func set_pressed(down: bool) -> void:
	if pressed == down:
		return
	pressed = down
	if down and phase == "bite":
		phase = "reeling"
		tension = .29
		progress = .04
	elif down and phase == "waiting":
		# Repeated striking scares the fish and cannot autoplay the round.
		time_left = minf(4.0, time_left + .4)

func advance(delta: float) -> void:
	while delta > .000001:
		var dt := minf(delta, 1.0/60.0)
		delta -= dt
		if phase != "reeling":
			time_left -= dt
			if time_left <= 0:
				match phase:
					"waiting":
						phase = "bite"
						time_left = 1.45
					"bite":
						phase = "missed"
						time_left = .75
					_: _cast()
			continue
		fight_time += dt
		var power := float(target.fight)
		var pull := .09 * sin(5.7 * fight_time) + power * .12
		tension = clampf(tension + dt * ((.37 + pull) if pressed else (-.72 + pull)), 0, 1)
		if tension >= 1 or tension <= 0 or fight_time >= 12.0:
			phase = "snapped" if tension >= 1 else "escaped"
			time_left = 1.1
			continue
		if pressed:
			var bonus := 1.38 if tension >= .35 and tension <= .75 else .80
			progress = minf(1, progress + dt * bonus / (2.12 + power * 1.65))
		else:
			progress = maxf(0, progress - .024 * dt)
		if progress >= 1:
			var grams := rng.randi_range(int(target.min_g), int(target.max_g))
			var item := {"species":str(target.species), "grams":grams,
				"cents":roundi(grams * float(target.cents_per_kg) / 1000.0)}
			fish.append(item)
			phase = "caught"
			time_left = 1.5
			landed.emit(item.duplicate())

func snapshot() -> Dictionary:
	return {"phase":phase,"tension":tension,"progress":progress,"fish":fish.duplicate(true)}
