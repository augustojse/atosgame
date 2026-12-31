class_name Regions
extends RefCounted
## Named regions of the planet and one giant landmark in each. The seed fixes
## them. Each place belongs to the region with the nearest centre. Logic only.

var data: Dictionary
var planet: Planet
## Unit directions, one for each region. The first one is at the camp.
var centres: Array[DVec3] = []
## Where the landmark of each region stands.
var landmarks: Array[DVec3] = []


func _init(p: Planet, d: Dictionary, camp: DVec3) -> void:
	planet = p
	data = d
	var rng := RandomNumberGenerator.new()
	rng.seed = p.seed_value + 505
	var up := camp.normalized()
	var side := up.tangent()
	var other := up.cross(side)
	var count: int = d.regions.size()
	for i in count:
		# Points spread evenly over a ball, turned so that point 0 is the camp.
		var along := 1.0 - 2.0 * i / float(count - 1) if i > 0 else 1.0
		var ring := sqrt(maxf(0.0, 1.0 - along * along))
		var turn := i * 2.39996 + rng.randf() * 0.4
		centres.append(up.scaled(along).add(side.scaled(ring * cos(turn))).add(
				other.scaled(ring * sin(turn))).normalized())
	planet.region_blend_m = float(d.blend_m)
	for i in count:
		var tone: Array = d.regions[i].get("tone", [0, 0, 0])
		planet.region_looks.append({"centre": centres[i].to_v3(),
				"tone": Color(tone[0], tone[1], tone[2]), "amount": d.regions[i].get("amount", 0.0),
				"land": d.regions[i].get("land", ""), "plants": d.regions[i].get("plants", {})})
	planet.seal_regions()
	for i in count:
		var want := centres[i]
		if i == 0:
			want = camp.add(DVec3.from_v3(side.to_v3() * float(d.home_landmark_m))).normalized()
		landmarks.append(_dry_near(want, i))
		planet.clearings.append(landmarks[i].normalized())


## The region of a place. `now` is the region the player was in: they stay in
## it until another centre is clearly nearer, so that the name does not flicker.
func at(pos: DVec3, now: int = -1) -> int:
	var dir := pos.normalized()
	var best := 0
	for i in range(1, centres.size()):
		if dir.distance_to(centres[i]) < dir.distance_to(centres[best]):
			best = i
	if now >= 0 and now < centres.size() \
			and dir.distance_to(centres[now]) - dir.distance_to(centres[best]) \
			< float(data.edge_m) / planet.radius:
		return now
	return best


## The landmark at this place, or -1.
func landmark_near(pos: DVec3) -> int:
	for i in landmarks.size():
		if pos.distance_to(landmarks[i]) <= float(data.found_m):
			return i
	return -1


## The first dry ground on rings around a direction, inside its own region.
func _dry_near(want: DVec3, region: int) -> DVec3:
	var side := want.tangent().to_v3()
	for ring in range(0, 40):
		for step in (1 if ring == 0 else 16):
			var around := side.rotated(want.to_v3(), TAU * step / 16.0) * (ring * 40.0)
			var dir := want.scaled(planet.radius).add_v3(around).normalized()
			if planet.height(dir) >= 4.0 and at(dir) == region:
				return planet.surface_point(dir)
	return planet.surface_point(want)
