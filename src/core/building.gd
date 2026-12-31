class_name Building
extends RefCounted
## Pieces that snap to a grid. Each base has its own flat grid on the planet,
## set by its first piece. A spot is {base, origin, yaw, key, rot}; the key is
## Vector4i(x, level, z, slot). Rules are in design/gdd/building.md.

const FLOOR := 0
const BLOCK := 1
const ROOF := 2
## A wall stands on the north (-Z) or the west (-X) edge of its cell.
const WALL_NORTH := 3
const WALL_WEST := 6
## A floor rests on ground at most this far below it, and this far above it.
const REST_M := 1.2
const BURIED_M := 1.5

var planet: Planet
var data: Dictionary
## [{"origin": DVec3, "yaw": float, "pieces": {key: [kind, rot]}}]
var bases: Array = []
## Goes up with each change, so that the view knows when to build again.
var revision := 0


func _init(on: Planet, config: Dictionary) -> void:
	planet = on
	data = config


func cell_m() -> float:
	return float(data.cell_m)


func count() -> int:
	var total := 0
	for base: Dictionary in bases:
		total += base.pieces.size()
	return total


func slot_kind(kind: String) -> String:
	return data.shapes[data.pieces[kind].shape].slot


## The grid axes of a base: x to the side, y up, -z along its heading.
func basis(origin: DVec3, yaw: float) -> Basis:
	var up := origin.normalized().to_v3()
	var side := origin.tangent().to_v3()
	side = (side - up * side.dot(up)).normalized()
	var forward := side.rotated(up, yaw)
	return Basis(forward.cross(up), up, -forward).orthonormalized()


## Where a piece stands, relative to the origin of its base.
func local_transform(key: Vector4i, rot: int) -> Transform3D:
	var at := Vector3(key.x, key.y, key.z) * cell_m()
	var turn := -rot * PI * 0.5
	if key.w == WALL_NORTH:
		at.z -= cell_m() * 0.5
		turn = 0.0
	elif key.w == WALL_WEST:
		at.x -= cell_m() * 0.5
		turn = PI * 0.5
	return Transform3D(Basis(Vector3.UP, turn), at)


## The spot a player means: walls go on the edge of their own cell that they
## face, floors and objects into the cell ahead. `turn` adds quarter turns.
func aim(kind: String, feet: DVec3, heading: Vector3, level_step: int, turn: int) -> Dictionary:
	var index := -1
	var nearest := float(data.join_m)
	for i in bases.size():
		var d: float = bases[i].origin.distance_to(feet)
		if d < nearest:
			nearest = d
			index = i
	var origin: DVec3
	var yaw := 0.0
	if index >= 0:
		origin = bases[index].origin
		yaw = bases[index].yaw
	else:
		var up := feet.normalized().to_v3()
		var side := feet.tangent().to_v3()
		side = (side - up * side.dot(up)).normalized()
		var flat := (heading - up * heading.dot(up)).normalized()
		yaw = snappedf(side.signed_angle_to(flat, up), deg_to_rad(15.0))
		origin = planet.surface_point(feet.normalized())
	var frame := basis(origin, yaw)
	var local := frame.transposed() * feet.sub(origin).to_v3()
	var facing := frame.transposed() * heading
	var rot := posmod(roundi(atan2(facing.x, -facing.z) / (PI * 0.5)) + turn, 4)
	var slot := slot_kind(kind)
	# Feet a little below a level still count as on it.
	var level := floori((local.y + 0.7) / cell_m()) + level_step
	var target := local
	if slot != "wall":
		target += Vector3(facing.x, 0, facing.z).normalized() * cell_m()
	var x := roundi(target.x / cell_m())
	var z := roundi(target.z / cell_m())
	var w := FLOOR if slot == "floor" else BLOCK if slot == "block" else ROOF
	if slot == "wall":
		w = WALL_NORTH if rot % 2 == 0 else WALL_WEST
		if rot == 1:
			x += 1
		elif rot == 2:
			z += 1
	return {"base": index, "origin": origin.to_array(), "yaw": yaw,
			"key": Vector4i(x, level, z, w), "rot": rot}


## The universe position of the middle of a spot.
func spot_position(spot: Dictionary) -> DVec3:
	var origin := DVec3.from_array(spot.origin)
	var at := local_transform(spot.key, spot.rot).origin + Vector3.UP
	return origin.add_v3(basis(origin, spot.yaw) * at)


## Height of the ground under a cell, in the grid of its base.
func _ground_under(origin: DVec3, frame: Basis, cell: Vector3i) -> float:
	var at := origin.add_v3(frame * (Vector3(cell.x, cell.y, cell.z) * cell_m()))
	var surface := planet.surface_point(at.normalized())
	return (frame.transposed() * surface.sub(origin).to_v3()).y


