class_name Story
extends RefCounted
## The first chapter: old survey beacons that tell the history, and the list of
## tasks. Logic only. The words are in data/story.json.

var data: Dictionary
## Where each survey beacon stands. The same on every computer.
var places: Array[DVec3] = []


func _init(planet: Planet, d: Dictionary, camp: DVec3) -> void:
	data = d
	var up := camp.normalized()
	var side := up.tangent().to_v3()
	for beacon: Dictionary in d.beacons:
		var out := side.rotated(up.to_v3(), float(beacon.turn))
		var want := camp.add(DVec3.from_v3(out * float(beacon.dist_m))).normalized()
		places.append(_dry(planet, want))
		# No giant plant grows over a beacon.
		planet.clearings.append(places[-1].normalized())


## The dry point nearest to `want`.
func _dry(planet: Planet, want: DVec3) -> DVec3:
	var side := want.tangent().to_v3()
	for ring in range(0, 40):
		for step in (1 if ring == 0 else 16):
			var around := side.rotated(want.to_v3(), TAU * step / 16.0) * (ring * 25.0)
			var dir := want.scaled(planet.radius).add_v3(around).normalized()
			if planet.height(dir) >= 4.0:
				return planet.surface_point(dir)
	return planet.surface_point(want)


## The beacon in reach of `pos`, or -1.
func near(pos: DVec3) -> int:
	for i in places.size():
		if places[i].distance_to(pos) <= float(data.read_m):
			return i
	return -1


## The first beacon that the player has not read, or -1 when all are read.
func next_unread(p: Dictionary) -> int:
	for i in places.size():
		if not p.logs.has(i) and not p.logs.has(float(i)):
			return i
	return -1
