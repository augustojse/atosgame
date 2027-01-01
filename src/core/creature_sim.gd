class_name CreatureSim
extends RefCounted
## The Orrun: a fixed loop walked by clock time, plus stress and shaking.
## Logic only. Position is a pure function of `route_time`, so it is easy to
## save, test and send to other players.

var planet: Planet
var config: Dictionary
var center: DVec3
var loop_angle: float
var route_time: float = 0.0
var stress: float = 0.0
var warning_left: float = 0.0
var shake_left: float = 0.0
var alarm_left: float = 0.0

var pos: DVec3
var heading: DVec3
var speed: float = 0.0
var state: String = "walking"

var _axis_a: DVec3
var _axis_b: DVec3
var _segments: Array = []
var _period: float = 0.0


## `near` is the point the loop passes by at time zero.
func _init(p: Planet, cfg: Dictionary, near: DVec3) -> void:
	planet = p
	config = cfg
	loop_angle = float(cfg.loop_length_m) / TAU / planet.radius
	var toward := near.tangent()
	center = near.scaled(cos(loop_angle * 1.25)).add(toward.scaled(sin(loop_angle * 1.25))).normalized()
	_axis_a = near.sub(center.scaled(near.dot(center))).normalized()
	_axis_b = center.cross(_axis_a)
	_build_schedule()
	refresh(true)


## Segments are [duration, state, start fraction, end fraction] of the loop.
func _build_schedule() -> void:
	var stops := int(config.graze_stops)
	var walk_total := float(config.loop_length_m) / float(config.walk_speed)
	for i in stops:
		var from := float(i) / stops
		var to := float(i + 1) / stops
		_segments.append([walk_total / stops, "walking", from, to])
		_segments.append([float(config.graze_s), "grazing", to, to])
		if i == 1:
			_segments.append([float(config.drink_s), "drinking", to, to])
	for s in _segments:
		_period += s[0]


func _direction(fraction: float) -> DVec3:
	var a := fraction * TAU
	var on_circle := _axis_a.scaled(cos(a)).add(_axis_b.scaled(sin(a)))
	return center.scaled(cos(loop_angle)).add(on_circle.scaled(sin(loop_angle))).normalized()


## `night` makes the Orrun rest, so its route clock stops.
func tick(dt: float, night: bool, sprinting_riders: int, jumps: int) -> void:
	if shake_left > 0.0:
		shake_left = maxf(0.0, shake_left - dt)
		if shake_left == 0.0:
			alarm_left = float(config.alarm_s)
			stress = 0.0
	elif warning_left > 0.0:
		warning_left = maxf(0.0, warning_left - dt)
		if warning_left == 0.0:
			shake_left = float(config.shake_s)
	else:
		alarm_left = maxf(0.0, alarm_left - dt)
		var gain := float(config.gain_sprint) * sprinting_riders * dt + float(config.gain_jump) * jumps
		if gain > 0.0:
			stress = minf(100.0, stress + gain)
		else:
			stress = maxf(0.0, stress - float(config.calm) * dt)
		if stress >= 100.0:
			warning_left = float(config.warning_s)
	var moved := not night and warning_left == 0.0 and shake_left == 0.0
	if moved:
		route_time += dt
	refresh(night)


## Recompute position, heading and state from the route clock.
func refresh(night: bool) -> void:
	var t := fposmod(route_time, _period)
	for s in _segments:
		if t <= s[0]:
			var fraction := lerpf(s[2], s[3], t / s[0]) if s[0] > 0.0 else float(s[2])
			var dir := _direction(fraction)
			var ahead := _direction(fraction + 0.004)
			pos = planet.surface_point(dir)
			if pos.length() < planet.radius:
				pos = dir.scaled(planet.radius)
			var d := ahead.sub(dir)
			heading = d.sub(dir.scaled(d.dot(dir))).normalized()
			state = "resting" if night else s[1]
			speed = float(config.walk_speed) if state == "walking" else 0.0
			return
		t -= s[0]


## Local frame of the body: x right, y up, -z forward. Origin at the shoulders.
func body_origin() -> DVec3:
	var up := pos.normalized()
	var lift := float(config.shoulder_height_m)
	if state == "resting":
		lift *= 0.35
	# A floating giant rises and sinks slowly.
	if config.look.has("float_m"):
		lift += sin(route_time * 0.35) * 1.5
	return pos.add(up.scaled(lift))


func floats() -> bool:
	return config.look.has("float_m")


func body_basis() -> Basis:
	var up := pos.normalized().to_v3()
	var forward := heading.to_v3()
	forward = (forward - up * forward.dot(up)).normalized()
	return Basis(forward.cross(up), up, -forward).orthonormalized()


## Height of the walkable back above the body origin.
func deck_height(x: float, z: float) -> float:
	var nx := x / (float(config.deck_half_width_m) + 2.0)
	var nz := z / (float(config.deck_half_length_m) + 6.0)
	return 6.0 - 3.0 * nx * nx - 2.0 * nz * nz


func on_deck(x: float, z: float) -> bool:
	return absf(x) <= float(config.deck_half_width_m) and absf(z) <= float(config.deck_half_length_m)


func to_universe(local: Vector3) -> DVec3:
	return body_origin().add_v3(body_basis() * local)


func to_local(point: DVec3) -> Vector3:
	return body_basis().inverse() * point.sub(body_origin()).to_v3()


func snapshot() -> Dictionary:
	return {"route_time": route_time, "stress": stress, "warning": warning_left,
		"shake": shake_left, "alarm": alarm_left}


func apply_snapshot(s: Dictionary, night: bool) -> void:
	route_time = s.route_time
	stress = s.stress
	warning_left = s.warning
	shake_left = s.shake
	alarm_left = s.alarm
	refresh(night)
