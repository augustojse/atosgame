class_name Wreck
extends RefCounted
## A crashed cargo ship with crates and one guard machine. Logic only. The
## numbers are in data/wreck.json.

var data: Dictionary
var planet: Planet
## The middle of the wreck, or null when this world has none.
var centre: DVec3 = null
var crates: Array[DVec3] = []
## Where the guard waits when nobody is near.
var post: DVec3
var guard_pos: DVec3
var guard_health := 0
## The guard sleeps until this time after it was beaten.
var down_until := 0.0
var _cool := 0.0


func _init(on: Planet, d: Dictionary, camp: DVec3) -> void:
	planet = on
	data = d
	if d.crates.is_empty():
		return
	var up := camp.normalized()
	var out := up.tangent().to_v3().rotated(up.to_v3(), float(d.turn))
	centre = Village.flat_spot(planet, camp.add(DVec3.from_v3(out * float(d.dist_m))).normalized())
	var side := centre.normalized().tangent().to_v3()
	for i in d.crates.size():
		var at := side.rotated(centre.normalized().to_v3(), TAU * i / d.crates.size()) * 6.0
		crates.append(planet.surface_point(centre.add(DVec3.from_v3(at)).normalized()))
	post = planet.surface_point(centre.add(DVec3.from_v3(side.rotated(centre.normalized().to_v3(), 1.0) * 10.0)).normalized())
	guard_pos = post.copy()
	guard_health = int(d.guard.health)
	planet.clearings.append(centre.normalized())
	for crate in crates:
		planet.clearings.append(crate.normalized())


func awake(clock: float) -> bool:
	return centre != null and clock >= down_until


## The crate in reach of `pos`, or -1.
func near(pos: DVec3) -> int:
	for i in crates.size():
		if crates[i].distance_to(pos) <= float(data.open_m):
			return i
	return -1


func in_strike(pos: DVec3, clock: float) -> bool:
	return awake(clock) and guard_pos.distance_to(pos) <= float(data.guard.strike_m)


## One blow. True when the guard goes down.
func strike(clock: float, day_s: float) -> bool:
	guard_health -= 1
	_cool = maxf(_cool, float(data.guard.stun_s))
	if guard_health > 0:
		return false
	down_until = clock + float(data.guard.down_days) * day_s
	guard_health = int(data.guard.health)
	return true


## `people` is [{"id": int, "pos": DVec3}]. Returns the id the guard hits, or 0.
func tick(dt: float, clock: float, people: Array) -> int:
	if not awake(clock):
		return 0
	var g: Dictionary = data.guard
	_cool = maxf(0.0, _cool - dt)
	var target: Dictionary = {}
	var best := float(g.sight_m)
	for who: Dictionary in people:
		var away: float = guard_pos.distance_to(who.pos)
		if away < best and centre.distance_to(who.pos) <= float(g.leash_m):
			best = away
			target = who
	var goal: DVec3 = post if target.is_empty() else target.pos
	var to := goal.sub(guard_pos)
	var far := to.length()
	var stop := 0.5 if target.is_empty() else float(g.reach_m) * 0.8
	if far > stop:
		var step := minf(float(g.speed) * dt, far - stop)
		guard_pos = planet.surface_point(guard_pos.add(to.scaled(step / far)).normalized())
	if target.is_empty():
		guard_health = int(g.health)
		return 0
	if guard_pos.distance_to(target.pos) <= float(g.reach_m) and _cool == 0.0:
		_cool = float(g.cooldown_s)
		return int(target.id)
	return 0


func snapshot() -> Array:
	return [] if centre == null else [guard_pos.to_array(), guard_health, down_until]


func apply(s: Array) -> void:
	if s.is_empty() or centre == null:
		return
	guard_pos = DVec3.from_array(s[0])
	guard_health = int(s[1])
	down_until = float(s[2])
