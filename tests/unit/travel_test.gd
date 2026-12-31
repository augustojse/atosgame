extends TestCase

const PATH := "user://travel_test.dat"
const Main = preload("res://src/main.gd")


func test_the_second_world_is_its_own_place() -> void:
	var home := GameSim.create()
	var away := GameSim.create("vesh")
	check_eq(home.planet.config.name, "Teyra", "home")
	check_eq(away.planet.config.name, "Vesh", "away")
	check(away.planet.radius < home.planet.radius, "smaller")
	check_eq(away.regions.data.regions[0].name, "Red Landing", "its own names")
	check_eq(away.story.places.size(), 0, "no story there yet")
	check(home.wildlife.species[0].name != away.wildlife.species[0].name, "its own animals")
	check(away.study.data.species.has("vesh_wild0"), "its own journal")
	check(away.planet.height(away.spawn_dir) > 0.0, "a dry landing place")
	check_eq(SaveGame.world_path(PATH, "teyra"), PATH, "home keeps the old file")
	check_eq(SaveGame.world_path(PATH, "vesh"), "user://travel_test_vesh.dat", "one file each")


func test_the_ship_and_the_pack_go_along() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	p.in_ship = true
	p.pos = sim.planet.surface_point(sim.spawn_dir, 2100.0)
	check(not sim.can_travel(1), "not with a broken ship")
	for part: String in sim.items.repairs:
		sim.repaired[part] = true
	check(sim.can_travel(1), "from above the air")
	p.inventory = {"stone": 7}
	sim.clock = 900.0
	var bag := Travel.pack(sim, 1)
	var away := GameSim.create("vesh")
	away.add_player(1)
	Travel.arrive(away, 1, bag)
	var q: Dictionary = away.players[1]
	check_eq(q.inventory, {"stone": 7}, "the pack")
	check_eq(away.clock, 900.0, "the clock")
	check_eq(away.repaired.size(), away.items.repairs.size(), "the ship stays repaired")
	check(q.in_ship and away.planet.altitude(q.pos) > 1000.0, "high in the ship")
	check(away.objective(1).contains("Vesh"), "says where you are")
	SaveGame.write_world(PATH, "vesh")
	check_eq(SaveGame.read_world(PATH), "vesh", "remembered")
	SaveGame.forget_worlds(PATH)
	check_eq(SaveGame.read_world(PATH), "teyra", "forgotten for a new game")


func test_a_flight_loads_the_other_world() -> void:
	var bag_sim := GameSim.create()
	bag_sim.add_player(1).inventory = {"fiber": 3}
	for part: String in bag_sim.items.repairs:
		bag_sim.repaired[part] = true
	Main.arriving = {"world": "vesh", "bag": Travel.pack(bag_sim, 1)}
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await frames(10)
	check_eq(game.sim.world, "vesh", "the other world")
	check_eq(game.player.mode, "ship", "in the ship")
	check_eq(game.sim.players[1].inventory, {"fiber": 3}, "with the pack")
	check(Main.arriving.is_empty(), "used once")
	Main.skip_menu = false
	game.queue_free()
