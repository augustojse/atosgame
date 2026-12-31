extends TestCase
## Drives the real game scene with a scripted player.


func _start() -> Node3D:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await frames(2)
	# Wait for the ground under the player.
	await _settle(game)
	await frames(30)
	return game


## Headless frames run far faster than the chunk builds, so wait by the clock.
func _settle(game: Node3D) -> void:
	var start := Time.get_ticks_msec()
	await frames(5)
	while not game.planet_view.is_settled() and Time.get_ticks_msec() - start < 60000:
		await tree.process_frame


func _end(game: Node3D) -> void:
	await _settle(game)
	game.queue_free()
	await frames(2)


func test_walk_stays_on_the_ground_and_rebases_origin() -> void:
	var game := await _start()
	var player: Player = game.player
	var start := player.upos.copy()
	check_near(game.sim.planet.altitude(start), 0.0, 1.5, "standing on spawn")
	# The player starts with the ship ahead, and the ship is solid.
	player.heading = player.heading.rotated(player.up_vector(), PI * 0.5)
	game.input_override.move = Vector2(0, 1)
	game.input_override.sprint = true
	await frames(300)
	var walked := player.upos.distance_to(start)
	check(walked > 20.0, "walked %f m" % walked)
	check_near(game.sim.planet.altitude(player.upos), 0.0, 2.0, "still on the ground")
	game._rebase(player.upos.copy())
	await frames(10)
	check(player.position.length() < 5.0, "origin follows the player")
	check_near(game.sim.planet.altitude(player.upos), 0.0, 2.0, "on the ground after rebase")
	await _end(game)


func test_the_player_can_jump_from_the_ground_and_while_walking() -> void:
	var game := await _start()
	var player: Player = game.player
	for move: Vector2 in [Vector2.ZERO, Vector2(0, 1)]:
		game.input_override.move = move
		await frames(60)
		var before: float = game.sim.planet.altitude(player.upos)
		var highest := before
		game.input_override.jump_pressed = true
		await frames(1)
		game.input_override.jump_pressed = false
		for i in 40:
			await frames(1)
			highest = maxf(highest, game.sim.planet.altitude(player.upos))
		check(highest - before > 0.6, "jumped %f m while moving %s" % [highest - before, move])
	await _end(game)


func test_a_new_player_stays_in_front_of_the_ship() -> void:
	var game := await _start()
	var player: Player = game.player
	var drift := player.upos.distance_to(game.sim.start_position())
	check(drift < 2.0, "the player moved %f m without input" % drift)
	await frames(2)
	var view: Transform3D = player.camera.global_transform.affine_inverse()
	var near: float = -(view * player.position).z
	var ship: float = -(view * game.ship_view.position).z
	check(ship - near > 6.0, "player %f m and ship %f m from the camera" % [near, ship])
	await _end(game)


func test_walking_on_a_slope_keeps_the_floor() -> void:
	var game := await _start()
	var player: Player = game.player
	var sim: GameSim = game.sim
	var spot := _slope_near(sim)
	check(spot != null, "found a slope")
	player.spawn(sim.planet.surface_point(spot.normalized(), 0.3), sim.ship_pos)
	game._rebase(player.upos.copy())
	await _settle(game)
	await frames(60)
	var off := 0
	var total := 0
	for move: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
		game.input_override.move = move
		for i in 90:
			await frames(1)
			total += 1
			off += 0 if player.is_grounded() else 1
	check(off * 20 < total, "off the floor in %d of %d frames" % [off, total])
	await _end(game)


## The first dry place from about `offset` meters away that a player can stand on.
func _walkable_near(sim: GameSim, offset: float) -> DVec3:
	var side := sim.ship_pos.tangent()
	for i in 200:
		var d := sim.ship_pos.add(side.scaled(offset + i * 5.0)).normalized()
		var normal: Vector3 = sim.planet.ground(d, (1 << Scatter.level_for(sim.planet, 50.0)) * 24).normal
		if sim.planet.height(d) > 1.0 and rad_to_deg(normal.angle_to(d.to_v3())) < 30.0:
			return d
	return sim.ship_pos.normalized()


## A dry place where the ground rises 1 to 2 m in 3 m.
func _slope_near(sim: GameSim) -> DVec3:
	var side := sim.ship_pos.tangent()
	var other := sim.ship_pos.normalized().cross(side)
	for ring in range(2, 60):
		for k in 16:
			var a := TAU * k / 16.0
			var d := sim.ship_pos.add(side.scaled(cos(a) * ring * 25.0)) \
					.add(other.scaled(sin(a) * ring * 25.0)).normalized()
			var h := sim.planet.height(d)
			var ahead := d.add(d.tangent().scaled(3.0 / sim.planet.radius)).normalized()
			var rise := absf(sim.planet.height(ahead) - h)
			if h > 3.0 and rise > 1.0 and rise < 2.0:
				return sim.planet.surface_point(d)
	return null


func test_the_player_cannot_walk_into_the_ship() -> void:
	var game := await _start()
	var player: Player = game.player
	var sim: GameSim = game.sim
	var up := player.up_vector()
	var toward := sim.ship_pos.sub(player.upos).to_v3()
	player.heading = (toward - up * toward.dot(up)).normalized()
	game.input_override.move = Vector2(0, 1)
	await frames(300)
	var off := player.upos.distance_to(sim.ship_pos)
	check(off > 4.0, "stopped %.1f m from the middle of the ship" % off)
	check(off <= float(sim.rules.ship_range_m), "still near enough to repair it: %.1f m" % off)
	await _end(game)


