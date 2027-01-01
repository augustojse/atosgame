extends TestCase


func test_the_swimmer_stays_in_deep_water() -> void:
	var sim := GameSim.create()
	check(sim.swimmer.lives(), "Teyra has one")
	var same := GameSim.create()
	for i in 60:
		var at := sim.swimmer.pos(i * 7.0)
		check(sim.planet.height(at.normalized()) < at.length() - sim.planet.radius - 2.0, "above the floor")
		check(at.length() < sim.planet.radius, "under the sea")
		check_near(at.distance_to(same.swimmer.pos(i * 7.0)), 0.0, 0.001, "the same everywhere")
	check(sim.swimmer.pos(0.0).distance_to(sim.swimmer.pos(5.0)) > 5.0, "it moves")


func test_a_friend_of_the_swimmer_keeps_air_near_it() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	p.pos = sim.swimmer.pos(sim.clock)
	check(sim.is_diving(p), "under water")
	check_eq(sim.distance_to_species("swimmer", p.pos), 0.0, "next to it")
	check(sim.submit(1, {"type": "scan", "species": "swimmer"}), "scan")
	p.air = 5.0
	sim._tick_air(1, p, 1.0)
	check_near(p.air, 4.0, 0.001, "a stranger loses air")
	Study.entry(p, "swimmer").friend = true
	sim._tick_air(1, p, 1.0)
	check_eq(p.air, float(sim.rules.air_s), "a friend breathes")
	p.pos = sim.spawn_dir.scaled(sim.planet.radius - 3.0)
	p.air = 5.0
	sim._tick_air(1, p, 1.0)
	check(p.air < 5.0, "not far from it")
