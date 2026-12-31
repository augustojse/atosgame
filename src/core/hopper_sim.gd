class_name HopperSim
extends RefCounted
## A herd of ridgehoppers on the steppe. They graze, rest at night and run from
## people who come too near. Logic only.

var planet: Planet
var config: Dictionary
## [{"pos": DVec3, "goal": DVec3 or null, "rest": float, "flee": float}]
var herd: Array[Dictionary] = []
## Where the herd grazes.
var home: DVec3
## The camp of the players, and the steppe nearest to it. A herd grazes there
## when someone is at the camp, so that a new player can find it.
var camp: DVec3
var camp_grazing: DVec3

var _rng := RandomNumberGenerator.new()


func _init(p: Planet, cfg: Dictionary) -> void:
	planet = p
	config = cfg
	_rng.seed = p.seed_value + 404


## `people` is [{"pos": DVec3, "running": bool, "calm": bool}]. A calm person is
## one the herd does not fear when they walk.
func tick(dt: float, night: bool, people: Array) -> void:
	if not herd.is_empty() and people.all(func(who: Dictionary) -> bool:
			return who.pos.distance_to(herd[0].pos) > float(config.gone_m)):
		herd.clear()
	if herd.is_empty():
		for who: Dictionary in people:
			if _spawn(who.pos):
				break
	for h in herd:
		var threat: DVec3 = null
		for who: Dictionary in people:
			var reach := float(config.scare_run_m) if who.running else float(config.scare_walk_m)
			if h.pos.distance_to(who.pos) < reach and (who.running or not who.calm):
				threat = who.pos
		if threat != null:
			h.flee = float(config.flee_s)
			h.goal = _near(h.pos.add(h.pos.sub(threat).normalized().scaled(12.0)), 2.0)
		h.flee = maxf(0.0, h.flee - dt)
		if h.goal != null:
			var speed := float(config.run_speed) if h.flee > 0.0 else float(config.walk_speed)
			if _move(h, h.goal, speed * dt):
				h.goal = null
				h.rest = _rng.randf_range(float(config.rest_min_s), float(config.rest_max_s))
			# A herd that ran grazes where it ended.
			if h.flee > 0.0 and h.pos.distance_to(home) > float(config.roam_m) * 3.0:
				home = h.pos.copy()
		elif not night:
			h.rest = maxf(0.0, h.rest - dt)
			if h.rest == 0.0:
				h.goal = _near(home, float(config.roam_m))


## Find the dry steppe nearest to the camp.
func set_camp(at: DVec3) -> void:
	camp = at.copy()
	camp_grazing = null
	var up := at.normalized()
	var side := up.tangent().to_v3()
	for ring in range(8, 61):
		for step in 36:
			var around := side.rotated(up.to_v3(), TAU * step / 36.0) * (ring * 5.0)
			var dir := at.add(DVec3.from_v3(around)).normalized()
			# Room for the whole herd, not one yellow point at an edge.
			if _grazing(dir) and _grazing(at.add(DVec3.from_v3(around * (1.0 + 8.0 / (ring * 5.0)))).normalized()):
				camp_grazing = planet.surface_point(dir)
				return


func _grazing(dir: DVec3) -> bool:
	return planet.biome(dir) == "steppe" and planet.height(dir) >= 1.0


## An animal that carried a rider joins the herd where the rider got off, and
## the herd grazes there from now on.
func take_back(at: DVec3) -> void:
	# Beside the rider, not inside them.
	var pos := planet.surface_point(at.add(at.tangent().scaled(1.5)).normalized())
	home = pos.copy()
	herd.push_front({"pos": pos, "goal": null, "rest": float(config.rest_max_s), "flee": 0.0})
	if herd.size() > int(config.herd):
		herd.pop_back()


func nearest(from: DVec3, range_m: float) -> int:
	var best := -1
	for i in herd.size():
		var d: float = herd[i].pos.distance_to(from)
		if d <= range_m:
			best = i
			range_m = d
	return best


func snapshot() -> Array:
	return herd.map(func(h: Dictionary) -> Array: return [h.pos.to_array(), h.goal != null, h.flee])


func apply_snapshot(list: Array) -> void:
	herd.clear()
	for h in list:
		var pos := DVec3.from_array(h[0])
		herd.append({"pos": pos, "goal": pos if h[1] else null, "rest": 0.0, "flee": h[2]})
	# A loaded game must know where the herd grazes.
	if not herd.is_empty() and home == null:
		home = herd[0].pos.copy()


func _spawn(by: DVec3) -> bool:
	var at: DVec3 = null
	if camp_grazing != null and by.distance_to(camp) < float(config.gone_m):
		at = camp_grazing
	if at == null or by.distance_to(at) >= float(config.gone_m):
		var up := by.normalized()
		var side := up.tangent().to_v3().rotated(up.to_v3(), _rng.randf() * TAU)
		at = planet.surface_point(by.add(DVec3.from_v3(side * float(config.spawn_m))).normalized())
		if not _grazing(at.normalized()):
			return false
	home = at.copy()
	for i in int(config.herd):
		herd.append({"pos": _near(home, float(config.roam_m)), "goal": null,
				"rest": _rng.randf() * float(config.rest_max_s), "flee": 0.0})
	return true


## A dry point on the ground near another. The point itself, if all are wet.
func _near(at: DVec3, spread: float) -> DVec3:
	var up := at.normalized()
	var side := up.tangent().to_v3().rotated(up.to_v3(), _rng.randf() * TAU)
	var dir := at.add(DVec3.from_v3(side * _rng.randf_range(0.5, spread))).normalized()
	if planet.height(dir) < 1.0:
		dir = home.normalized() if home != null else up
	return planet.surface_point(dir)


## Move toward `goal`. True when it is there.
func _move(h: Dictionary, goal: DVec3, step: float) -> bool:
	var to: DVec3 = goal.sub(h.pos)
	var d := to.length()
	if d <= step:
		h.pos = goal.copy()
		return true
	var dir: DVec3 = h.pos.add(to.scaled(step / d)).normalized()
	if planet.height(dir) < 0.5:
		return true
	h.pos = planet.surface_point(dir)
	return false
