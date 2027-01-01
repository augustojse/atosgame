class_name Galaxy
extends RefCounted
## The star systems and their worlds. The home system is made by hand
## (data/worlds.json). The others come from a seed (data/galaxy.json). A world
## id of a made world is "s<system>w<world>". Logic only.


## [{"name": String, "worlds": [{"id", "name"}]}], the home system first.
static func systems() -> Array:
	var d := GameData.load_json("galaxy")
	var made := GameData.load_json("worlds")
	var out := [{"name": d.home.name, "worlds": d.home.worlds.map(func(id: String) -> Dictionary:
			return {"id": id, "name": made.get(id, {}).get("name", "Teyra")})}]
	for s in int(d.systems):
		var worlds := []
		for w in int(d.worlds_per_system):
			var id := "s%dw%d" % [s + 1, w + 1]
			worlds.append({"id": id, "name": config(id).name})
		# A system takes the name of its first world.
		out.append({"name": worlds[0].name, "worlds": worlds})
	out.append({"name": d.rare.name, "rare": true,
			"worlds": [{"id": d.rare.world, "name": made[d.rare.world].name}]})
	return out


## The world at the end of the Long Garden.
static func rare_world() -> String:
	return GameData.load_json("galaxy").rare.world


## The number of far stars under which the player read a garden stone.
static func stars_read(garden: Array) -> int:
	var stars := {}
	for id: String in garden:
		if id.begins_with("s"):
			stars[system_of(id)] = true
	return stars.size()


## The way to the dead star opens when each far star has one stone read.
static func rare_open(garden: Array) -> bool:
	return stars_read(garden) >= int(GameData.load_json("galaxy").systems)


static func exists(id: String) -> bool:
	return systems().any(func(s: Dictionary) -> bool:
			return s.worlds.any(func(w: Dictionary) -> bool: return w.id == id))


static func name_of(id: String) -> String:
	for system: Dictionary in systems():
		for world: Dictionary in system.worlds:
			if world.id == id:
				return world.name
	return id


## The number of the system a world is in. 0 is home.
static func system_of(id: String) -> int:
	if id == rare_world():
		return int(GameData.load_json("galaxy").systems) + 1
	return int(id.get_slice("w", 0).trim_prefix("s")) if id.begins_with("s") else 0


## The items that a flight between two worlds uses: {} inside one system.
static func cost(from: String, to: String) -> Dictionary:
	if system_of(from) == system_of(to):
		return {}
	return {GameData.load_json("galaxy").jump_item: 1}


## What differs from data/planet.json on a world.
static func config(id: String) -> Dictionary:
	var made := GameData.load_json("worlds")
	if made.has(id):
		return made[id]
	var d := GameData.load_json("galaxy")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(d.seed), id])
	# Each made world has its own name, also from the other made worlds.
	var number := (system_of(id) - 1) * int(d.worlds_per_system) + int(id.get_slice("w", 1)) - 1
	var title := str(d.name_start[number % d.name_start.size()]) \
			+ str(d.name_end[(number * 3 + 1) % d.name_end.size()])
	var hue := rng.randf()
	var tint := Color.from_hsv(fposmod(hue + 0.5, 1.0), 0.3, 1.0) * 1.12
	var places: Array = []
	while places.size() < 8:
		var place := "%s %s" % [d.place_start[rng.randi() % d.place_start.size()],
				d.place_end[rng.randi() % d.place_end.size()]]
		if not places.has(place):
			places.append(place)
	var shape: Dictionary = d.shapes[number % d.shapes.size()]
	var out := {
		"name": title, "seed": rng.randi() % 100000000, "shape": shape.name,
		"radius_m": rng.randi_range(14, 21) * 200, "gravity": snappedf(rng.randf_range(5.5, 11.0), 0.1),
		"land_bias": rng.randf_range(0.06, 0.24), "continent_height_m": rng.randi_range(70, 130),
		"mountain_height_m": rng.randi_range(180, 300), "canyon_depth_m": rng.randi_range(60, 110),
		"day_length_s": rng.randi_range(12, 24) * 100,
		"palette": {
			"sand": _rgb(Color.from_hsv(fposmod(hue + 0.08, 1.0), 0.25, 0.62)),
			"forest": _rgb(Color.from_hsv(hue, 0.62, 0.58)),
			"steppe": _rgb(Color.from_hsv(fposmod(hue + 0.12, 1.0), 0.55, 0.74)),
			"fen": _rgb(Color.from_hsv(fposmod(hue + 0.5, 1.0), 0.35, 0.34)),
			"high": _rgb(Color.from_hsv(hue, 0.14, 0.70)),
			"rock": _rgb(Color.from_hsv(fposmod(hue + 0.05, 1.0), 0.35, 0.38)),
		},
		"water": {"deep": _rgb(Color.from_hsv(fposmod(hue + 0.45, 1.0), 0.8, 0.22)),
				"shallow": _rgb(Color.from_hsv(fposmod(hue + 0.45, 1.0), 0.45, 0.68))},
		"sky_tint": _rgb(tint),
		"region_names": places,
	}
	out.merge(shape.set, true)
	return out


static func _rgb(c: Color) -> Array:
	return [c.r, c.g, c.b]
