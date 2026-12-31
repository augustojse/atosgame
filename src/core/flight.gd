class_name Flight
extends RefCounted
## Assisted arcade flight from the ground to orbit.


static func max_speed(planet: Planet, altitude: float, cfg: Dictionary) -> float:
	var air := clampf(1.0 - altitude / float(planet.config.atmosphere_m), 0.0, 1.0)
	return lerpf(float(cfg.space_speed), float(cfg.atmosphere_speed), sqrt(air))


## Returns {"pos": DVec3, "velocity": Vector3}. `wish` is a unit-length or
## shorter direction in world axes. A zero wish makes the ship hover.
## Climbing and descending are slower than level flight, so a launch takes time.
static func climb_speed(planet: Planet, altitude: float, cfg: Dictionary) -> float:
	var air := clampf(1.0 - altitude / float(planet.config.atmosphere_m), 0.0, 1.0)
	return float(cfg.atmosphere_climb_speed if air > 0.0 else cfg.space_climb_speed)


static func step(planet: Planet, cfg: Dictionary, pos: DVec3, velocity: Vector3,
		wish: Vector3, dt: float) -> Dictionary:
	var alt := planet.altitude(pos)
	var target := wish.limit_length(1.0) * max_speed(planet, alt, cfg)
	var out := pos.normalized().to_v3()
	var climb := target.dot(out)
	var limit := climb_speed(planet, alt, cfg)
	target += out * (clampf(climb, -limit, limit) - climb)
	var v := velocity.lerp(target, 1.0 - exp(-float(cfg.acceleration) * dt))
	var next := pos.add(DVec3.from_v3(v * dt))
	var dir := next.normalized()
	var up := dir.to_v3()
	var floor_radius := planet.radius + maxf(planet.height(dir), 0.0) + float(cfg.hover_clearance_m)
	if next.length() < floor_radius:
		next = dir.scaled(floor_radius)
		v -= up * minf(0.0, v.dot(up))
	var ceiling := planet.radius + float(cfg.max_range_m)
	if next.length() > ceiling:
		next = dir.scaled(ceiling)
		v -= up * maxf(0.0, v.dot(up))
	return {"pos": next, "velocity": v}
