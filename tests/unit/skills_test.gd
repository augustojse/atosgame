extends TestCase
## Experience, talent points and what talents change.


func _player(sim: GameSim) -> Dictionary:
	return sim.add_player(1)


func test_levels_follow_the_formula_and_points_come_on_even_levels() -> void:
	var sim := GameSim.create()
	var p := _player(sim)
	check_eq(sim.skills.xp_total(2), 100, "level 2")
	check(absi(sim.skills.xp_total(10) - 5219) < 30, "level 10 is near 5,200")
	p.xp.harvest = 99
	check_eq(sim.skills.level(p, "harvest"), 1, "one short")
	check_eq(sim.skills.points(p, "harvest"), 0, "no point yet")
	p.xp.harvest = 100
	check_eq(sim.skills.points(p, "harvest"), 1, "a point at level 2")


func test_the_same_action_gives_less_until_time_passes() -> void:
	var sim := GameSim.create()
	var p := _player(sim)
	var gains: Array[int] = []
	for i in 20:
		var before := int(p.xp.get("harvest", 0))
		sim.skills.gain(p, "harvest", 10, "rock", 100.0 + i)
		gains.append(int(p.xp.harvest) - before)
	check_eq(gains[0], 10, "first")
	check(gains[5] < gains[0], "sixth gives less")
	check_eq(gains[19], 2, "never under 20%")
	var before := int(p.xp.harvest)
	sim.skills.gain(p, "harvest", 10, "rock", 2000.0)
	check_eq(int(p.xp.harvest) - before, 10, "full again later")


func test_about_twelve_harvests_give_a_first_point_and_talents_need_their_order() -> void:
	var sim := GameSim.create()
	var p := _player(sim)
	for i in 30:
		sim.skills.gain(p, "harvest", 10, ["a", "b", "c"][i % 3], i)
		if sim.skills.points(p, "harvest") > 0:
			break
	check(sim.skills.points(p, "harvest") == 1, "a point after a few harvests")
	check(not sim.submit(1, {"type": "learn", "talent": "green_thumb"}), "needs full hands")
	check(sim.submit(1, {"type": "learn", "talent": "full_hands"}), "learned")
	check(not sim.submit(1, {"type": "learn", "talent": "forager"}), "no point left")
	check(not sim.submit(1, {"type": "learn", "talent": "nothing"}), "nonsense")
	check_eq(sim.skills.value(p, "yield", 2.0), 3.0, "one more item")


func test_talents_change_the_numbers_and_respec_gives_points_back() -> void:
	var sim := GameSim.create()
	var p := _player(sim)
	p.xp = {"harvest": 100000, "wayfaring": 100000}
	for talent in ["long_arms", "deep_pockets", "long_glide"]:
		check(sim.submit(1, {"type": "learn", "talent": talent}), talent)
	check_eq(sim.stack(p), int(float(sim.rules.inventory_stack) * 1.5), "deeper pockets")
	check(sim.rule_for(1, "glide_sink", "glide_sink") < float(sim.rules.glide_sink), "longer glide")
	var far: DVec3 = p.pos
	p.pos = sim.ship_pos.copy()
	var points := sim.skills.points(p, "harvest")
	check(sim.submit(1, {"type": "respec"}), "at the ship")
	check_eq(sim.skills.points(p, "harvest"), points + 2, "points back")
	p.pos = far


func test_no_talent_raises_a_number_by_more_than_half() -> void:
	var sim := GameSim.create()
	var all := {"talents": sim.skills.data.talents.keys()}
	for key in ["stack", "gather_reach", "food", "glide_speed", "climb_speed", "safe_fall"]:
		check(sim.skills.value(all, key, 100.0) <= 150.0, key)


func test_new_ground_teaches_wayfaring_and_the_save_remembers() -> void:
	var sim := GameSim.create()
	var p := _player(sim)
	sim.tick(0.1)
	check_eq(int(p.xp.get("wayfaring", 0)), 0, "the start is not a discovery")
	p.pos = sim.planet.surface_point(p.pos.add(p.pos.tangent().scaled(300.0)).normalized())
	sim.tick(0.1)
	check_eq(int(p.xp.wayfaring), 20, "a new place")
	check(not sim.snapshot().players[1].has("places"), "not sent to other computers")
	var path := "user://test_skill_save.dat"
	SaveGame.write(sim, {}, path)
	var later := GameSim.create()
	SaveGame.apply(later, SaveGame.read(later, path))
	DirAccess.remove_absolute(path)
	check_eq(later.players[1].xp, p.xp, "experience")
	check_eq(later.players[1].places.size(), 2, "places")
