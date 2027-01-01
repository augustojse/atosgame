extends TestCase


func test_a_pilot_at_the_station_trades() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	p.inventory = {"ferrite_plate": 10}
	check(not sim.submit(1, {"type": "trade", "offer": 0}), "not from the ground")
	p.in_ship = true
	p.pos = sim.station_pos.copy()
	check(sim.planet.altitude(p.pos) > 2000.0, "in orbit")
	check(sim.submit(1, {"type": "trade", "offer": 0}), "trade")
	check_eq(p.inventory, {"ferrite_plate": 2, "ship_part": 1}, "paid and got")
	check(not sim.submit(1, {"type": "trade", "offer": 0}), "not enough")
	check(not sim.submit(1, {"type": "trade", "offer": 99}), "no such offer")
	check(not sim.submit(1, {"type": "trade", "offer": -1}), "no offer")
	p.inventory = {"ferrite_plate": 8, "ship_part": sim.stack(p)}
	check_eq(sim.trade_problem(1, 0), "your pack is full", "full")
	check(not sim.submit(1, {"type": "trade", "offer": 0}), "nothing is lost")
	check_eq(p.inventory.ferrite_plate, 8, "kept")
