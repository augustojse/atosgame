extends TestCase
## Grass and pebbles near the player.


func _field(sim: GameSim) -> GroundDetail:
	var field := GroundDetail.new()
	field.setup(sim.planet)
	tree.root.add_child(field)
	return field


func test_the_same_cell_gives_the_same_grass_on_dry_land() -> void:
	var sim := GameSim.create()
	var level := Scatter.level_for(sim.planet, GroundDetail.CELL_M)
	var cell: Vector4i = Quadtree.nodes_near(sim.planet, sim.ship_pos, level, GroundDetail.RANGE_M)[0]
	var first := GroundDetail.items(sim.planet, cell)
	var second := GroundDetail.items(sim.planet, cell)
	check(first.size() > 40, "%d items at the crash site" % first.size())
	check_eq(first.size(), second.size(), "same count")
	check_eq(first[0][2], second[0][2], "same size")
	for item in first:
		check(item[1] > 0.0, "nothing under water")


func test_grass_is_near_the_player_and_gone_from_high_up() -> void:
	var sim := GameSim.create()
	var field := _field(sim)
	var start := Time.get_ticks_usec()
	var updates := 0
	field.update(sim.ship_pos)
	# Worker threads compute the cells, so wait by the clock.
	while not field.is_settled() and Time.get_ticks_usec() - start < 20_000_000:
		OS.delay_msec(1)
		field.update(sim.ship_pos)
		updates += 1
	var total_ms := (Time.get_ticks_usec() - start) / 1000.0
	print("       ground detail: %d instances, %.0f ms over %d frames" % [field.instance_count(), total_ms, updates + 1])
	check(field.instance_count() > 1000, "dense enough: %d" % field.instance_count())
	check(field.instance_count() < 12000, "within budget: %d" % field.instance_count())
	field.update(sim.planet.surface_point(sim.spawn_dir, 500.0))
	check_eq(field.instance_count(), 0, "gone at 500 m")
	field.queue_free()
	await frames(1)
