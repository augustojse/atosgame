extends TestCase
## Creature study: scan, watch, help, and what each step gives.


func _sim() -> GameSim:
	var sim := GameSim.create()
	sim.add_player(1).inventory = {"bulbfruit": 3, "glowsap": 3}
	return sim


## A herd next to the player, on dry steppe.
func _herd(sim: GameSim) -> Dictionary:
	var p: Dictionary = sim.players[1]
	var start: DVec3 = p.pos.normalized()
	var side: Vector3 = start.tangent().to_v3()
	for d in range(40, 600, 5):
		for a in 12:
			var dir: DVec3 = p.pos.add(DVec3.from_v3(side.rotated(start.to_v3(), TAU * a / 12.0) * d)).normalized()
			if sim.planet.biome(dir) == "steppe" and sim.planet.height(dir) > 3.0:
				p.pos = sim.planet.surface_point(dir)
				for i in 200:
					sim.tick(0.05)
					if not sim.hoppers.herd.is_empty():
						return p
	return p


func _stand_by(sim: GameSim, p: Dictionary, offset: float) -> void:
	var at: DVec3 = sim.hoppers.herd[0].pos
	p.pos = sim.planet.surface_point(at.add(at.tangent().scaled(offset)).normalized())


func test_a_herd_lives_on_the_steppe_and_runs_from_a_runner() -> void:
	var sim := _sim()
	var p := _herd(sim)
	check_eq(sim.hoppers.herd.size(), 5, "herd")
	_stand_by(sim, p, 12.0)
	p.sprinting = true
	var before: float = sim.hoppers.herd[0].pos.distance_to(p.pos)
	for i in 30:
		sim.tick(0.05)
	check(sim.hoppers.herd[0].pos.distance_to(p.pos) > before + 4.0, "it ran")


func test_scan_watch_and_help_go_in_order() -> void:
	var sim := _sim()
	var p := _herd(sim)
	_stand_by(sim, p, 3.0)
	check(not sim.submit(1, {"type": "help", "species": "hopper"}), "no help for a stranger")
	check(not sim.submit(1, {"type": "scan", "species": "orrun"}) \
			or sim.distance_to_species("orrun", p.pos) <= 45.0, "too far to scan")
	check(sim.submit(1, {"type": "scan", "species": "hopper"}), "scan")
	check(not sim.submit(1, {"type": "scan", "species": "hopper"}), "one scan")
	for i in 320:
		_stand_by(sim, p, 3.0)
		sim.hoppers.herd[0].flee = 0.0
		sim.tick(0.1)
	check(sim.study.watched(p, "hopper"), "watched %.1f" % Study.entry(p, "hopper").watch)
	# A watched herd lets the player walk up to it.
	sim.hoppers.herd[0].goal = null
	sim.hoppers.herd[0].flee = 0.0
	_stand_by(sim, p, 3.0)
	sim.tick(0.1)
	check_eq(sim.hoppers.herd[0].flee, 0.0, "not afraid")
	_stand_by(sim, p, 3.0)
	check_eq(sim.helpable(1), "hopper", "it can be helped")
	check(sim.submit(1, {"type": "help", "species": "hopper"}), "help")
	check_eq(p.inventory.get("bulbfruit", 0), 2, "it ate one")
	check(sim.submit(1, {"type": "comb"}), "comb")
	check_eq(p.inventory.get("fiber", 0), 4, "wool")
	check(not sim.submit(1, {"type": "comb"}), "once a day")


func test_a_friend_of_the_skitters_is_not_hunted_and_the_record_is_saved() -> void:
	var sim := _sim()
	var p: Dictionary = sim.players[1]
	Study.entry(p, "skitter").friend = true
	var loaded := GameSim.create()
	loaded.add_player(1)
	loaded.load_state(sim.save_state())
	check(Study.friend(loaded.players[1], "skitter"), "saved")
	var other := GameSim.create()
	other.add_player(1)
	other.apply_snapshot(sim.snapshot(), 2)
	check(Study.friend(other.players[1], "skitter"), "sent over the network")


func test_a_loaded_herd_grazes_on() -> void:
	var sim := _sim()
	_herd(sim)
	var loaded := GameSim.create()
	loaded.add_player(1)
	loaded.load_state(sim.save_state())
	for i in 100:
		loaded.tick(0.2)
	check_eq(loaded.hoppers.herd.size(), 5, "herd")
	check(loaded.hoppers.home != null, "home")


func test_a_new_player_finds_the_herd_near_the_camp() -> void:
	var sim := _sim()
	var camp := sim.start_position()
	sim.players[1].pos = camp.copy()
	sim.tick(0.1)
	check_eq(sim.hoppers.herd.size(), 5, "herd at the start")
	var d: float = sim.hoppers.home.distance_to(camp)
	check(d < 160.0, "%.0f m from the camp" % d)
	check_eq(sim.planet.biome(sim.hoppers.home.normalized()), "steppe", "on yellow ground")


func test_a_friend_of_the_herd_rides_an_animal_and_gives_it_back() -> void:
	var sim := _sim()
	var p: Dictionary = sim.players[1]
	_herd(sim)
	_stand_by(sim, p, 3.0)
	check(not sim.submit(1, {"type": "mount"}), "a stranger cannot ride")
	Study.entry(p, "hopper").friend = true
	var animals := sim.hoppers.herd.size()
	check(sim.submit(1, {"type": "mount"}), "mount")
	check(p.mounted, "on the animal")
	check_eq(sim.hoppers.herd.size(), animals - 1, "the herd is one short")
	check(not sim.submit(1, {"type": "mount"}), "one animal at a time")
	# The save keeps the rider on the animal.
	var loaded := GameSim.create()
	loaded.add_player(1)
	loaded.load_state(sim.save_state())
	check(loaded.players[1].mounted, "saved")
	var other := GameSim.create()
	other.apply_snapshot(sim.snapshot(), 2)
	check(other.players[1].mounted, "the others see the rider")
	# A long way from the herd, the animal comes along.
	p.pos = sim.planet.surface_point(p.pos.add(p.pos.tangent().scaled(400.0)).normalized(), 0.3)
	for i in 20:
		sim.tick(0.2)
	check(sim.submit(1, {"type": "dismount"}), "get off")
	check(not p.mounted, "on foot")
	check(sim.hoppers.herd[0].pos.distance_to(p.pos) < 2.0, "the animal is here")
	check(sim.can_mount(1), "and can be ridden again")
