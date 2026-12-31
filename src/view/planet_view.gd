class_name PlanetView
extends Node3D
## Streams terrain chunks (quadtree level of detail) and plants around the view.

## Milliseconds per frame for building plant cells.
const INTEGRATE_BUDGET_US := 4000
const PLANT_BUDGET_MS := 3.0
const TRUNK_RANGE_M := 320.0
## Physics layer bit of giant trunks, so that the camera can find them.
const TRUNK_LAYER := 2
## The view must move this far before the detail levels are chosen again.
const REFRESH_M := 2.0
const FORGET_FRAMES := 600
const SMALL_RANGE_M := 120.0
## Giants are built out to the horizon of the player, between these distances.
const GIANT_RANGE_M := 1700.0
const GIANT_MAX_RANGE_M := 3400.0
## A giant tree or a hill this tall still shows above the horizon.
const HORIZON_OBJECT_M := 150.0
## Giant cells with a centre farther than this draw the simple copies.
const GIANT_DETAIL_M := 450.0
## The loading cover waits for giant cells up to this distance only.
const FIRST_VIEW_M := 1200.0
## Small things that light the ground around them.
const GLOW_COLORS := {"glowsap": Color(0.40, 1.0, 0.75), "fiber": Color(1.0, 0.78, 0.40),
	"ferrite": Color(1.0, 0.55, 0.30)}

var planet: Planet
var sim: GameSim
var origin := DVec3.new()

var _max_level: int
var _grid: int
var _split: float
var _terrain_material := ShaderMaterial.new()
var _water_material := ShaderMaterial.new()
var _meshes: Dictionary
var _far_meshes: Dictionary
var _chunks := {}
var _centers := {}
var _pending := {}
var _queue: Array = []
var _done: Array = []
## Built chunks that are not shown yet.
var _arrived: Array = []
var _mutex := Mutex.new()
var _cells := {}
var _frame := 0
## The frame of the last choice of detail levels.
var _selected_at := 0
var _scatter_at := DVec3.new()
var _harvest_stamp := -1
var _max_tasks := clampi(OS.get_processor_count() - 1, 2, 12)
var _shown_from: DVec3
var _dirty := true
var _cell_queue: Array = []
var _known_harvested := {}
var _wanted_cells := {}
var _cell_jobs: CellJobs
## Computed plant cells that are not shown yet, as [cell, result].
var _ready_cells: Array = []


func setup(game: GameSim) -> void:
	sim = game
	planet = game.planet
	var t: Dictionary = planet.config.terrain
	# The finest level follows the planet size, so bigger planets need no code change.
	_max_level = Scatter.level_for(planet, float(t.finest_chunk_m))
	_grid = int(t.grid)
	_split = float(t.split_factor)
	_terrain_material.shader = preload("res://src/view/shaders/terrain.gdshader")
	_water_material.shader = preload("res://src/view/shaders/water.gdshader")
	var water: Dictionary = planet.config.get("water", {})
	for part: String in water:
		_water_material.set_shader_parameter(part, Vector3(water[part][0], water[part][1], water[part][2]))
	_meshes = FloraMeshes.build_all()
	_far_meshes = FloraMeshes.build_far()
	_cell_jobs = CellJobs.new(_prepare_cell)


## Worker tasks use this node, so wait for them before it goes away.
func _exit_tree() -> void:
	for n: Vector4i in _pending:
		WorkerThreadPool.wait_for_task_completion(_pending[n])
	_pending.clear()
	_cell_jobs.wait_all()


## True when nothing is left to build for the current view.
## Mesh cells along one cube face edge at the finest level.
func ground_cells() -> int:
	return (1 << _max_level) * _grid


func is_settled() -> bool:
	# `_dirty` means new chunks arrived and the next, finer level is not queued yet.
	return not _dirty and _pending.is_empty() and _queue.is_empty() and _cell_queue.is_empty() \
			and _cell_jobs.is_empty() and _ready_cells.is_empty()


## True when the near view is complete. Far giants can still arrive.
func is_ready_to_show() -> bool:
	return not _dirty and _pending.is_empty() and _queue.is_empty() \
			and (_cell_queue.is_empty() or _cell_queue[0][0] > FIRST_VIEW_M)


## How many chunk builds are waiting or running.
func chunks_to_build() -> int:
	return _pending.size() + _queue.size()


func visible_chunks() -> int:
	var n := 0
	for c in _chunks.values():
		n += 1 if c.node.visible else 0
	return n


