class_name SaveGame
extends RefCounted
## Single-slot save. Only player changes and clocks are stored; the world
## comes back from its seed.

## Raise this when a change to generation would move saved objects.
const GENERATOR_VERSION := 2
const DEFAULT_PATH := "user://save.dat"


static func write(sim: GameSim, view: Dictionary, path: String = DEFAULT_PATH) -> Error:
	var data := {"version": GENERATOR_VERSION, "seed": sim.planet.seed_value,
		"state": sim.snapshot(), "view": view}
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
	sim.apply_snapshot(data.state, -1)
