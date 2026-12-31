class_name Travel
extends RefCounted
## The flight between worlds. Each world keeps its own save. The player and the
## ship carry what is listed here. Logic only.

const HOME := "teyra"
## What a player takes to another world.
const CARRIED := ["inventory", "xp", "talents", "recent", "study", "health", "stamina", "water",
		"food", "flask", "water_grace", "food_grace", "deaths", "glided", "reached_orbit"]
## Metres above the ground where the ship arrives.
const ARRIVE_M := 1800.0


## Each world links to one other world.
static func other(world: String) -> String:
	return "vesh" if world == HOME else HOME


## What goes with the player and the ship.
static func pack(sim: GameSim, id: int) -> Dictionary:
	var p: Dictionary = sim.players[id]
	var bag := {}
	for key: String in CARRIED:
		bag[key] = p[key].duplicate(true) if p[key] is Dictionary or p[key] is Array else p[key]
	return {"player": bag, "repaired": sim.repaired.duplicate(true), "clock": sim.clock}


## Put the player in the ship, high over the camp of this world.
static func arrive(sim: GameSim, id: int, bag: Dictionary) -> void:
	var p: Dictionary = sim.players[id]
	for key: String in bag.player:
		p[key] = bag.player[key]
	sim.repaired = bag.repaired
	sim.clock = bag.clock
	p.in_ship = true
	p.riding = false
	p.mounted = false
	p.climbing = false
	p.pos = sim.planet.surface_point(sim.spawn_dir, ARRIVE_M)
	sim.ship_pos = sim.planet.surface_point(sim.spawn_dir)
	p.warps += 1
