class_name Wildlife
extends HopperSim
## Animals made from data. Each region has its own kind: a body plan, a size,
## colors and a temperament, fixed by the planet seed. One herd lives near the
## players at a time. It moves like the ridgehopper herd. Logic only.

var data: Dictionary
var regions: Regions
## One for each region: {"name", "about", "plan", "temper", "size", "color", "accent"}.
var species: Array[Dictionary] = []
## The region of the herd that lives now, or -1.
var kind := -1


func _init(p: Planet, d: Dictionary, on: Regions) -> void:
	super(p, d.duplicate())
	data = d
	regions = on
	_rng.seed = p.seed_value + 606
	var maker := RandomNumberGenerator.new()
	maker.seed = p.seed_value + 607
	var plans: Array = d.plans.keys()
	var tempers: Array = d.temperaments.keys()
	var used := {}
	for i in regions.centres.size():
		var plan: String = plans[i % plans.size()]
		var temper: String = tempers[(i + maker.randi() % 2) % tempers.size()]
		var title := ""
		while title == "" or used.has(title):
			title = str(d.name_start[maker.randi() % d.name_start.size()]) \
					+ str(d.name_end[maker.randi() % d.name_end.size()])
		used[title] = true
		var hue := maker.randf()
		species.append({
			"name": "%s %s" % [title, d.plans[plan].name],
			"about": "%s %s" % [d.plans[plan].about, d.temperaments[temper].about],
			"plan": plan, "temper": temper,
			"size": maker.randf_range(float(d.size_min), float(d.size_max)),
			"color": Color.from_hsv(hue, 0.55, 0.62),
			"accent": Color.from_hsv(fmod(hue + 0.45, 1.0), 0.6, 0.95),
		})


## The name of a kind in the journal of a player. Each world has its own.
func id_of(region: int) -> String:
	var home := String(planet.config.get("id", Travel.HOME)) == Travel.HOME
	return "wild%d" % region if home else "%s_wild%d" % [planet.config.id, region]


## The journal entries of the kinds, for Study.
func journal() -> Dictionary:
	var out := {}
	for i in species.size():
		var s: Dictionary = species[i]
		out[id_of(i)] = {"name": s.name, "about": s.about,
				"food": data.temperaments[s.temper].food, "amount": 1,
				"watched": "It lets you walk near it.", "friend": "It comes to you. Press the use key near one to take a young one with you."}
	return out


## `people` also has "friends": the kinds that trust this person.
func tick(dt: float, night: bool, people: Array) -> void:
	super.tick(dt, night, people)
	if kind < 0 or herd.is_empty():
		return
	for h in herd:
		if h.goal != null or h.flee > 0.0 or night:
			continue
		for who: Dictionary in people:
			var draws: bool = species[kind].temper == "curious" or kind in who.get("friends", [])
			var away: float = h.pos.distance_to(who.pos)
			if draws and away < 22.0 and away > 5.0:
				h.goal = _near(who.pos, 4.0)
				break


func herd_snapshot() -> Array:
	return [kind, snapshot()]


func apply_herd(s: Array) -> void:
	if s.is_empty():
		return
	_use(int(s[0]))
	apply_snapshot(s[1])


func _use(region: int) -> void:
	kind = region
	if region < 0:
		return
	var temper: Dictionary = data.temperaments[species[region].temper]
	for key in ["walk_speed", "run_speed", "scare_walk_m", "scare_run_m"]:
		config[key] = temper[key]


func _grazing(dir: DVec3) -> bool:
	return planet.height(dir) >= 1.0


func _spawn(by: DVec3) -> bool:
	_use(regions.at(by))
	return super(by)
