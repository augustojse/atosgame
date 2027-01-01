extends TestCase


func test_each_far_world_has_its_land_and_a_place_to_land() -> void:
	var dry := {}
	for system: Dictionary in Galaxy.systems():
		for world: Dictionary in system.worlds:
			if not String(world.id).begins_with("s"):
				continue
			var shape: String = Galaxy.config(world.id).shape
			var sim := GameSim.create(world.id)
			check(sim.planet.height(sim.spawn_dir) > 0.0, "%s: the camp is on land" % world.id)
			if sim.village.centre != null:
				check(sim.village.centre.length() > sim.planet.radius, "%s: a dry village" % world.id)
			var spots: Array = sim.story.places.duplicate()
			if sim.wreck.centre != null:
				spots.append(sim.wreck.centre)
			for at: DVec3 in spots:
				check(at.length() > sim.planet.radius, "%s: wreck and stones are dry" % world.id)
			check(sim.objective(1 if sim.players.has(1) else sim.add_player(1).number) != "", "a goal")
			var land := 0
			for i in 600:
				# Points spread evenly over the ball.
				var y := 1.0 - (i + 0.5) / 300.0
				var turn := i * 2.39996
				var ring := sqrt(1.0 - y * y)
				if sim.planet.height(DVec3.new(ring * cos(turn), y, ring * sin(turn))) > 0.0:
					land += 1
			dry[shape] = land / 600.0
			print("       %s %s: %d%% land, swimmer %s" % [world.id, shape, land / 6, sim.swimmer.lives()])
	check_eq(dry.size(), 4, "all four shapes are in the galaxy")
	check(dry["islands"] < dry["wide plains"] - 0.2, "islands have much more sea")
