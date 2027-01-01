class_name Giants
extends RefCounted
## How the giant of each world looks. The made worlds get theirs from a seed.
## The size of the back and the walk are the same, so the climb works on all.


static func look(world: String) -> Dictionary:
	var made := GameData.load_json("giants")
	if made.has(world):
		return made[world]
	# Count through the made worlds, so that neighbours differ in shape.
	var number := (Galaxy.system_of(world) - 1) * 2 + int(world.get_slice("w", 1)) - 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(GameData.load_json("galaxy").seed), world, "giant"])
	var hue := rng.randf()
	var second := fposmod(hue + rng.randf_range(0.25, 0.6), 1.0)
	return {
		"legs": [4, 8, 6][number % 3], "growth": ["spires", "caps", "shrubs"][(number / 2) % 3],
		"head": ["crest", "horns", "tusks"][number % 3],
		"neck": snappedf(rng.randf_range(0.7, 1.4), 0.1), "tail": rng.randi_range(3, 6),
		"skin": _rgb(Color.from_hsv(hue, 0.45, 0.48)),
		"back": _rgb(Color.from_hsv(fposmod(hue + 0.1, 1.0), 0.55, 0.45)),
		"flank": _rgb(Color.from_hsv(hue, 0.40, 0.58)),
		"belly": _rgb(Color.from_hsv(hue, 0.20, 0.72)),
		"moss": _rgb(Color.from_hsv(fposmod(hue + 0.18, 1.0), 0.55, 0.62)),
		"crown": _rgb(Color.from_hsv(second, 0.60, 0.80)),
		"glow": _rgb(Color.from_hsv(second, 0.45, 1.0)),
		"plate": _rgb(Color.from_hsv(fposmod(second + 0.2, 1.0), 0.40, 0.75)),
	}


static func _rgb(c: Color) -> Array:
	return [c.r, c.g, c.b]
