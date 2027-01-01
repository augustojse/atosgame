class_name Swimmer
extends RefCounted
## One large, calm animal that swims a circle in deep water. Its place follows
## from the clock alone, so a save or a network message holds nothing about
## it. Logic only.

var config: Dictionary
var _planet: Planet
var _middle: DVec3
var _east: DVec3
var _north: DVec3


func _init(planet: Planet, from: DVec3, cfg: Dictionary) -> void:
	config = cfg
	_planet = planet
	var home: Variant = _find_water(from)
	if home == null:
		return
	_middle = home
	_east = _middle.tangent()
	_north = _middle.cross(_east)


## False on a world with no deep water near the landing place.
func lives() -> bool:
	return _middle != null


## Where it is at this time. Its back breaks the surface from time to time.
func pos(clock: float) -> DVec3:
	var dir := _around(_middle, clock * float(config.speed) / float(config.circle_m),
			float(config.circle_m))
	var rise := maxf(0.0, sin(clock * TAU / float(config.rise_s))) * float(config.rise_m)
	return dir.scaled(_planet.radius - float(config.depth_m) + rise)


## The way that it swims.
func forward(clock: float) -> Vector3:
	return pos(clock + 1.0).sub(pos(clock)).to_v3().normalized()


func _around(middle: DVec3, angle: float, reach: float) -> DVec3:
	var east := middle.tangent()
	var north := middle.cross(east)
	var r := reach / _planet.radius
	return middle.add(east.scaled(cos(angle) * r)).add(north.scaled(sin(angle) * r)).normalized()


## The nearest place whose whole circle is deep, or null.
func _find_water(from: DVec3) -> Variant:
	var reach := float(config.search_from_m)
	while reach <= float(config.search_to_m):
		for i in 16:
			var middle := _around(from, TAU * i / 16.0, reach)
			if _deep(middle) and range(12).all(func(k: int) -> bool:
					return _deep(_around(middle, TAU * k / 12.0, float(config.circle_m)))):
				return middle
		reach += 100.0
	return null


func _deep(dir: DVec3) -> bool:
	return _planet.height(dir) < -float(config.min_depth_m)
