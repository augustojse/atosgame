extends TestCase


func test_the_giant_of_vesh_floats_and_can_still_be_climbed() -> void:
	var home := GameSim.create()
	var sim := GameSim.create("vesh")
	check(not home.creature.floats(), "the Orrun of Teyra walks")
	check(sim.creature.floats(), "the one of Vesh floats")
	sim.creature.refresh(false)
	var high := sim.creature.body_origin().sub(sim.creature.pos).to_v3().length()
	check(high > float(home.creature_config.shoulder_height_m) + 8.0, "higher")
	var view := CreatureView.new()
	view.setup(sim)
	view.update(0.016, sim.creature.pos, sim.creature.pos)
	for i in view.feet.size():
		var foot: DVec3 = view.feet[i]
		check_near(foot.length() - sim.planet.radius, maxf(sim.planet.height(foot.normalized()), -0.5), 0.01,
				"a tendril touches the ground")
		var top := sim.creature.to_universe(view.leg_top(i))
		var climb := foot.distance_to(top)
		var cost := climb / float(sim.rules.climb_speed) * float(sim.rules.climb_cost_per_s)
		check(cost < float(sim.rules.max_stamina), "full stamina is enough")
	view.free()
