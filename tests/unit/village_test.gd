extends TestCase


func test_the_village_stands_on_dry_ground_near_the_camp() -> void:
	var sim := GameSim.create()
	check_eq(sim.village.places.size(), 3, "three people")
	check(sim.village.centre.distance_to(sim.start_position()) < 700.0, "near")
	for place in sim.village.places:
		check(sim.planet.height(place.normalized()) > 1.0, "dry")
	check_eq(GameSim.create("vesh").village.places.size(), 0, "only on the home world")


func test_a_task_takes_things_and_pays_once() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	var heard: Array = []
	sim.event.connect(func(_id: int, text: String) -> void: heard.append(text))
	check(not sim.submit(1, {"type": "talk", "person": 0}), "not from far away")
	p.pos = sim.village.places[0].copy()
	check_eq(sim.village.near(p.pos), 0, "in reach")
	check(sim.submit(1, {"type": "talk", "person": 0}), "hear the task")
	check(heard[-1].contains("4 bulbfruit"), "says what is needed: %s" % heard[-1])
	p.inventory = {"bulbfruit": 5}
	sim.submit(1, {"type": "talk", "person": 0})
	check_eq(p.inventory, {"bulbfruit": 1, "roast_bulbfruit": 4}, "paid and rewarded")
	check_eq(sim.village.task(p, 0).want.keys(), ["reedwood"], "the next task")
	var loaded := GameSim.create()
	loaded.add_player(1)
	loaded.load_state(sim.save_state())
	check_eq(int(loaded.players[1].quests["0"]), 1, "saved")