func rebase(new_origin: DVec3) -> void:
	origin = new_origin
	for c in _chunks.values():
		c.node.position = c.center.sub(origin).to_v3()
	for c in _cells.values():
		c.node.position = c.center.sub(origin).to_v3()


func update(view_pos: DVec3, player_pos: DVec3) -> void:
	_frame += 1
	_integrate()
	if _dirty or _shown_from == null or view_pos.distance_to(_shown_from) > REFRESH_M:
		_select(view_pos)
	_launch()
	_forget()
	_update_plants(player_pos)


## Choose which chunks to show and which to build next.
func _select(view_pos: DVec3) -> void:
	FrameLog.add("detail level checks", 1)
	_dirty = false
	_shown_from = view_pos.copy()
	_selected_at = _frame
	_queue.clear()
	var shown: Array[Vector4i] = []
	for root in Quadtree.roots():
		_resolve(root, view_pos, shown)
	var visible_set := {}
	for n in shown:
		visible_set[n] = true
	for n: Vector4i in _chunks:
		var c: Dictionary = _chunks[n]
		c.node.visible = visible_set.has(n)
	# Coarse chunks first so the planet never has holes, then nearest first.
	# The keys are computed once; a sort with a callback was too slow here.
	var keyed: Array = []
	for n: Vector4i in _queue:
		keyed.append([n.y * 1000000.0 + _center(n).distance_to(view_pos), n])
	keyed.sort()
	_queue = keyed.map(func(k: Array) -> Vector4i: return k[1])


func _center(n: Vector4i) -> DVec3:
	if not _centers.has(n):
		var d := Quadtree.center_direction(n)
		_centers[n] = d.scaled(planet.radius + planet.height(d))
	return _centers[n]


func _resolve(n: Vector4i, view: DVec3, out: Array[Vector4i]) -> bool:
	if _chunks.has(n):
		_chunks[n].used = _frame
	elif not _pending.has(n):
		_queue.append(n)
	var size := Quadtree.size_m(n.y, planet.radius)
	if n.y < _max_level and _center(n).distance_to(view) - size * 0.7 < size * _split:
		var sub: Array[Vector4i] = []
		var covered := true
		for child in Quadtree.children(n):
			covered = _resolve(child, view, sub) and covered
		if covered:
			out.append_array(sub)
			return true
		if _chunks.has(n):
			out.append(n)
			return true
		return false
	if _chunks.has(n):
		out.append(n)
		return true
	var kids := Quadtree.children(n)
	for child in kids:
		if not _chunks.has(child):
			return false
	for child in kids:
		_chunks[child].used = _frame
	out.append_array(kids)
	return true


func _launch() -> void:
	while not _queue.is_empty() and _pending.size() < _max_tasks:
		var n: Vector4i = _queue.pop_front()
		if not _chunks.has(n) and not _pending.has(n):
			_pending[n] = WorkerThreadPool.add_task(_build.bind(n))


func _build(n: Vector4i) -> void:
	var data := ChunkBuilder.build(planet, n, _grid)
	_mutex.lock()
	_done.append(data)
	_mutex.unlock()


func _integrate() -> void:
	_mutex.lock()
	_arrived.append_array(_done)
	_done = []
	_mutex.unlock()
	# Many chunks can finish together. Showing them all at once makes one slow
	# frame, so the rest wait for the next frame.
	var start := Time.get_ticks_usec()
	while not _arrived.is_empty() and Time.get_ticks_usec() - start < INTEGRATE_BUDGET_US:
		var data: Dictionary = _arrived.pop_front()
		_dirty = true
		FrameLog.add("chunks shown", 1)
		var n: Vector4i = data.node
		WorkerThreadPool.wait_for_task_completion(_pending[n])
		_pending.erase(n)
		var node := MeshInstance3D.new()
		node.mesh = _array_mesh(data.mesh_verts, data.mesh_colors, PackedInt32Array(),
				_terrain_material, data.mesh_normals)
		node.position = data.center.sub(origin).to_v3()
		node.visible = false
		if data.has("water"):
			var water := MeshInstance3D.new()
			water.mesh = _array_mesh(data.water, PackedColorArray(), data.water_indices, _water_material, data.water_normals)
			water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(water)
		add_child(node)
		_chunks[n] = {"node": node, "center": data.center, "used": _frame}


