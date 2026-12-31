class_name Scatter
extends RefCounted
## Deterministic plant and resource placement per quadtree cell.
## The same seed and cell always give the same items, on every computer.

const GIANT_CELL_M := 400.0
const SMALL_CELL_M := 50.0
## Relative weights of small items per biome. "grass" is decoration.
const SMALL_MIX := {
	"forest": {"grass": 40, "fiber": 14, "reedwood": 12, "bulbfruit": 7, "stone": 6, "ferrite": 2, "glowsap": 3},
	"steppe": {"grass": 52, "fiber": 6, "stone": 14, "ferrite": 12, "reedwood": 3, "bulbfruit": 3},
	"fen": {"grass": 30, "fiber": 18, "glowsap": 20, "stone": 5, "reedwood": 5, "bulbfruit": 6},
	"highlands": {"grass": 18, "stone": 24, "ferrite": 18},
}
## Plants of the sea floor. The rest of the roll stays empty.
const SEA_MIX := {"kelp": 40, "reefbulb": 8}
## Sea plants grow where the water is deeper than this.
const SEA_PLANT_DEPTH_M := 3.5
const GIANT_MIX := {
	"forest": {"bell": 80, "frond": 20},
	"steppe": {"spire": 22, "frond": 4},
	"fen": {"frond": 40, "bell": 6},
	"highlands": {"spire": 20},
}


static func level_for(planet: Planet, cell_m: float) -> int:
	return maxi(0, roundi(log(planet.radius * PI * 0.5 / cell_m) / log(2.0)))


static func cell_items(planet: Planet, cell: Vector4i) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([planet.seed_value, cell.x, cell.y, cell.z, cell.w])
	var giant := cell.y == level_for(planet, GIANT_CELL_M)
	var mixes: Dictionary = GIANT_MIX if giant else SMALL_MIX
	var count := 46 if giant else 34
	var b := Quadtree.bounds(cell)
	var out: Array[Dictionary] = []
	for i in count:
		var d := Planet.face_direction(cell.x, b[0] + rng.randf() * b[2], b[1] + rng.randf() * b[2])
		var roll := rng.randf()
		var scale := rng.randf_range(0.75, 1.25)
		var yaw := rng.randf() * TAU
		var h := planet.height(d)
		var sea := not giant and h < -SEA_PLANT_DEPTH_M
		if not sea and (h < 0.8 or (giant and planet.in_clearing(d))):
			continue
		var kind := _pick(SEA_MIX, roll, true) if sea \
				else _pick(planet.plant_mix(d, mixes[planet.biome(d)]), roll, giant)
		if kind == "":
			continue
		out.append({
			"id": "%s:%d" % [Quadtree.key(cell), i], "kind": kind, "dir": d,
			"height": h, "scale": scale, "yaw": yaw,
		})
	return out


## Weighted choice. Sparse giant mixes leave part of the roll empty.
static func _pick(mix: Dictionary, roll: float, sparse: bool) -> String:
	var total := 0.0
	for k in mix:
		total += mix[k]
	var x := roll * (maxf(total, 100.0) if sparse else total)
	for k in mix:
		x -= mix[k]
		if x < 0.0:
			return k
	return ""


## Parse an item id back to the item, or return an empty Dictionary.
static func find(planet: Planet, id: String) -> Dictionary:
	var parts := id.split(":")
	if parts.size() != 5:
		return {}
	var cell := Vector4i(parts[0].to_int(), parts[1].to_int(), parts[2].to_int(), parts[3].to_int())
	if cell.x < 0 or cell.x > 5 or (cell.y != level_for(planet, GIANT_CELL_M) \
			and cell.y != level_for(planet, SMALL_CELL_M)):
		return {}
	for item in cell_items(planet, cell):
		if item.id == id:
			return item
	return {}
