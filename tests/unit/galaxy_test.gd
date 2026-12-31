extends TestCase


func test_every_world_of_the_map_can_be_visited() -> void:
	var names := {}
	for system: Dictionary in Galaxy.systems():
		for world: Dictionary in system.worlds:
			names[world.name] = true
			var sim := GameSim.create(world.id)
			check_eq(sim.planet.config.name, world.name, world.id)
			check(sim.planet.height(sim.spawn_dir) > 0.0, "%s: a dry landing place" % world.name)
			check(sim.add_player(1).health > 0.0, "%s: a player can join" % world.name)
	check_eq(names.size(), 8, "8 worlds with their own names")
	check_eq(Galaxy.config("s2w1"), Galaxy.config("s2w1"), "the same each time")


func test_a_flight_to_another_star_uses_fuel() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	p.in_ship = true
	p.pos = sim.planet.surface_point(sim.spawn_dir, 2100.0)
	for part: String in sim.items.repairs:
		sim.repaired[part] = true
	check(sim.pay_flight(1, "vesh"), "free inside the home system")
	check(not sim.pay_flight(1, "s1w1"), "no fuel")
	check(not sim.pay_flight(1, "nowhere"), "not a world")
	p.inventory = {"fuel_cell": 2}
	check(sim.pay_flight(1, "s1w1"), "with fuel")
	check_eq(p.inventory, {"fuel_cell": 1}, "one used")
