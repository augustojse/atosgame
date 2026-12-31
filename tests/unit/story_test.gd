extends TestCase


func test_three_dry_beacons_near_the_camp_tell_the_story_once() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	check_eq(sim.story.places.size(), 3, "three beacons")
	var camp := sim.start_position()
	for place in sim.story.places:
		check(sim.planet.height(place.normalized()) > 1.0, "dry")
		check(place.distance_to(camp) < 1600.0, "near enough to walk: %d m" % place.distance_to(camp))
	check_eq(GameSim.create().story.places[2].to_array(), sim.story.places[2].to_array(), "same each time")
	check(not sim.submit(1, {"type": "read", "beacon": 0}), "not from far away")
	p.pos = sim.story.places[0].copy()
	check_eq(sim.story.near(p.pos), 0, "in reach")
	check(sim.submit(1, {"type": "read", "beacon": 0}), "read")
	sim.submit(1, {"type": "read", "beacon": 0})
	check_eq(p.logs.size(), 1, "counted once")
	check_eq(sim.story.next_unread(p), 1, "the next one")
	var loaded := GameSim.create()
	loaded.add_player(1)
	loaded.load_state(sim.save_state())
	check_eq(loaded.story.next_unread(loaded.players[1]), 1, "saved")


func test_the_tasks_page_and_a_log_page() -> void:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await frames(5)
	var rows: Array = game._task_rows()
	check(rows.any(func(r: String) -> bool: return r.begins_with("The survey beacons: 0 of 3")), "listed")
	game.sim.players[game.net.local_id()].pos = game.sim.story.places[0].copy()
	game._interact({"type": "read", "beacon": 0})
	check_eq(game.menu.page, "log", "the log opens")
	check(game._task_rows().has(game.sim.story.data.beacons[0].title), "kept in the tasks")
	game.queue_free()
	await frames(2)
