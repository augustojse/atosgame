extends TestCase
## The task for two players on the Orrun.


func _rider(sim: GameSim, id: int, z: float, working: bool) -> void:
	var at := Vector3(0, sim.creature.deck_height(0.0, z), z)
	sim.report_motion(id, sim.creature.to_universe(at), false, false, true,
			Vector3.FORWARD, false, working)


func _sim(players: int) -> GameSim:
	var sim := GameSim.create()
	for id in range(1, players + 1):
		sim.add_player(id).inventory = {"cutter": 1}
	return sim


func _run(sim: GameSim, seconds: float, jobs: Dictionary) -> void:
	for i in int(seconds * 10.0):
		for id: int in jobs:
			_rider(sim, id, jobs[id], true)
		sim.tick(0.1)


func test_one_player_alone_only_upsets_the_orrun() -> void:
	var sim := _sim(1)
	_run(sim, 5.0, {1: 14.0})
	check_eq(sim.burr_progress, 0.0, "no progress")
	check(sim.creature.stress > 80.0 or sim.creature.warning_left > 0.0 or sim.creature.shake_left > 0.0,
			"stress %.0f" % sim.creature.stress)
	check(sim.has_burr(), "the burr stays")


func test_two_players_free_it_and_both_get_the_reward() -> void:
	var sim := _sim(2)
	_run(sim, 8.0, {1: 14.0, 2: -16.0})
	check(sim.burr_progress > 7.0, "progress %.1f" % sim.burr_progress)
	check_eq(sim.creature.stress, 0.0, "calm")
	_run(sim, 8.0, {1: 14.0, 2: -16.0})
	check(not sim.has_burr(), "gone")
	for id in [1, 2]:
		check_eq(sim.players[id].inventory.get("skyseed", 0), 3, "seeds of player %d" % id)
		check(int(sim.players[id].xp.wayfaring) >= 200, "experience of player %d" % id)
	check(sim.snapshot().burr[1] > sim.clock, "others learn that it is gone")
	sim.clock += float(sim.planet.config.day_length_s)
	check(sim.has_burr(), "a day later it grows again")


func test_both_must_stand_at_their_places_and_hold() -> void:
	var sim := _sim(2)
	_run(sim, 3.0, {1: 14.0, 2: 0.0})
	check_eq(sim.burr_progress, 0.0, "the middle of the back is not the head")
	sim = _sim(2)
	for i in 30:
		_rider(sim, 1, 14.0, true)
		_rider(sim, 2, -16.0, false)
		sim.tick(0.1)
	check_eq(sim.burr_progress, 0.0, "the helper does not hold")
	sim = _sim(2)
	sim.players[1].inventory = {}
	_run(sim, 3.0, {1: 14.0, 2: -16.0})
	check_eq(sim.burr_progress, 0.0, "no cutter")
