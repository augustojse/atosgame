class_name PlanetView
extends Node3D
## Streams terrain chunks (quadtree level of detail) and plants around the view.

const MAX_TASKS := 6
const FORGET_FRAMES := 600
const SMALL_RANGE_M := 120.0
const GIANT_RANGE_M := 1700.0

var planet: Planet
var sim: GameSim
var origin := DVec3.new()

var _max_level: int
var _grid: int
var _split: float
var _collision_range: float
var _terrain_material := ShaderMaterial.new()
var _water_material := ShaderMaterial.new()
var _meshes: Dictionary
var _chunks := {}
var _centers := {}
var _pending := {}
var _queue: Array = []
var _done: Array = []
var _mutex := Mutex.new()
var _cells := {}
var _frame := 0
var _scatter_at := DVec3.new()
var _harvest_stamp := -1


func setup(game: GameSim) -> void:
	sim = game
	planet = game.planet
	var t: Dictionary = planet.config.terrain
	# The finest level follows the planet size, so bigger planets need no code change.
	_max_level = Scatter.level_for(planet, float(t.finest_chunk_m))
	_grid = int(t.grid)
	_split = float(t.split_factor)
	_collision_range = float(t.collision_range_m)
	_terrain_material.shader = preload("res://src/view/shaders/terrain.gdshader")
	_water_material.shader = preload("res://src/view/shaders/water.gdshader")
	_meshes = FloraMeshes.build_all()


## Worker tasks use this node, so wait for them before it goes away.
func _exit_tree() -> void:
	for n: Vector4i in _pending:
		WorkerThreadPool.wait_for_task_completion(_pending[n])
	_pending.clear()


## True when nothing is left to build for the current view.
func is_settled() -> bool:
	return _pending.is_empty() and _queue.is_empty()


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
		var solid: bool = c.node.visible and n.y == _max_level \
				and c.center.distance_to(player_pos) < _collision_range
		_set_collision(c, solid)
	_launch(view_pos)
	_forget()
	_update_plants(player_pos)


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


func _launch(view: DVec3) -> void:
	if _queue.is_empty():
		return
	# Coarse chunks first so the planet never has holes, then nearest first.
	_queue.sort_custom(func(a: Vector4i, b: Vector4i) -> bool:
		if a.y != b.y:
			return a.y < b.y
		return _center(a).distance_to(view) < _center(b).distance_to(view))
	while not _queue.is_empty() and _pending.size() < MAX_TASKS:
		var n: Vector4i = _queue.pop_front()
		_pending[n] = WorkerThreadPool.add_task(_build.bind(n))


func _build(n: Vector4i) -> void:
	var data := ChunkBuilder.build(planet, n, _grid)
	_mutex.lock()
	_done.append(data)
	_mutex.unlock()


func _integrate() -> void:
	_mutex.lock()
	var ready_list := _done
	_done = []
	_mutex.unlock()
	for data in ready_list:
		var n: Vector4i = data.node
		WorkerThreadPool.wait_for_task_completion(_pending[n])
		_pending.erase(n)
		var node := MeshInstance3D.new()
		node.mesh = _array_mesh(data.verts, data.colors, data.indices, _terrain_material)
		node.position = data.center.sub(origin).to_v3()
		node.visible = false
		if data.has("water"):
			var water := MeshInstance3D.new()
			water.mesh = _array_mesh(data.water, PackedColorArray(), data.water_indices, _water_material)
			water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(water)
		add_child(node)
		_chunks[n] = {"node": node, "center": data.center, "faces": data.faces,
			"body": null, "used": _frame}


func _array_mesh(verts: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	else:
		var normals := PackedVector3Array()
		normals.resize(verts.size())
		for c in _grid + 1:
			for r in _grid + 1:
				normals[r * (_grid + 1) + c] = Vector3.UP
		arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


func _set_collision(chunk: Dictionary, wanted: bool) -> void:
	if wanted and chunk.body == null:
		var body := StaticBody3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(chunk.faces)
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)
		chunk.node.add_child(body)
		chunk.body = body
	elif not wanted and chunk.body != null:
		chunk.body.queue_free()
		chunk.body = null


