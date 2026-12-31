class_name SaveGame
extends RefCounted
## Single-slot save. Only player changes and clocks are stored; the world
## comes back from its seed.

## Raise this when a change to generation would move saved objects.
const GENERATOR_VERSION := 2
const DEFAULT_PATH := "user://save.dat"


## The save of one world. The home world uses the given file itself.
static func world_path(base: String, world: String) -> String:
	if world == Travel.HOME:
		return base
	return "%s_%s.%s" % [base.get_basename(), world, base.get_extension()]


## The world the player is in.
static func read_world(base: String) -> String:
	var file := FileAccess.open(base + ".world", FileAccess.READ)
	if file == null:
		return Travel.HOME
	var world := file.get_as_text().strip_edges()
	return world if Galaxy.exists(world) else Travel.HOME


static func write_world(base: String, world: String) -> void:
	var file := FileAccess.open(base + ".world", FileAccess.WRITE)
	if file != null:
		file.store_string(world)


## Forget the other worlds, for a new game. The next save replaces the home one.
static func forget_worlds(base: String) -> void:
	var paths := [base + ".world"]
	for system: Dictionary in Galaxy.systems():
		for world: Dictionary in system.worlds:
			if world.id != Travel.HOME:
				paths.append(world_path(base, world.id))
	for path: String in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


static func write(sim: GameSim, view: Dictionary, path: String = DEFAULT_PATH) -> Error:
	var data := {"version": GENERATOR_VERSION, "seed": sim.planet.seed_value,
		"state": sim.save_state(), "view": view}
	# Write beside the old file first, so a crash cannot destroy the save.
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(data)
	file.close()
	return DirAccess.rename_absolute(temp, path)


## Returns the saved data, or an empty Dictionary when there is no usable save.
static func read(sim: GameSim, path: String = DEFAULT_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	# get_var() does not build objects, so a changed file cannot run code.
	var data: Variant = file.get_var()
	if not data is Dictionary or data.get("version") != GENERATOR_VERSION \
			or data.get("seed") != sim.planet.seed_value:
		return {}
	return data


static func apply(sim: GameSim, data: Dictionary) -> void:
	sim.load_state(data.state)