## True when every cell is on the ground, or near enough to one that is.
func _all_supported(origin: DVec3, yaw: float, pieces: Dictionary) -> bool:
	var frame := basis(origin, yaw)
	var cells := {}
	for key: Vector4i in pieces:
		cells[Vector3i(key.x, key.y, key.z)] = true
	# Steps from the ground. Going up a column is free, going sideways is not.
	var steps := {}
	var queue: Array[Vector3i] = []
	for cell: Vector3i in cells:
		var gap := cell.y * cell_m() - _ground_under(origin, frame, cell)
		if gap <= REST_M and gap >= -BURIED_M:
			steps[cell] = 0
			queue.append(cell)
	while not queue.is_empty():
		var cell: Vector3i = queue.pop_front()
		for move: Vector3i in [Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT,
				Vector3i.FORWARD, Vector3i.BACK,
				# The top of stairs or of a wall holds the floor beside it.
				Vector3i(1, 1, 0), Vector3i(-1, 1, 0), Vector3i(0, 1, 1), Vector3i(0, 1, -1)]:
			var next := cell + move
			var cost: int = steps[cell] + (0 if move == Vector3i.UP else 1)
			if cells.has(next) and cost <= int(data.span) and cost < steps.get(next, 99):
				steps[next] = cost
				queue.append(next)
	return steps.size() == cells.size()


## Why a piece cannot go here, or "" when it can.
func problem(kind: String, spot: Dictionary) -> String:
	if not data.pieces.has(kind) or not spot.key is Vector4i:
		return "Unknown piece."
	var index: int = spot.base
	if index >= bases.size():
		return "That base is gone."
	if count() >= int(data.budget):
		return "The world holds no more pieces."
	var origin: DVec3 = bases[index].origin if index >= 0 else DVec3.from_array(spot.origin)
	var yaw: float = bases[index].yaw if index >= 0 else float(spot.yaw)
	var pieces: Dictionary = bases[index].pieces if index >= 0 else {}
	var key: Vector4i = spot.key
	if pieces.has(key):
		return "That place is taken."
	var cell := Vector3i(key.x, key.y, key.z)
	if _ground_under(origin, basis(origin, yaw), cell) - key.y * cell_m() > BURIED_M:
		return "That is inside the ground."
	if planet.height(origin.normalized()) < 0.5:
		return "You cannot build on water."
	var with := pieces.duplicate()
	with[key] = [kind, spot.rot]
	if not _all_supported(origin, yaw, with):
		return "It needs the ground or a piece beside it."
	return ""


func place(kind: String, spot: Dictionary) -> bool:
	if problem(kind, spot) != "":
		return false
	var index: int = spot.base
	if index < 0:
		bases.append({"origin": DVec3.from_array(spot.origin), "yaw": float(spot.yaw), "pieces": {}})
		index = bases.size() - 1
	bases[index].pieces[spot.key] = [kind, int(spot.rot)]
	revision += 1
	return true


## The piece that a spot points at: its own slot, or else any in that cell.
func piece_at(spot: Dictionary) -> Variant:
	var index: int = spot.base
	if index < 0 or index >= bases.size() or not spot.key is Vector4i:
		return null
	var pieces: Dictionary = bases[index].pieces
	if pieces.has(spot.key):
		return spot.key
	for w: int in [BLOCK, WALL_NORTH, WALL_WEST, ROOF, FLOOR]:
		var key := Vector4i(spot.key.x, spot.key.y, spot.key.z, w)
		if pieces.has(key):
			return key
	return null


## True when the other pieces stay up without this one.
func can_remove(index: int, key: Vector4i) -> bool:
	var rest: Dictionary = bases[index].pieces.duplicate()
	rest.erase(key)
	return _all_supported(bases[index].origin, bases[index].yaw, rest)


## Take a piece away and return its kind.
func remove(index: int, key: Vector4i) -> String:
	var kind: String = bases[index].pieces[key][0]
	bases[index].pieces.erase(key)
	if bases[index].pieces.is_empty():
		bases.remove_at(index)
	revision += 1
	return kind


## Small, because the host sends it with the rest of the world.
func snapshot() -> Dictionary:
	var kinds: Array = data.pieces.keys()
	var list: Array = []
	for base: Dictionary in bases:
		var packed := PackedInt32Array()
		for key: Vector4i in base.pieces:
			var piece: Array = base.pieces[key]
			packed.append_array([kinds.find(piece[0]), key.x, key.y, key.z, key.w, piece[1]])
		list.append([base.origin.to_array(), base.yaw, packed])
	return {"kinds": kinds, "bases": list}


func apply(state: Dictionary) -> void:
	if state == snapshot():
		return
	bases.clear()
	for entry: Array in state.get("bases", []):
		var pieces := {}
		var packed: PackedInt32Array = entry[2]
		for i in range(0, packed.size(), 6):
			var kind: String = state.kinds[packed[i]]
			# A piece that this version no longer has is left out.
			if data.pieces.has(kind):
				pieces[Vector4i(packed[i + 1], packed[i + 2], packed[i + 3], packed[i + 4])] \
						= [kind, packed[i + 5]]
		if not pieces.is_empty():
			bases.append({"origin": DVec3.from_array(entry[0]), "yaw": float(entry[1]), "pieces": pieces})
	revision += 1
