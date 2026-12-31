extends TestCase


func _game() -> GameSim:
	var sim := GameSim.create()
	sim.add_player(1)
	return sim


func _give(sim: GameSim, items: Dictionary) -> void:
	for k in items:
		sim.players[1].inventory[k] = items[k]


func test_craft_needs_materials_and_station() -> void:
	var sim := _game()
	check(not sim.submit(1, {"type": "craft", "recipe": "cutter"}), "no materials")
	_give(sim, {"stone": 3, "fiber": 4, "ferrite": 3, "reedwood": 1})
	check(sim.submit(1, {"type": "craft", "recipe": "cutter"}), "cutter by hand")
	check_eq(sim.count(1, "cutter"), 1, "cutter in bag")
	check_eq(sim.count(1, "stone"), 0, "stone spent")
	check(not sim.submit(1, {"type": "craft", "recipe": "ferrite_plate"}), "plate needs smelter")
	sim.buildings.append({"kind": "smelter", "pos": sim.players[1].pos.copy()})
	check(sim.submit(1, {"type": "craft", "recipe": "ferrite_plate"}), "plate at smelter")


func test_ship_needs_all_three_repairs() -> void:
	var sim := _game()
	sim.players[1].pos = sim.ship_pos.copy()
	check(not sim.submit(1, {"type": "board"}), "broken ship")
	_give(sim, {"ferrite_plate": 10, "fuel_cell": 6, "skyseed": 3})
	for part in ["hull", "engines", "lift_core"]:
		check(sim.submit(1, {"type": "repair", "part": part}), "repair " + part)
	check(sim.submit(1, {"type": "board"}), "board")


func test_harvest_checks_reach_tool_and_regrowth() -> void:
	var sim := _game()
	var level := Scatter.level_for(sim.planet, Scatter.SMALL_CELL_M)
	var item := {}
	for cell in Quadtree.nodes_near(sim.planet, sim.ship_pos, level, 200.0):
		for i in Scatter.cell_items(sim.planet, cell):
			if i.kind == "stone" and item.is_empty():
				item = i
	check(not item.is_empty(), "stone near the crash site")
	check(not sim.submit(1, {"type": "harvest", "id": item.id}) \
			or sim.players[1].pos.distance_to(sim.planet.surface_point(item.dir)) <= 4.0, "reach")
	sim.players[1].pos = sim.planet.surface_point(item.dir)
	sim.harvested.clear()
	check(sim.submit(1, {"type": "harvest", "id": item.id}), "gather")
	check(not sim.submit(1, {"type": "harvest", "id": item.id}), "not twice")
	sim.clock += 3.0 * float(sim.planet.config.day_length_s)
	check(not sim.is_harvested(item.id), "grows back")


func test_needs_never_kill() -> void:
	var sim := _game()
	for i in 3600:
		sim.tick(1.0)
	check_eq(sim.players[1].water, 0.0, "water empty after an hour")
	check_near(sim.players[1].health, 10.0, 0.01, "health stops at the floor")
	check_eq(sim.players[1].deaths, 0, "no death")


func test_fall_damage_starts_above_safe_speed() -> void:
	var sim := _game()
	check(not sim.submit(1, {"type": "fall", "speed": 8.0}), "4 m fall is safe")
	sim.submit(1, {"type": "fall", "speed": 30.0})
	sim.tick(0.1)
	check_eq(sim.players[1].deaths, 1, "a long fall is fatal")


func test_orrun_route_is_a_function_of_time() -> void:
	var a := _game().creature
	var b := _game().creature
	for i in 1000:
		a.tick(0.5, false, 0, 0)
	b.route_time = a.route_time
	b.refresh(false)
	check(a.pos.distance_to(b.pos) < 0.001, "same place")
	var before := a.pos.copy()
	a.tick(10.0, true, 0, 0)
	check(a.pos.distance_to(before) < 0.001, "rests at night")
	check_eq(a.state, "resting", "state")


func test_sprinting_makes_the_orrun_shake_with_warning() -> void:
	var c := _game().creature
	for i in 100:
		c.tick(0.1, false, 1, 0)
	check(c.warning_left > 0.0, "warning after 10 s of sprint")
	for i in 21:
		c.tick(0.1, false, 0, 0)
	check(c.shake_left > 0.0, "shake after the 2 s warning")


func test_orrun_loop_is_three_kilometres() -> void:
	var c := _game().creature
	var walked := 0.0
	var last := c.pos.copy()
	for i in 4000:
		c.tick(0.5, false, 0, 0)
		var flat := c.pos.normalized().scaled(c.planet.radius)
		walked += flat.distance_to(last.normalized().scaled(c.planet.radius))
		last = c.pos.copy()
		if c.route_time >= float(c.config.loop_length_m) / float(c.config.walk_speed) + 480.0:
			break
	check_near(walked, float(c.config.loop_length_m), 60.0, "loop length")


func test_ground_to_star_map_takes_45_to_90_seconds() -> void:
	var sim := _game()
	var pos := sim.ship_pos.copy()
	var velocity := Vector3.ZERO
	var t := 0.0
	while sim.planet.altitude(pos) < float(sim.flight_config.star_map_height_m) and t < 300.0:
		var r := Flight.step(sim.planet, sim.flight_config, pos, velocity,
				pos.normalized().to_v3(), 1.0 / 60.0)
		pos = r.pos
		velocity = r.velocity
		t += 1.0 / 60.0
	print("       ground to %d m: %.1f s" % [sim.flight_config.star_map_height_m, t])
	check(t >= 45.0 and t <= 90.0, "climb time %f s" % t)


func test_snapshot_copies_state_to_a_client() -> void:
	var host := _game()
	host.add_player(2)
	_give(host, {"stone": 7})
	host.submit(1, {"type": "debug_repair"})
	var client := GameSim.create()
	client.apply_snapshot(host.snapshot(), 2)
	check_eq(client.count(1, "stone"), 7, "inventory")
	check_eq(client.repaired.size(), 3, "repairs")
	check(client.creature.pos.distance_to(host.creature.pos) < 0.001, "creature")


func test_save_and_load_keep_player_changes() -> void:
	var path := "user://test_save.dat"
	var sim := _game()
	_give(sim, {"stone": 9})
	sim.buildings.append({"kind": "campfire", "pos": sim.players[1].pos.copy()})
	sim.harvested["x"] = 99999.0
	sim.submit(1, {"type": "debug_repair"})
	sim.creature.route_time = 123.0
	check_eq(SaveGame.write(sim, {"mode": "walk"}, path), OK, "write")
	var other := GameSim.create()
	var data := SaveGame.read(other, path)
	check(not data.is_empty(), "read")
	SaveGame.apply(other, data)
	check_eq(other.count(1, "stone"), 9, "inventory")
	check_eq(other.buildings.size(), 1, "building")
	check(other.is_harvested("x"), "harvested node")
	check_eq(other.repaired.size(), 3, "repairs")
	check_near(other.creature.route_time, 123.0, 0.001, "Orrun route")
	check(other.players[1].pos.distance_to(sim.players[1].pos) == 0.0, "position is exact")
	DirAccess.remove_absolute(path)


func test_a_broken_save_is_ignored() -> void:
	var path := "user://test_broken.dat"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("not a save")
	file.close()
	check(SaveGame.read(GameSim.create(), path).is_empty(), "ignored")
	DirAccess.remove_absolute(path)
