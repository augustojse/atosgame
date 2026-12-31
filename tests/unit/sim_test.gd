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


func test_night_is_cold_except_at_a_fire() -> void:
	var sim := _game()
	sim.clock = float(sim.planet.config.day_length_s) * 0.8
	sim.tick(0.1)
	check(sim.players[1].cold, "cold at night")
	sim.buildings.append({"kind": "campfire", "pos": sim.players[1].pos.copy()})
	sim.tick(0.1)
	check(not sim.players[1].cold, "warm at the fire")


func test_death_leaves_a_pack_that_can_be_taken_back() -> void:
	var sim := _game()
	_give(sim, {"stone": 5})
	var where: DVec3 = sim.players[1].pos.copy()
	sim.players[1].health = 0.0
	sim.tick(0.1)
	check_eq(sim.count(1, "stone"), 0, "inventory dropped")
	check_eq(sim.packs.size(), 1, "one pack")
	sim.players[1].pos = sim.packs[0].pos.copy()
	check(sim.submit(1, {"type": "take_pack"}), "take it")
	check_eq(sim.count(1, "stone"), 5, "inventory back")
	check(sim.packs.is_empty() and where != null, "pack gone")


func test_removing_a_building_returns_the_materials() -> void:
	var sim := _game()
	_give(sim, {"stone": 4, "reedwood": 5})
	check(sim.submit(1, {"type": "build", "kind": "campfire"}), "build")
	check(sim.submit(1, {"type": "remove"}), "remove")
	check_eq(sim.count(1, "stone"), 4, "stone back")
	check(sim.buildings.is_empty(), "gone")


func _fen_point(sim: GameSim) -> DVec3:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 20000:
		var d := Planet.face_direction(rng.randi_range(0, 5), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		if sim.planet.height(d) > 0.3 and sim.planet.biome(d) == "fen":
			return sim.planet.surface_point(d)
	return null


func test_skitters_hunt_in_the_fen_at_night_and_fear_fire() -> void:
	var sim := _game()
	var fen := _fen_point(sim)
	check(fen != null, "the planet has a fen")
	sim.players[1].pos = fen
	sim.tick(0.1)
	check(sim.skitters.pack.is_empty(), "none by day")
	for i in 40:
		sim.clock = float(sim.planet.config.day_length_s) * i / 40.0
		if sim.is_night_at(fen) and sim.sun_direction().dot(fen.normalized().to_v3()) < -0.3:
			break
	check(sim.is_night_at(fen), "night in the fen")
	for i in 150:
		sim.tick(0.1)
	check_eq(sim.skitters.pack.size(), 3, "a pack of three")
	check(sim.players[1].health < 100.0, "they bite")
	sim.buildings.append({"kind": "campfire", "pos": sim.players[1].pos.copy()})
	for i in 40:
		sim.tick(0.1)
	for s in sim.skitters.pack:
		check(s.pos.distance_to(fen) > 8.0, "kept away by fire")


func test_day_and_night_depend_on_the_place() -> void:
	var sim := _game()
	var near := sim.ship_pos
	var far := near.scaled(-1.0)
	check(not sim.is_night_at(near), "morning at the crash site")
	check(sim.is_night_at(far), "night on the other side")


func test_terrain_normals_are_valid_and_point_out() -> void:
	var sim := _game()
	var data := ChunkBuilder.build(sim.planet, Vector4i(4, 7, 60, 60), 24)
	var up: Vector3 = data.center.normalized().to_v3()
	var bad := 0
	for n: Vector3 in data.mesh_normals:
		if not n.is_finite() or absf(n.length() - 1.0) > 0.01 or n.dot(up) < 0.0:
			bad += 1
	check_eq(bad, 0, "bad normals")


func test_a_tent_warms_and_a_far_beacon_is_found() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	while not sim.is_night_at(p.pos):
		sim.clock += 30.0
	check(not sim._is_warm(p), "cold at night")
	p.inventory = {"fiber": 12, "reedwood": 8, "ferrite": 3, "glowsap": 2}
	check(sim.submit(1, {"type": "build", "kind": "tent"}), "tent")
	check(sim._is_warm(p), "warm in the tent")
	check(sim.submit(1, {"type": "build", "kind": "beacon"}), "beacon")
	check_eq(sim.nearest_beacon(p.pos, 30.0), null, "no pointer beside it")
	var far := sim.planet.surface_point(p.pos.add(p.pos.tangent().scaled(300.0)).normalized(), 1.0)
	check(sim.nearest_beacon(far, 30.0) != null, "found from far")
