extends TestCase


func _planet() -> Planet:
	return Planet.new(GameData.load_json("planet"))


func test_dvec3_keeps_millimetres_far_from_origin() -> void:
	var far := DVec3.new(1000000.0, 0, 0)
	check_near(far.add_v3(Vector3(0.001, 0, 0)).sub(far).x, 0.001, 0.0000001, "64-bit step")


func test_same_seed_gives_same_planet() -> void:
	var a := _planet()
	var b := _planet()
	var d := DVec3.new(0.3, -0.5, 0.8).normalized()
	check_eq(a.height(d), b.height(d), "height")
	check(a.find_spawn().distance_to(b.find_spawn()) == 0.0, "spawn point")


func test_spawn_is_dry_forest_near_water() -> void:
	var p := _planet()
	var d := p.find_spawn()
	check(p.height(d) > 0.0, "spawn above water")
	check_eq(p.biome(d), "forest", "spawn biome")
	check(p.near_water(d, 90.0) or p.near_water(d, 150.0), "water within 150 m")


func test_children_tile_their_parent() -> void:
	var parent := Vector4i(2, 1, 1, 0)
	var b := Quadtree.bounds(parent)
	for child in Quadtree.children(parent):
		var c := Quadtree.bounds(child)
		check(c[0] >= b[0] and c[0] + c[2] <= b[0] + b[2] + 0.000001, "child inside parent (u)")
		check_near(c[2], b[2] * 0.5, 0.000001, "child width")


## The player stands on Planet.ground(), so it must match the drawn triangles.
func test_the_ground_under_the_player_is_the_drawn_mesh() -> void:
	var planet := GameSim.create().planet
	var level := Scatter.level_for(planet, 50.0)
	var grid := 24
	for dir: DVec3 in [DVec3.new(0.3, 0.2, 0.9).normalized(), DVec3.new(-0.8, 0.5, 0.1).normalized(),
			DVec3.new(0.2, -0.9, -0.4).normalized(), planet.canyon_center()]:
		var cell: Vector4i = Quadtree.nodes_near(planet, dir.scaled(planet.radius), level, 60.0)[0]
		var chunk := ChunkBuilder.build(planet, cell, grid)
		var center: DVec3 = chunk.center
		var worst := 0.0
		for t in range(0, chunk.faces.size(), 3 * 37):
			var point: DVec3 = center.add_v3((chunk.faces[t] * 0.5 + chunk.faces[t + 1] * 0.3 + chunk.faces[t + 2] * 0.2))
			var ground: Dictionary = planet.ground(point.normalized(), (1 << level) * grid)
			worst = maxf(worst, absf(float(ground.radius) - point.length()))
		check(worst < 0.03, "ground differs from the mesh by %f m near face %d" % [worst, cell.x])


func test_cube_faces_wind_outward() -> void:
	for face: Array in Planet.FACES:
		var n: Vector3 = face[0]
		check_eq((face[1] as Vector3).cross(face[2]), n, "u x v equals the face normal")


func test_neighbour_chunks_share_edge_vertices() -> void:
	var p := _planet()
	var a := ChunkBuilder.build(p, Vector4i(4, 3, 3, 3), 8)
	var b := ChunkBuilder.build(p, Vector4i(4, 3, 4, 3), 8)
	for row in 9:
		var left: DVec3 = a.center.add_v3(a.verts[row * 9 + 8])
		var right: DVec3 = b.center.add_v3(b.verts[row * 9])
		check(left.distance_to(right) < 0.01, "edge gap %f m in row %d" % [left.distance_to(right), row])


func test_scatter_is_deterministic_and_findable() -> void:
	var p := _planet()
	var level := Scatter.level_for(p, Scatter.SMALL_CELL_M)
	var cell: Vector4i = Quadtree.nodes_near(p, p.surface_point(p.find_spawn()), level, 80.0)[0]
	var items := Scatter.cell_items(p, cell)
	check(items.size() > 0, "cell has items")
	var again := Scatter.cell_items(p, cell)
	check_eq(again.size(), items.size(), "same count")
	check_eq(Scatter.find(p, items[0].id).kind, items[0].kind, "find by id")
	check(Scatter.find(p, "9:9:9:9:9").is_empty(), "a bad id finds nothing")


func test_the_highlands_have_a_deep_canyon() -> void:
	var p := _planet()
	var mid := p.canyon_center()
	var floor_height := 1e9
	var rim_height := -1e9
	var side := mid.tangent()
	var other := mid.cross(side)
	for axis: DVec3 in [side, other]:
		for i in range(-30, 31):
			var d := mid.add(axis.scaled(i * 6.0 / p.radius)).normalized()
			if p.canyon_depth_factor(d) > 0.9:
				floor_height = minf(floor_height, p.height(d))
			elif p.canyon_depth_factor(d) == 0.0:
				rim_height = maxf(rim_height, p.height(d))
	check(rim_height - floor_height > 40.0, "canyon depth %f m" % (rim_height - floor_height))