func _array_mesh(verts: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, material: Material,
		normals := PackedVector3Array()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	if not normals.is_empty():
		arrays[Mesh.ARRAY_NORMAL] = normals
	if not indices.is_empty():
		arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


func _forget() -> void:
	if _frame % 60 != 0:
		return
	for n: Vector4i in _chunks.keys():
		# Age counts from the last choice. A player who stands still makes no new
		# choice, and the chunks on the screen must stay.
		if _selected_at - _chunks[n].used > FORGET_FRAMES:
			_chunks[n].node.queue_free()
			_chunks.erase(n)


func _update_plants(player_pos: DVec3) -> void:
	_rebuild_harvested()
	if player_pos.distance_to(_scatter_at) > 12.0:
		_scatter_at = player_pos.copy()
		_want_cells(player_pos)
	_ready_cells.append_array(_cell_jobs.finished())
	var start := Time.get_ticks_usec()
	while not _ready_cells.is_empty() and Time.get_ticks_usec() - start < PLANT_BUDGET_MS * 1000.0:
		var done: Array = _ready_cells.pop_front()
		if _wanted_cells.has(done[0]) and not _cells.has(done[0]):
			_add_cell(done[0], done[1])
	while not _cell_queue.is_empty() and not _cell_jobs.is_full():
		var next: Array = _cell_queue.pop_front()
		if not _cells.has(next[1]) and not _cell_jobs.has(next[1]):
			_cell_jobs.start(next[1])


## Only the cell that lost or regrew an item is built again.
func _rebuild_harvested() -> void:
	if sim.harvested.size() == _harvest_stamp:
		return
	_harvest_stamp = sim.harvested.size()
	var changed := {}
	for id: String in sim.harvested:
		if not _known_harvested.has(id):
			changed[id.substr(0, id.rfind(":"))] = true
	for id: String in _known_harvested:
		if not sim.harvested.has(id):
			changed[id.substr(0, id.rfind(":"))] = true
	_known_harvested = sim.harvested.duplicate()
	for cell: Vector4i in _cells.keys():
		if changed.has(Quadtree.key(cell)):
			var prepared: Dictionary = _cells[cell].prepared
			_drop_cell(cell)
			_add_cell(cell, prepared)


## How far giants can show for a player `height` metres above the sea.
static func giant_range(radius: float, height: float) -> float:
	var seen := sqrt(2.0 * radius * maxf(0.0, height)) + sqrt(2.0 * radius * HORIZON_OBJECT_M)
	return clampf(seen + 200.0, GIANT_RANGE_M, GIANT_MAX_RANGE_M)


func _want_cells(player_pos: DVec3) -> void:
	var wanted := {}
	# Plants are not drawn when far above the ground.
	if planet.altitude(player_pos) < 700.0:
		var giant := Scatter.level_for(planet, Scatter.GIANT_CELL_M)
		var small := Scatter.level_for(planet, Scatter.SMALL_CELL_M)
		for cell in Quadtree.nodes_near(planet, player_pos, giant,
				giant_range(planet.radius, player_pos.length() - planet.radius)):
			wanted[cell] = true
		for cell in Quadtree.nodes_near(planet, player_pos, small, SMALL_RANGE_M):
			wanted[cell] = false
	_wanted_cells = wanted
	for cell: Vector4i in _cells.keys():
		if not wanted.has(cell):
			_drop_cell(cell)
	_cell_queue.clear()
	var ground := player_pos.normalized().scaled(planet.radius)
	var waiting := {}
	for done: Array in _ready_cells:
		waiting[done[0]] = true
	for cell: Vector4i in wanted:
		var away := Quadtree.center_direction(cell).scaled(planet.radius).distance_to(ground)
		if not _cells.has(cell):
			if not waiting.has(cell):
				_cell_queue.append([away, cell])
		elif wanted[cell]:
			_set_trunks(_cells[cell], away < TRUNK_RANGE_M)
	_cell_queue.sort()


## Trunk collision exists only near the player, to keep the physics world small.
func _set_trunks(cell: Dictionary, wanted: bool) -> void:
	if wanted and cell.trunks == null:
		var holder := Node3D.new()
		for t in cell.trunk_list:
			var body := StaticBody3D.new()
			body.collision_layer = 1 | TRUNK_LAYER
			var shape := CylinderShape3D.new()
			shape.radius = t[1]
			shape.height = 20.0
			var col := CollisionShape3D.new()
			col.shape = shape
			body.add_child(col)
			body.transform = t[0]
			holder.add_child(body)
		cell.node.add_child(holder)
		cell.trunks = holder
	elif not wanted and cell.trunks != null:
		cell.trunks.queue_free()
		cell.trunks = null


func _drop_cell(cell: Vector4i) -> void:
	_cells[cell].node.queue_free()
	_cells.erase(cell)


## Runs on a worker thread: the plants of a cell and where they stand. It
## includes harvested ones, so a cell can be built again without this work.
func _prepare_cell(cell: Vector4i) -> Dictionary:
	var giant := cell.y == Scatter.level_for(planet, Scatter.GIANT_CELL_M)
	# Not _center(): its cache belongs to the main thread.
	var middle := Quadtree.center_direction(cell)
	var center := middle.scaled(planet.radius + planet.height(middle))
	var crash := planet.surface_point(sim.spawn_dir)
	var elder := planet.surface_point(sim.elder_dir)
	var plants: Array = []
	for item in Scatter.cell_items(planet, cell):
		# Keep the crash site clear.
		var ground: DVec3 = item.dir.scaled(planet.radius + item.height)
		if ground.distance_to(crash) < (45.0 if giant else 6.0) or ground.distance_to(elder) < 45.0:
			continue
		var up: Vector3 = item.dir.to_v3()
		var side: Vector3 = item.dir.tangent().to_v3()
		var basis := Basis(up.cross(side), up, -side).orthonormalized().rotated(up, item.yaw)
		var at := ground.sub(center).to_v3()
		var trunk: Array = []
		if giant:
			trunk = [Transform3D(basis, at + up * 9.0), FloraMeshes.TRUNKS[item.kind] * item.scale]
		plants.append([item, ground, Transform3D(basis.scaled_local(Vector3.ONE * item.scale), at), trunk])
	return {"giant": giant, "center": center, "plants": plants}


func _add_cell(cell: Vector4i, prepared: Dictionary) -> void:
	FrameLog.add("plant cells built", 1)
	var giant: bool = prepared.giant
	var center: DVec3 = prepared.center
	var holder := Node3D.new()
	holder.position = center.sub(origin).to_v3()
	add_child(holder)
	var items: Array[Dictionary] = []
	var by_kind := {}
	var trunks: Array = []
	var gather: Array = []
	for plant: Array in prepared.plants:
		var item: Dictionary = plant[0]
		if sim.is_harvested(item.id):
			continue
		var ground: DVec3 = plant[1]
		if not by_kind.has(item.kind):
			by_kind[item.kind] = []
		by_kind[item.kind].append(plant[2])
		items.append(item)
		if sim.items.nodes.has(item.kind):
			gather.append([item, ground.x, ground.y, ground.z])
		if giant:
			trunks.append(plant[3])
	for kind in by_kind:
		var node := _plant_node(_meshes[kind], by_kind[kind])
		if not giant:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(node)
		if giant and _far_meshes.has(kind):
			node.visibility_range_end = GIANT_DETAIL_M
			var far := _plant_node(_far_meshes[kind], by_kind[kind])
			far.visibility_range_begin = GIANT_DETAIL_M
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(far)
	_cells[cell] = {"node": holder, "center": center, "items": items, "giant": giant,
		"trunk_list": trunks, "trunks": null, "gather": gather, "prepared": prepared}
	if giant:
		var away := center.distance_to(_scatter_at)
		_set_trunks(_cells[cell], away < TRUNK_RANGE_M)


func _plant_node(mesh: Mesh, places: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in mm.instance_count:
		mm.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	return node


## Places of the nearest small things that glow, as [position, color].
func glow_spots(pos: DVec3, reach: float, most: int) -> Array:
	var found: Array = []
	for c in _cells.values():
		if c.giant or c.center.distance_to(pos) > reach + Scatter.SMALL_CELL_M:
			continue
		for g: Array in c.gather:
			if not GLOW_COLORS.has(g[0].kind) or sim.is_harvested(g[0].id):
				continue
			var at := DVec3.new(g[1], g[2], g[3])
			var away := at.distance_to(pos)
			if away < reach:
				found.append([away, at, GLOW_COLORS[g[0].kind]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found.slice(0, most).map(func(f: Array) -> Array: return [f[1], f[2]])


## The closest gatherable node within `reach`, or an empty Dictionary.
func nearest_node(pos: DVec3, reach: float, kind: String = "") -> Dictionary:
	var best := {}
	var best_d := reach * reach
	for c in _cells.values():
		if c.giant or c.center.distance_to(pos) > reach + Scatter.SMALL_CELL_M:
			continue
		# Plain floats: this runs every physics frame, so avoid new objects.
		for g: Array in c.gather:
			var x: float = g[1] - pos.x
			var y: float = g[2] - pos.y
			var z: float = g[3] - pos.z
			var d := x * x + y * y + z * z
			if d < best_d and (kind == "" or g[0].kind == kind) and not sim.is_harvested(g[0].id):
				best_d = d
				best = g[0]
	return best
