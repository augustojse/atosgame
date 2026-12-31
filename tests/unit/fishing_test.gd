extends TestCase


func _by_water(sim: GameSim) -> DVec3:
	var c := sim.start_position().normalized()
	var east := c.tangent()
	var north := c.cross(east)
	for r in range(20, 1200, 10):
		for i in 36:
			var a := TAU * i / 36.0
			var d := c.add(east.scaled(cos(a) * r / sim.planet.radius)) \
					.add(north.scaled(sin(a) * r / sim.planet.radius)).normalized()
			if sim.planet.height(d) > 0.5 and sim.planet.near_water(d, 3.0):
				return sim.planet.surface_point(d)
	return null


func test_a_pull_at_the_bite_catches_a_fish() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	p.pos = _by_water(sim)
	check(not sim.submit(1, {"type": "fish"}), "not without a rod")
	p.inventory = {"rod": 1}
	check(sim.submit(1, {"type": "fish"}), "cast")
	sim.submit(1, {"type": "fish"})
	check_eq(p.inventory.get("fish", 0), 0, "too early catches nothing")
	sim.submit(1, {"type": "fish"})
	sim.clock = p.bite_at + 1.0
	sim.submit(1, {"type": "fish"})
	check_eq(p.inventory.get("fish", 0), 1, "caught")
	sim.submit(1, {"type": "fish"})
	sim.clock = p.bite_at + 10.0
	sim._tick_line(1, p, 0.1)
	check_eq(p.bite_at, 0.0, "too late")


func test_fish_is_cooked_and_stew_feeds_best() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	sim.buildings.append({"kind": "campfire", "pos": p.pos.copy()})
	p.inventory = {"fish": 3, "bulbfruit": 2}
	check(sim.submit(1, {"type": "craft", "recipe": "fish_stew"}), "stew")
	check(sim.submit(1, {"type": "craft", "recipe": "cooked_fish"}), "fish")
	p.food = 10.0
	p.water = 10.0
	check(sim.submit(1, {"type": "eat"}), "eat")
	check_eq(p.food, 70.0, "the stew first")
	check_eq(p.water, 35.0, "it has water")
	sim.submit(1, {"type": "eat"})
	check_eq(p.food, 100.0, "then the fish")