func _forget() -> void:
	if _frame % 60 != 0:
		return
	for n: Vector4i in _chunks.keys():
		if _frame - _chunks[n].used > FORGET_FRAMES:
			_chunks[n].node.queue_free()
			_chunks.erase(n)


func _update_plants(player_pos: DVec3) -> void:
	var stamp := sim.harvested.size()
	var moved := player_pos.distance_to(_scatter_at) > 12.0
	if not moved and stamp == _harvest_stamp:
		return
	if stamp != _harvest_stamp:
		_harvest_stamp = stamp
		for cell: Vector4i in _cells.keys():
			if not _cells[cell].giant:
				_drop_cell(cell)
	_scatter_at = player_pos.copy()
	var wanted := {}
	# Plants are not drawn when far above the ground.
	if planet.altitude(player_pos) < 700.0:
		var giant := Scatter.level_for(planet, Scatter.GIANT_CELL_M)
		var small := Scatter.level_for(planet, Scatter.SMALL_CELL_M)
		for cell in Quadtree.nodes_near(planet, player_pos, giant, GIANT_RANGE_M):
			wanted[cell] = true
		for cell in Quadtree.nodes_near(planet, player_pos, small, SMALL_RANGE_M):
			wanted[cell] = false
	for cell: Vector4i in _cells.keys():
		if not wanted.has(cell):
			_drop_cell(cell)
	for cell: Vector4i in wanted:
		if not _cells.has(cell):
			_add_cell(cell, wanted[cell])


func _drop_cell(cell: Vector4i) -> void:
	_cells[cell].node.queue_free()
	_cells.erase(cell)


func _add_cell(cell: Vector4i, giant: bool) -> void:
	var center := _center(cell)
	var holder := Node3D.new()
	holder.position = center.sub(origin).to_v3()
	add_child(holder)
	var items: Array[Dictionary] = []
	var by_kind := {}
	for item in Scatter.cell_items(planet, cell):
		if sim.is_harvested(item.id):
			continue
		# Keep the crash site clear.
		var ground: DVec3 = item.dir.scaled(planet.radius + item.height)
		var clear := 45.0 if giant else 6.0
		if ground.distance_to(sim.planet.surface_point(sim.spawn_dir)) < clear:
			continue
		if ground.distance_to(sim.planet.surface_point(sim.elder_dir)) < 45.0:
			continue
		var up: Vector3 = item.dir.to_v3()
		var side: Vector3 = item.dir.tangent().to_v3()
		var basis := Basis(up.cross(side), up, -side).orthonormalized().rotated(up, item.yaw)
		var at := ground.sub(center).to_v3()
		if not by_kind.has(item.kind):
			by_kind[item.kind] = []
		by_kind[item.kind].append(Transform3D(basis.scaled_local(Vector3.ONE * item.scale), at))
		items.append(item)
		if giant:
			var body := StaticBody3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = FloraMeshes.TRUNKS[item.kind] * item.scale
			shape.height = 20.0
			var col := CollisionShape3D.new()
			col.shape = shape
			body.add_child(col)
			body.transform = Transform3D(basis, at + up * 9.0)
			holder.add_child(body)
	for kind in by_kind:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _meshes[kind]
		mm.instance_count = by_kind[kind].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, by_kind[kind][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if not giant:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(node)
	_cells[cell] = {"node": holder, "center": center, "items": items, "giant": giant}


## The closest gatherable node within `reach`, or an empty Dictionary.
func nearest_node(pos: DVec3, reach: float, kind: String = "") -> Dictionary:
	var best := {}
	var best_d := reach
	for c in _cells.values():
		if c.giant:
			continue
		for item in c.items:
			if not sim.items.nodes.has(item.kind) or sim.is_harvested(item.id):
				continue
			if kind != "" and item.kind != kind:
				continue
			var d: float = item.dir.scaled(planet.radius + item.height).distance_to(pos)
			if d < best_d:
				best_d = d
				best = item
	return best
