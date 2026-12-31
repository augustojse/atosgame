extends TestCase


func test_the_guard_locks_the_cargo_until_it_is_beaten() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	check(sim.planet.height(sim.wreck.centre.normalized()) > 1.0, "on dry ground")
	p.pos = sim.wreck.crates[0].copy()
	check(not sim.submit(1, {"type": "loot", "crate": 0}), "locked while the guard is awake")
	p.pos = sim.wreck.guard_pos.copy()
	check(not sim.submit(1, {"type": "strike"}), "not without a cutter")
	p.inventory = {"cutter": 1}
	for i in 3:
		check(sim.submit(1, {"type": "strike"}), "hit %d" % i)
	check(not sim.wreck.awake(sim.clock), "it sleeps")
	p.pos = sim.wreck.crates[0].copy()
	check(sim.submit(1, {"type": "loot", "crate": 0}), "open")
	check_eq(p.inventory.get("ferrite_plate", 0), 4, "cargo")
	check(not sim.submit(1, {"type": "loot", "crate": 0}), "only once")
	var loaded := GameSim.create()
	loaded.add_player(1)
	loaded.load_state(sim.save_state())
	check(loaded.has_looted(loaded.players[1], 0), "saved")
	check(not loaded.wreck.awake(loaded.clock), "still asleep")


func test_the_guard_chases_and_hits_and_goes_home() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	var wreck := sim.wreck
	var near := sim.planet.surface_point(wreck.post.add(wreck.post.tangent().scaled(8.0)).normalized())
	if wreck.centre.distance_to(near) > 30.0:
		near = wreck.centre.copy()
	p.pos = near.copy()
	var health: float = p.health
	for i in 80:
		sim.tick(0.1)
		p.pos = near.copy()
	check(wreck.guard_pos.distance_to(near) < 3.0, "came close")
	check(p.health < health, "and hit")
	p.pos = sim.start_position()
	for i in 200:
		sim.tick(0.1)
	check(wreck.guard_pos.distance_to(wreck.post) < 1.0, "went home")
