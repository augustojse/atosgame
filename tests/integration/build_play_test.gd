extends TestCase
## Build mode in the running game.


func _start() -> Node3D:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await frames(60)
	return game


func _end(game: Node3D) -> void:
	game.queue_free()
	await frames(2)


func test_a_player_walks_up_stairs_and_stands_on_a_floor() -> void:
	var game := await _start()
	var sim: GameSim = game.sim
	var player: Player = game.player
	sim.players[1].inventory = {"reedwood": 90}
	# Turn away from the ship.
	player.heading = player.heading.rotated(player.up_vector(), PI * 0.5)
	await frames(10)
	var spot := sim.building.aim("wood_stairs", player.upos, player.heading, 0, 0)
	check(sim.submit(1, {"type": "place", "kind": "wood_stairs", "spot": spot}), "stairs ahead")
	await frames(10)
	# A floor at the top of the stairs, one cell further.
	var key: Vector4i = spot.key
	var forward: Vector3i = [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1),
			Vector3i(-1, 0, 0)][spot.rot]
	var top := spot.duplicate()
	top.base = 0
	top.key = Vector4i(key.x + forward.x, 1, key.z + forward.z, Building.FLOOR)
	check(sim.building.place("wood_floor", top), "floor at the top")
	await frames(10)
	var highest := 0.0
	game.input_override.move = Vector2(0, 1)
	for i in 110:
		await frames(1)
		highest = maxf(highest, sim.planet.altitude(player.upos))
	check(highest > 1.6, "climbed to %.2f m" % highest)
	await _end(game)


func test_a_wall_stops_the_player() -> void:
	var game := await _start()
	var sim: GameSim = game.sim
	var player: Player = game.player
	sim.players[1].inventory = {"reedwood": 90}
	player.heading = player.heading.rotated(player.up_vector(), PI * 0.5)
	await frames(10)
	var from := player.upos.copy()
	var spot := sim.building.aim("wood_wall", player.upos, player.heading, 0, 0)
	check(sim.submit(1, {"type": "place", "kind": "wood_wall", "spot": spot}), "wall")
	await frames(10)
	game.input_override.move = Vector2(0, 1)
	await frames(120)
	check(player.upos.distance_to(from) < 3.0, "stopped after %.1f m" % player.upos.distance_to(from))
	await _end(game)


func test_build_mode_shows_the_piece_and_its_cost() -> void:
	var game := await _start()
	game.build_mode = true
	await frames(3)
	check(game.prompt.contains("Wood floor") and game.prompt.contains("reedwood 0/2"), game.prompt)
	game.player.mode = "ship"
	await frames(2)
	check(not game.build_mode, "no building from the ship")
	await _end(game)
