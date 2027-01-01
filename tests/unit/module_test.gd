extends TestCase


func test_modules_change_what_the_lark_can_do() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	p.pos = sim.ship_pos.copy()
	check(not sim.submit(1, {"type": "fit", "module": "boost"}), "no materials")
	p.inventory = {"ferrite_plate": 6, "fuel_cell": 2, "ship_part": 3}
	var slow := float(sim.ship_flight().space_speed)
	check(sim.submit(1, {"type": "fit", "module": "boost"}), "boost")
	check(float(sim.ship_flight().space_speed) > slow * 1.5, "faster")
	check_eq(sim.flight_price("s1w1"), {"fuel_cell": 1}, "a jump costs fuel")
	check(sim.submit(1, {"type": "fit", "module": "coil"}), "coil")
	check(sim.flight_price("s1w1").is_empty(), "free")
	check(not sim.submit(1, {"type": "fit", "module": "coil"}), "only once")
	check(p.inventory.is_empty(), "paid %s" % str(p.inventory))
	var away := GameSim.create("vesh")
	away.add_player(1)
	Travel.arrive(away, 1, Travel.pack(sim, 1))
	check_eq(away.modules, ["boost", "coil"], "the modules go along")
	var loaded := GameSim.create()
	loaded.add_player(1)
	loaded.load_state(sim.save_state())
	check_eq(loaded.modules, ["boost", "coil"], "saved")


func test_far_from_the_ship_no_module_goes_in() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	p.inventory = {"ferrite_plate": 6, "ship_part": 1}
	p.pos = sim.planet.surface_point(sim.spawn_dir.add(sim.spawn_dir.tangent().scaled(0.05)).normalized())
	check(not sim.submit(1, {"type": "fit", "module": "boost"}), "too far")
	check_eq(p.inventory.ship_part, 1, "nothing paid")
