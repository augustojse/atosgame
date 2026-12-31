class_name SkitterSim
extends RefCounted
## Night scavengers of the Lantern Fen. A pack appears near a player, chases,
## bites, and runs from fire. Logic only.

var planet: Planet
var config: Dictionary
## [{"pos": DVec3, "bite": float, "flee": float}]
var pack: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()
var _wait: float = 0.0


func _init(p: Planet, cfg: Dictionary) -> void:
	planet = p
	config = cfg
	_rng.seed = p.seed_value + 303


## `targets` maps player id -> position for players who can be hunted.
## `fires` are campfire positions. Returns the ids bitten in this step.
func tick(dt: float, night: bool, targets: Dictionary, fires: Array) -> Array:
	var bitten: Array = []
	if not night:
		pack.clear()
		return bitten
	_wait = maxf(0.0, _wait - dt)
	if pack.is_empty() and _wait == 0.0:
		for id in targets:
			if planet.biome(targets[id].normalized()) == "fen":
				_spawn(targets[id])
				break
	for s in pack.duplicate():
		s.bite = maxf(0.0, s.bite - dt)
		s.flee = maxf(0.0, s.flee - dt)
		var id_near: Variant = null
		var near := float(config.give_up_m)
		for id in targets:
			var d: float = s.pos.distance_to(targets[id])
			if d < near:
				near = d
				id_near = id
		var away: DVec3 = null
		for fire: DVec3 in fires:
			if s.pos.distance_to(fire) < float(config.fire_fear_m):
				away = fire
		if away != null:
			_move(s, s.pos.sub(away), dt)
		elif id_near == null:
			pack.erase(s)
		elif s.flee > 0.0:
			_move(s, s.pos.sub(targets[id_near]), dt)
		elif near > float(config.bite_range_m):
			_move(s, targets[id_near].sub(s.pos), dt)
		elif s.bite == 0.0:
			s.bite = float(config.bite_cooldown_s)
			bitten.append(id_near)
	return bitten


## Push away every skitter close to `from`. Returns how many moved.
func push(from: DVec3, reach := 1.0) -> int:
	var n := 0
	for s in pack:
		if s.pos.distance_to(from) <= float(config.push_range_m) * reach:
			s.flee = float(config.push_flee_s)
			n += 1
	return n


func snapshot() -> Array:
	return pack.map(func(s: Dictionary) -> Array: return [s.pos.to_array(), s.bite, s.flee])


func apply_snapshot(list: Array) -> void:
	pack.clear()
	for s in list:
		pack.append({"pos": DVec3.from_array(s[0]), "bite": s[1], "flee": s[2]})


func _spawn(around: DVec3) -> void:
	_wait = float(config.pack_wait_s)
	var side := around.tangent()
	var other := around.normalized().cross(side)
	var a := _rng.randf() * TAU
	for i in int(config.pack_size):
		var offset := side.scaled(cos(a + i * 0.15)).add(other.scaled(sin(a + i * 0.15)))
		var dir := around.add(offset.scaled(float(config.spawn_m))).normalized()
		pack.append({"pos": planet.surface_point(dir), "bite": 0.0, "flee": 0.0})


func _move(s: Dictionary, toward: DVec3, dt: float) -> void:
	var up: DVec3 = s.pos.normalized()
	var flat := toward.sub(up.scaled(toward.dot(up)))
	if flat.length() < 0.01:
		return
	var dir: DVec3 = s.pos.add(flat.normalized().scaled(float(config.speed) * dt)).normalized()
	s.pos = dir.scaled(planet.radius + maxf(planet.height(dir), 0.0))
