extends TestCase
## The ground blocks for digging (ADR-0003). The mesher itself is C++ and is
## checked by tools/dig_test.sh, not here.


func _planet() -> Planet:
	return Planet.new(GameData.load_json("planet"))


func _cells(planet: Planet) -> int:
	return (1 << Scatter.level_for(planet, float(planet.config.terrain.finest_chunk_m))) \
			* int(planet.config.terrain.grid)


func test_block_columns_lie_on_the_drawn_terrain() -> void:
	var planet := _planet()
	var cells := _cells(planet)
	var block := DigField.block_at(DVec3.new(0.3, -0.5, 0.8).normalized(), cells)
	var layout := DigField.layout(planet, block, cells)
	var worst := 0.0
	for p: Vector3 in layout.points:
		var at: DVec3 = layout.center.add_v3(p)
		worst = maxf(worst, absf(at.length() - float(planet.ground(at.normalized(), cells).radius)))
	check(worst < 0.005, "largest gap to the terrain was %f m" % worst)


func test_the_block_holds_its_own_middle() -> void:
	var planet := _planet()
	var cells := _cells(planet)
	var block := DigField.block_at(DVec3.new(0.3, -0.5, 0.8).normalized(), cells)
	var layout := DigField.layout(planet, block, cells)
	check_eq(DigField.block_at(layout.center.normalized(), cells), block, "block of its middle")


func test_a_dig_block_leaves_a_hole_of_its_size() -> void:
	var planet := _planet()
	var grid := int(planet.config.terrain.grid)
	var level := Scatter.level_for(planet, float(planet.config.terrain.finest_chunk_m))
	var node := Vector4i(2, level, 40, 40)
	var full: int = ChunkBuilder.build(planet, node, grid).faces.size()
	planet.dig_blocks[Vector3i(2, 40 * grid / DigField.BLOCK_CELLS, 40 * grid / DigField.BLOCK_CELLS)] = true
	var holed: int = ChunkBuilder.build(planet, node, grid).faces.size()
	check_eq(full - holed, DigField.BLOCK_CELLS * DigField.BLOCK_CELLS * 6, "corners removed")
