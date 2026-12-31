extends TestCase


## A direction near the camp where the sea is deeper than `depth`.
func _sea(sim: GameSim, depth: float) -> DVec3:
	var c := sim.start_position().normalized()
	var east := c.tangent()
	var north := c.cross(east)
	for r in range(20, 1200, 20):
		for i in 36:
			var a := TAU * i / 36.0
			var d := c.add(east.scaled(cos(a) * r / sim.planet.radius)) \
					.add(north.scaled(sin(a) * r / sim.planet.radius)).normalized()
			if sim.planet.height(d) < -depth:
				return d
	return c


func test_air_runs_out_under_water_and_comes_back() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	var sea := _sea(sim, 8.0)
	p.pos = sea.scaled(sim.planet.radius - 5.0)
	check(sim.is_diving(p), "head under")
	sim.tick(1.0)
	check(p.air < float(sim.rules.air_s), "air is used")
	for i in 46:
		sim.tick(1.0)
		p.pos = sea.scaled(sim.planet.radius - 5.0)
	check_eq(p.air, 0.0, "no air left")
	check(p.health < float(sim.rules.max_health), "drowning hurts")
	p.pos = sea.scaled(sim.planet.radius - 1.0)
	check(not sim.is_diving(p), "floating is not diving")
	for i in 5:
		sim.tick(1.0)
	check_eq(p.air, float(sim.rules.air_s), "full again")


func test_the_sea_floor_has_plants_to_gather() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	var sea := _sea(sim, 8.0)
	var level := Scatter.level_for(sim.planet, Scatter.SMALL_CELL_M)
	var found := {}
	for cell in Quadtree.nodes_near(sim.planet, sim.planet.surface_point(sea), level, 40.0):
		for item in Scatter.cell_items(sim.planet, cell):
			if item.height < -Scatter.SEA_PLANT_DEPTH_M:
				check(Scatter.SEA_MIX.has(item.kind), "only sea plants in the sea: %s" % item.kind)
				found = item
	check(not found.is_empty(), "a plant near the deep water")
	if found.is_empty():
		return
	check(not sim.submit(1, {"type": "harvest", "id": found.id}), "not from the surface")
	p.pos = sim.planet.surface_point(found.dir, 0.2)
	check(sim.submit(1, {"type": "harvest", "id": found.id}), "gathered on the floor")


func test_swim_speeds() -> void:
	check(Player.swim_climb(-6.0, false, true, 2.5) < 0.0, "dive")
	check(Player.swim_climb(-6.0, true, false, 2.5) > 0.0, "swim up")
	check(Player.swim_climb(-6.0, false, false, 2.5) > 0.0, "rise slowly")
	check(Player.swim_climb(-0.5, false, false, 2.5) < 0.0, "settle at the surface")
