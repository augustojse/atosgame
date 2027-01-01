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
	check_eq(names.size(), 9, "9 worlds with their own names")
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


func test_three_stars_open_the_dead_star() -> void:
	var p: Dictionary
	var garden: Array = []
	for id: String in ["s1w1", "s2w2", "s3w1"]:
		check(not Galaxy.rare_open(garden), "shut")
		var sim := GameSim.create(id)
		p = sim.add_player(1)
		p.garden = garden
		p.pos = sim.story.places[0]
		check(sim.submit(1, {"type": "read", "beacon": 0}), "%s: read the stone" % id)
		garden = Travel.pack(sim, 1).player.garden
		check(garden.has(id), "carried")
	check(Galaxy.rare_open(garden), "open")
	var home := GameSim.create()
	p = home.add_player(1)
	p.in_ship = true
	p.pos = home.planet.surface_point(home.spawn_dir, 2100.0)
	for part: String in home.items.repairs:
		home.repaired[part] = true
	p.inventory = {"fuel_cell": 1}
	check(not home.pay_flight(1, "nhal"), "no stones, no flight")
	p.garden = garden
	check(home.pay_flight(1, "nhal"), "the way is open")


func test_each_world_has_its_own_giant() -> void:
	var seen := {}
	for system: Dictionary in Galaxy.systems():
		for world: Dictionary in system.worlds:
			var look := Giants.look(world.id)
			check(int(look.legs) in [4, 6, 8], "%s: legs" % world.id)
			check(not seen.has(look.hash()), "%s: its own look" % world.id)
			seen[look.hash()] = true
	var sim := GameSim.create("vesh")
	var view := CreatureView.new()
	view.setup(sim)
	check_eq(view.feet.size(), 8, "the model has the legs of its world")
	view.free()
