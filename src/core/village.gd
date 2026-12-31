class_name Village
extends RefCounted
## A small settlement with people who ask for things and pay for them. Logic
## only. The people and the words are in data/village.json.

var data: Dictionary
var planet: Planet
## The middle of the village, or null when this world has none.
var centre: DVec3 = null
## Where each person stands. The same on every computer.
var places: Array[DVec3] = []


func _init(on: Planet, d: Dictionary, camp: DVec3) -> void:
	planet = on
	data = d
	if d.people.is_empty():
		return
	var up := camp.normalized()
	var out := up.tangent().to_v3().rotated(up.to_v3(), float(d.turn))
	centre = flat_spot(planet, camp.add(DVec3.from_v3(out * float(d.dist_m))).normalized())
	var side := centre.normalized().tangent().to_v3()
	for i in d.people.size():
		var at := side.rotated(centre.normalized().to_v3(), TAU * i / d.people.size()) * 5.0
		places.append(planet.surface_point(centre.add(DVec3.from_v3(at)).normalized()))
	# No giant plant grows in the village.
	for place in places:
		planet.clearings.append(place.normalized())
	planet.clearings.append(centre.normalized())


## The dry and level point nearest to `want`.
static func flat_spot(planet: Planet, want: DVec3) -> DVec3:
	var side := want.tangent().to_v3()
	for ring in range(0, 30):
		for step in (1 if ring == 0 else 16):
			var around := side.rotated(want.to_v3(), TAU * step / 16.0) * (ring * 20.0)
			var dir := want.scaled(planet.radius).add_v3(around).normalized()
			var h := planet.height(dir)
			var level := h > 3.0
			for axis: Vector3 in [side, side.cross(want.to_v3())]:
				var beside := dir.scaled(planet.radius).add_v3(axis * 9.0).normalized()
				level = level and absf(planet.height(beside) - h) < 1.5
			if level:
				return planet.surface_point(dir)
	return planet.surface_point(want)


## The person in reach of `pos`, or -1.
func near(pos: DVec3) -> int:
	for i in places.size():
		if places[i].distance_to(pos) <= float(data.talk_m):
			return i
	return -1


## The task a person has for a player now, or {} when all are done.
func task(p: Dictionary, person: int) -> Dictionary:
	var tasks: Array = data.people[person].tasks
	var done := int(p.quests.get(str(person), 0))
	return tasks[done] if done < tasks.size() else {}


## "6 ferrite, 2 fiber"
static func list(items: Dictionary) -> String:
	var parts := PackedStringArray()
	for item: String in items:
		parts.append("%d %s" % [int(items[item]), item.replace("_", " ")])
	return ", ".join(parts)
