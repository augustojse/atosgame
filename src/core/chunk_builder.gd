class_name ChunkBuilder
extends RefCounted
## Builds the mesh arrays of one terrain chunk. Safe to call on a worker thread.
## Vertices are relative to the chunk center, so 32-bit floats stay accurate.


static func build(planet: Planet, node: Vector4i, grid: int) -> Dictionary:
	var b := Quadtree.bounds(node)
	var step := b[2] / grid
	var center_dir := Quadtree.center_direction(node)
	var center := center_dir.scaled(planet.radius + planet.height(center_dir))
	var side := grid + 1
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var dirs: Array[DVec3] = []
	var heights := PackedFloat64Array()
	var has_water := false
	var water := PackedVector3Array()
	verts.resize(side * side)
	colors.resize(side * side)
	water.resize(side * side)
	var water_normals := PackedVector3Array()
	water_normals.resize(side * side)
	heights.resize(side * side)
	dirs.resize(side * side)
	for j in side:
		for i in side:
			var k := j * side + i
			var d := Planet.face_direction(node.x, b[0] + i * step, b[1] + j * step)
			var h := planet.height(d)
			dirs[k] = d
			heights[k] = h
			verts[k] = d.scaled(planet.radius + h).sub(center).to_v3()
			water[k] = d.scaled(planet.radius).sub(center).to_v3()
			water_normals[k] = d.to_v3()
			has_water = has_water or h < 0.0
	var spacing := Quadtree.size_m(node.y, planet.radius) / grid
	for j in side:
		for i in side:
			var k := j * side + i
			var di := heights[j * side + mini(i + 1, grid)] - heights[j * side + maxi(i - 1, 0)]
			var dj := heights[mini(j + 1, grid) * side + i] - heights[maxi(j - 1, 0) * side + i]
			var grad := Vector2(di, dj).length() / (2.0 * spacing)
			colors[k] = planet.color(dirs[k], heights[k], 1.0 - 1.0 / sqrt(1.0 + grad * grad))

	var holes := _hole_cells(planet, node, grid)
	var indices := PackedInt32Array()
	for j in grid:
		for i in grid:
			if holes.has(j * grid + i):
				continue
			var a := j * side + i
			indices.append_array([a, a + side, a + 1, a + 1, a + side, a + side + 1])
	var surface_count := indices.size()
	var faces := PackedVector3Array()
	faces.resize(surface_count)
	for i in surface_count:
		faces[i] = verts[indices[i]]

	_add_skirt(verts, colors, indices, grid, center_dir.to_v3() * -(spacing * 2.0 + 2.0), holes)

	var result := {
		"node": node, "center": center, "verts": verts, "colors": colors,
		"indices": indices, "faces": faces,
	}
	_add_flat_mesh(result, center_dir)
	if has_water:
		result["water"] = water
		result["water_normals"] = water_normals
		result["water_indices"] = indices.slice(0, surface_count)
	return result


## The drawn mesh: three vertices per triangle with the face normal, for flat
## low-poly shading. No shader math on screen derivatives, which gave invalid
## values on some drivers.
static func _add_flat_mesh(result: Dictionary, center_dir: DVec3) -> void:
	var verts: PackedVector3Array = result.verts
	var colors: PackedColorArray = result.colors
	var indices: PackedInt32Array = result.indices
	var out := PackedVector3Array()
	var normals := PackedVector3Array()
	var tints := PackedColorArray()
	var count := indices.size()
	out.resize(count)
	normals.resize(count)
	tints.resize(count)
	var up := center_dir.to_v3()
	for t in range(0, count, 3):
		var a := verts[indices[t]]
		var b := verts[indices[t + 1]]
		var c := verts[indices[t + 2]]
		var n := (c - a).cross(b - a)
		# Skirt walls are lit like the ground beside them.
		n = up if t >= result.faces.size() or n.length_squared() < 1e-10 else n.normalized()
		for k in 3:
			out[t + k] = verts[indices[t + k]]
			normals[t + k] = n
			tints[t + k] = colors[indices[t + k]]
	result["mesh_verts"] = out
	result["mesh_normals"] = normals
	result["mesh_colors"] = tints


## The mesh cells of this chunk that a dig block replaces, as j * grid + i.
## Only the finest chunks leave them out.
static func _hole_cells(planet: Planet, node: Vector4i, grid: int) -> Dictionary:
	var holes := {}
	if planet.dig_blocks.is_empty() \
			or node.y != Scatter.level_for(planet, float(planet.config.terrain.finest_chunk_m)):
		return holes
	for j in grid:
		for i in grid:
			var block := Vector3i(node.x, (node.z * grid + i) / DigField.BLOCK_CELLS,
					(node.w * grid + j) / DigField.BLOCK_CELLS)
			if planet.dig_blocks.has(block):
				holes[j * grid + i] = true
	return holes


## A downward strip around the edge hides cracks between levels of detail.
## Edge cells in `holes` get none, so that no wall stands inside a dug hole.
static func _add_skirt(verts: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, grid: int, down: Vector3, holes: Dictionary = {}) -> void:
	var side := grid + 1
	var edge := PackedInt32Array()
	for i in grid:
		edge.append(i)
	for j in grid:
		edge.append(j * side + grid)
	for i in grid:
		edge.append(grid * side + grid - i)
	for j in grid:
		edge.append((grid - j) * side)
	var first := verts.size()
	for k in edge:
		verts.append(verts[k] + down)
		colors.append(colors[k])
	var count := edge.size()
	for i in count:
		var n := (i + 1) % count
		var a := edge[i]
		var b := edge[n]
		# The mesh cell beside this piece of the edge.
		var cell := mini(mini(a / side, b / side), grid - 1) * grid \
				+ mini(mini(a % side, b % side), grid - 1)
		if holes.has(cell):
			continue
		indices.append_array([edge[i], edge[n], first + i, edge[n], first + n, first + i])
