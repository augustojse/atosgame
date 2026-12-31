class_name Finder
extends RefCounted
## Finds the nearest plant or ore of one kind, for a companion. It reads only a
## few new cells on each call, so that no frame is slow. Logic only.

const RANGE_M := 120.0
const CELLS_PER_CALL := 2

var planet: Planet
## cell -> [{"id", "kind", "pos"}]
var _cells := {}


func _init(p: Planet) -> void:
	planet = p


## The universe position of the nearest item, or null. `taken` tells whether an
## item was gathered. The answer improves while more cells are read.
func nearest(from: DVec3, kind: String, taken: Callable) -> Variant:
	var level := Scatter.level_for(planet, Scatter.SMALL_CELL_M)
	var best: Variant = null
	var reach := RANGE_M
	var fresh := 0
	var near := Quadtree.nodes_near(planet, from, level, RANGE_M)
	if _cells.size() > 400:
		_cells.clear()
	for cell in near:
		if not _cells.has(cell):
			if fresh >= CELLS_PER_CALL:
				continue
			fresh += 1
			_cells[cell] = Scatter.cell_items(planet, cell).map(func(item: Dictionary) -> Dictionary:
					return {"id": item.id, "kind": item.kind, "pos": planet.surface_point(item.dir)})
		for item: Dictionary in _cells[cell]:
			var away: float = from.distance_to(item.pos)
			if item.kind == kind and away < reach and not taken.call(item.id):
				reach = away
				best = item.pos
	return best