## The computer test lost the floor when no collision shape was under the player.
func test_a_cliff_cannot_be_walked_up() -> void:
	var game := await _start()
	var player: Player = game.player
	var sim: GameSim = game.sim
	# Stand in the canyon and walk into its wall.
	var floor_dir := sim.planet.canyon_center()
	player.spawn(sim.planet.surface_point(floor_dir, 0.3), sim.ship_pos)
	game._rebase(player.upos.copy())
	await _settle(game)
	await frames(30)
	var wall := floor_dir.add(sim.planet._canyon_side.scaled(0.05)).normalized()
	var up := player.up_vector()
	var toward := sim.planet.surface_point(wall).sub(player.upos).to_v3()
	player.heading = (toward - up * toward.dot(up)).normalized()
	var start := sim.planet.altitude(player.upos) + sim.planet.height(player.upos.normalized())
	game.input_override.move = Vector2(0, 1)
	await frames(1200)
	var climbed := player.upos.length() - sim.planet.radius - start
	var depth := float(sim.planet.config.canyon_depth_m)
	check(climbed < depth * 0.6, "walked %f m up a canyon wall" % climbed)
	await _end(game)


## The computer test lost the floor when no collision shape was under the player.
func test_there_is_a_floor_before_the_terrain_is_loaded() -> void:
	var game := await _start()
	var player: Player = game.player
	var sim: GameSim = game.sim
	for offset: float in [600.0, 1200.0]:
		var far := _walkable_near(sim, offset)
		player.spawn(sim.planet.surface_point(far, 0.3), sim.ship_pos)
		game._rebase(player.upos.copy())
		# No wait for the chunks here.
		var on := 0
		for i in 40:
			await frames(1)
			on += 1 if player.is_grounded() else 0
		check(on > 25, "on the floor in %d of 40 frames, %f m away" % [on, offset])
		var ground: Dictionary = sim.planet.ground(player.upos.normalized(), player.ground_cells)
		check_near(player.upos.length(), float(ground.radius), 0.05, "feet on the drawn ground")
	await _end(game)


func test_climb_the_orrun_and_stand_without_drift() -> void:
	var game := await _start()
	var player: Player = game.player
	var creature: CreatureSim = game.sim.creature
	var foot: DVec3 = game.creature_view.feet[0]
	player.spawn(game.sim.planet.surface_point(foot.normalized(), 0.5), game.sim.ship_pos)
	game._rebase(player.upos.copy())
	await frames(5)
	game.input_override.hold = true
	for i in 1500:
		await frames(1)
		if player.mode == "ride":
			break
	check_eq(player.mode, "ride", "reached the back")
	game.input_override.hold = false
	await frames(30)
	var local := player.ride_local
	var world := player.upos.copy()
	await frames(600)
	check(player.ride_local.distance_to(local) < 0.01, "no drift on the back")
	check(player.upos.distance_to(world) > 10.0 or creature.speed == 0.0, "carried by the Orrun")
	check(game.sim.submit(1, {"type": "pick_pod"}), "pick a skyseed")
	await _end(game)


func test_board_fly_to_orbit_and_land() -> void:
	var game := await _start()
	var player: Player = game.player
	game.sim.submit(1, {"type": "debug_repair"})
	player.spawn(game.sim.planet.surface_point(game.sim.ship_pos.normalized(), 0.5), game.sim.start_position())
	await frames(5)
	check(game.sim.submit(1, {"type": "board"}), "board")
	game.input_override.jump = true
	for i in 6000:
		await frames(1)
		if game.sim.players[1].reached_orbit:
			break
	check(game.sim.players[1].reached_orbit, "reached orbit")
	game.input_override.jump = false
	game.input_override.down = true
	for i in 6000:
		await frames(1)
		if game.sim.planet.altitude(player.upos) <= 5.0:
			break
	check(game.sim.planet.altitude(player.upos) <= 5.0, "back near the ground")
	await _end(game)


func test_closing_while_chunks_build_does_not_hang() -> void:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await tree.process_frame
	await tree.process_frame
	check(not game.planet_view.is_settled(), "chunks are still building")
	game.queue_free()
	await frames(2)


func test_a_save_made_on_the_orrun_loads_on_the_orrun() -> void:
	var path := "user://test_ride.dat"
	var game := await _start()
	game.player.mode = "ride"
	game.player.ride_local = Vector3(2.0, 0.0, 6.0)
	await frames(10)
	game.save_path = path
	game.save_game()
	var saved: Vector3 = game.player.ride_local
	await _end(game)
	var again := await _start()
	again.save_path = path
	check(again.load_game(), "load")
	await frames(30)
	check_eq(again.player.mode, "ride", "still riding")
	check(again.player.ride_local.distance_to(saved) < 0.05, "same place on the back")
	await _end(again)
	DirAccess.remove_absolute(path)


func test_the_glider_slows_a_fall() -> void:
	var game := await _start()
	var player: Player = game.player
	game.sim.players[1].inventory["glider"] = 1
	player.spawn(game.sim.planet.surface_point(player.upos.normalized(), 60.0), game.sim.ship_pos)
	game.input_override.jump = true
	await frames(180)
	check(player.gliding, "gliding")
	check(player.velocity.dot(player.up_vector()) > -2.5, "slow sink")
	check(game.sim.planet.altitude(player.upos) > 20.0, "still in the air after 3 s")
	await _end(game)
