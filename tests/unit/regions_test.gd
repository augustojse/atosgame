extends TestCase
## Regions of the planet and their landmarks.


func test_the_seed_fixes_eight_regions_with_dry_landmarks() -> void:
	var a := GameSim.create()
	var b := GameSim.create()
	check_eq(a.regions.landmarks.size(), 8, "count")
	for i in 8:
		var mark: DVec3 = a.regions.landmarks[i]
		check(mark.distance_to(b.regions.landmarks[i]) < 0.01, "same in two games: %d" % i)
		check(a.planet.height(mark.normalized()) >= 3.5, "dry: %d" % i)
		check_eq(a.regions.at(mark), i, "in its own region: %d" % i)
	var camp := a.start_position()
	check_eq(a.regions.at(camp), 0, "the camp is in the first region")
	var d: float = a.regions.landmarks[0].distance_to(camp)
	check(d > 200.0 and d < 900.0, "the first landmark is %.0f m away" % d)


func test_a_player_finds_a_landmark_once() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	var said: Array = []
	sim.event.connect(func(_id: int, text: String) -> void: said.append(text))
	sim.tick(0.1)
	p.pos = sim.regions.landmarks[3].copy()
	sim.tick(0.1)
	sim.tick(0.1)
	check(said.has("You entered Mosswater."), "region: %s" % [said])
	check_eq(said.count("You found The Great Cap."), 1, "found once")
	check(int(p.xp.get("wayfaring", 0)) >= 60, "experience %s" % p.xp)
	var loaded := GameSim.create()
	loaded.add_player(1)
	loaded.load_state(sim.save_state())
	check_eq(loaded.players[1].found.size(), 1, "saved")


func test_no_giant_plant_stands_at_a_landmark() -> void:
	var sim := GameSim.create()
	var level := Scatter.level_for(sim.planet, Scatter.GIANT_CELL_M)
	for mark: DVec3 in sim.regions.landmarks:
		var near := 0
		for cell in Quadtree.nodes_near(sim.planet, mark, level, 150.0):
			for item: Dictionary in Scatter.cell_items(sim.planet, cell):
				var d: float = item.dir.distance_to(mark.normalized()) * sim.planet.radius
				near += 1 if d < Planet.CLEARING_M else 0
		check_eq(near, 0, "giants at %s" % mark)


func test_region_colors_blend_without_a_hard_line() -> void:
	var sim := GameSim.create()
	var planet := sim.planet
	var home: DVec3 = sim.regions.centres[0]
	check_eq(planet.region_weights(home)[0], 1.0, "one region at its centre")
	var other: DVec3 = sim.regions.centres[1]
	var last := planet.region_weights(home)[0]
	var jump := 0.0
	for i in 1001:
		var dir := home.scaled(1.0 - i / 1000.0).add(other.scaled(i / 1000.0)).normalized()
		var weights := planet.region_weights(dir)
		var total := 0.0
		for w in weights:
			total += w
		check(absf(total - 1.0) < 0.001, "weights add up to 1")
		jump = maxf(jump, absf(weights[0] - last))
		last = weights[0]
	check(jump < 0.1, "largest step %.3f" % jump)
