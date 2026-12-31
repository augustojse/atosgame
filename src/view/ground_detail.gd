class_name GroundDetail
extends Node3D
## Grass clumps and pebbles close to the player. They are decoration only, so
## they are not part of the game state and each computer makes its own.

const CELL_M := 25.0
const RANGE_M := 45.0
const CLUMPS := 11
const BLADE_TUFTS := 12
const PEBBLES := 14
const BUDGET_USEC := 2000
## Above this height the player is too far to see the detail.
const MAX_ALTITUDE_M := 120.0

var planet: Planet
var origin := DVec3.new()
## Points that stay clear, as [position, radius].
var clear: Array = []

var _cells := {}
var _queue: Array = []
var _wanted := {}
var _jobs: CellJobs
## Computed cells that are not shown yet, as [cell, result].
var _ready_cells: Array = []
var _at := DVec3.new()
var _level := 0
var _grass: ArrayMesh
var _pebble: ArrayMesh


func setup(world: Planet) -> void:
	planet = world
	_jobs = CellJobs.new(_prepare)
	_level = Scatter.level_for(planet, CELL_M)
	var blades := LowPoly.new()
	for i in 9:
		var a := TAU * i / 9.0 + i * 0.7
		var base := Vector3(cos(a), 0, sin(a)) * 0.14
		var side := Vector3(-sin(a), 0, cos(a)) * 0.035
		# The base is under the ground, so a tuft on a slope does not float.
		var low := base - Vector3(0, 0.25, 0)
		var tip := base * 2.2 + Vector3(0, 0.28 + 0.07 * (i % 3), 0)
		blades.tri(low - side, low + side, tip, Color.WHITE, low * 0.2)
	_grass = blades.mesh(LowPoly.material(0.0, 0.16))
	var stone := LowPoly.new()
	stone.blob(Vector3.ZERO, Vector3(0.16, 0.1, 0.13), Color.WHITE, 5, 3)
	_pebble = stone.mesh(LowPoly.material(0.0))


## Where the tufts and pebbles of one cell go. The same cell always gives the
## same answer. Each entry is [direction, height, size, yaw, color, is_pebble].
static func items(world: Planet, cell: Vector4i) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.seed_value, "ground", cell.x, cell.y, cell.z, cell.w])
	var b := Quadtree.bounds(cell)
	var spread := 2.0 / world.radius
	var out: Array = []
	for c in CLUMPS:
		var middle := Planet.face_direction(cell.x, b[0] + rng.randf() * b[2], b[1] + rng.randf() * b[2])
		var h := world.height(middle)
		if h < 1.5:
			continue
		var color := world.color(middle, h, 0.0).lightened(rng.randf_range(0.05, 0.22))
		var side := middle.tangent()
		var other := middle.cross(side)
		for i in BLADE_TUFTS:
			var d := middle.add(side.scaled(rng.randf_range(-spread, spread))) \
					.add(other.scaled(rng.randf_range(-spread, spread))).normalized()
			out.append([d, world.height(d), rng.randf_range(0.7, 1.4), rng.randf() * TAU, color, false])
	for i in PEBBLES:
		var d := Planet.face_direction(cell.x, b[0] + rng.randf() * b[2], b[1] + rng.randf() * b[2])
		var h := world.height(d)
		if h < 0.3:
			continue
		out.append([d, h, rng.randf_range(0.4, 1.6), rng.randf() * TAU,
				world.color(d, h, 0.0).lerp(Color(0.62, 0.60, 0.66), 0.65), true])
	return out


func rebase(new_origin: DVec3) -> void:
	origin = new_origin
	for c in _cells.values():
		c.node.position = c.center.sub(origin).to_v3()


## Worker threads use this node, so wait for them before it goes away.
func _exit_tree() -> void:
	_jobs.wait_all()


func update(player_pos: DVec3) -> void:
	if player_pos.distance_to(_at) > 8.0:
		_at = player_pos.copy()
		_want(player_pos)
	_ready_cells.append_array(_jobs.finished())
	var start := Time.get_ticks_usec()
	while not _ready_cells.is_empty() and Time.get_ticks_usec() - start < BUDGET_USEC:
		var done: Array = _ready_cells.pop_front()
		if _wanted.has(done[0]) and not _cells.has(done[0]):
			_add(done[0], done[1])
	while not _queue.is_empty() and not _jobs.is_full():
		var cell: Vector4i = _queue.pop_front()
		if not _cells.has(cell) and not _jobs.has(cell):
			_jobs.start(cell)


func is_settled() -> bool:
	return _queue.is_empty() and _jobs.is_empty() and _ready_cells.is_empty()


func instance_count() -> int:
	var total := 0
	for c in _cells.values():
		total += c.count
	return total


func _want(player_pos: DVec3) -> void:
	var wanted := {}
	if planet.altitude(player_pos) < MAX_ALTITUDE_M:
		for cell in Quadtree.nodes_near(planet, player_pos, _level, RANGE_M):
			wanted[cell] = true
	_wanted = wanted
	for cell: Vector4i in _cells.keys():
		if not wanted.has(cell):
			_cells[cell].node.queue_free()
			_cells.erase(cell)
	var waiting := {}
	for done: Array in _ready_cells:
		waiting[done[0]] = true
	var near: Array = []
	for cell: Vector4i in wanted:
		if not _cells.has(cell) and not waiting.has(cell):
			var away := Quadtree.center_direction(cell).scaled(player_pos.length()).distance_to(player_pos)
			near.append([away, cell])
	near.sort()
	_queue = near.map(func(n: Array) -> Vector4i: return n[1])


## Runs on a worker thread: where each tuft and pebble of a cell goes.
func _prepare(cell: Vector4i) -> Dictionary:
	var middle := Quadtree.center_direction(cell)
	var center := middle.scaled(planet.radius + planet.height(middle))
	var groups := [[], []]
	for item in items(planet, cell):
		var dir: DVec3 = item[0]
		var ground := dir.scaled(planet.radius + item[1])
		if clear.any(func(c: Array) -> bool: return ground.distance_to(c[0]) < c[1]):
			continue
		var up := dir.to_v3()
		var side := dir.tangent().to_v3()
		var basis := Basis(up.cross(side), up, -side).orthonormalized().rotated(up, item[3])
		groups[1 if item[5] else 0].append(
				[Transform3D(basis.scaled_local(Vector3.ONE * item[2]), ground.sub(center).to_v3()), item[4]])
	return {"center": center, "groups": groups}


func _add(cell: Vector4i, prepared: Dictionary) -> void:
	FrameLog.add("grass cells built", 1)
	var center: DVec3 = prepared.center
	var holder := Node3D.new()
	holder.position = center.sub(origin).to_v3()
	add_child(holder)
	var groups: Array = prepared.groups
	var count := 0
	for g in 2:
		if groups[g].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = _pebble if g == 1 else _grass
		many.instance_count = groups[g].size()
		for i in many.instance_count:
			many.set_instance_transform(i, groups[g][i][0])
			many.set_instance_color(i, groups[g][i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(node)
		count += many.instance_count
	_cells[cell] = {"node": holder, "center": center, "count": count}
