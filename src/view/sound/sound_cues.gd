class_name SoundCues
extends RefCounted
## Turns a change in game state into the names of the sounds to play. It reads
## state only, so it works the same for the host and for a client.


## The parts of the state that can make a sound.
static func capture(sim: GameSim, id: int) -> Dictionary:
	var p: Dictionary = sim.players[id]
	return {"inventory": p.inventory.duplicate(), "health": float(p.health),
		"water": float(p.water), "food": float(p.food), "deaths": int(p.deaths),
		"buildings": sim.buildings.size(), "repaired": sim.repaired.size()}


static func between(before: Dictionary, after: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if after.deaths != before.deaths:
		out.append("hurt")
		return out
	var gained := false
	var spent := false
	for item in after.inventory.keys() + before.inventory.keys():
		var change: int = after.inventory.get(item, 0) - before.inventory.get(item, 0)
		gained = gained or change > 0
		spent = spent or change < 0
	if after.repaired > before.repaired:
		out.append("repair")
	elif after.buildings > before.buildings:
		out.append("build")
	elif gained:
		out.append("craft" if spent else "pickup")
	# A drink or a meal raises a need by much more than one tick can.
	if after.water - before.water > 5.0:
		out.append("drink")
	if after.food - before.food > 5.0:
		out.append("eat")
	if before.health - after.health >= 3.0:
		out.append("hurt")
	return out
