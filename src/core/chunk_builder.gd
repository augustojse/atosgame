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

	var indices := PackedInt32Array()
	for j in grid:
		for i in grid:
			var a := j * side + i
			indices.append_array([a, a + side, a + 1, a + 1, a + side, a + side + 1])
	var surface_count := indices.size()
	var faces := PackedVector3Array()
	faces.resize(surface_count)
	for i in surface_count:
		faces[i] = verts[indices[i]]

	_add_skirt(verts, colors, indices, grid, center_dir.to_v3() * -(spacing * 2.0 + 2.0))

	var result := {
		"node": node, "center": center, "verts": verts, "colors": colors,
		"indices": indices, "faces": faces,
	}
	if has_water:
		result["water"] = water
		result["water_normals"] = water_normals
		result["water_indices"] = indices.slice(0, surface_count)
	return result


## A downward strip around the edge hides cracks between levels of detail.
static func _add_skirt(verts: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, grid: int, down: Vector3) -> void:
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
		indices.append_array([edge[i], edge[n], first + i, edge[n], first + n, first + i])
