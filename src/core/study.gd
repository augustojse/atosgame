class_name Study
extends RefCounted
## What a player knows about each creature. Each step needs the one before:
## scan it, watch it, then help it. Logic only.

var data: Dictionary


func _init(d: Dictionary) -> void:
	data = d


## The record of one species for one player. Saved with the player.
static func entry(p: Dictionary, species: String) -> Dictionary:
	if not p.study.has(species):
		p.study[species] = {"seen": false, "watch": 0.0, "friend": false}
	return p.study[species]


func watched(p: Dictionary, species: String) -> bool:
	return float(p.study.get(species, {}).get("watch", 0.0)) >= float(data.watch_s)


static func friend(p: Dictionary, species: String) -> bool:
	return bool(p.study.get(species, {}).get("friend", false))


static func seen(p: Dictionary, species: String) -> bool:
	return bool(p.study.get(species, {}).get("seen", false))


## Count time near a scanned creature. True at the moment the watch is complete.
func watch(p: Dictionary, species: String, dt: float) -> bool:
	if not seen(p, species) or watched(p, species):
		return false
	entry(p, species).watch += dt
	return watched(p, species)
