extends TestCase


func test_each_week_has_three_goals_for_every_computer() -> void:
	var a := Weekly.new(GameData.load_json("weekly"))
	var b := Weekly.new(GameData.load_json("weekly"))
	var seen := {}
	for week in 20:
		var goals := a.goals(week)
		check_eq(goals.size(), 3, "3 goals")
		check_eq(goals, b.goals(week), "the same everywhere")
		var keys := {}
		for goal: Dictionary in goals:
			keys[goal.key] = true
		check_eq(keys.size(), 3, "no goal twice")
		seen[str(keys.keys())] = true
	check(seen.size() > 5, "the weeks differ")


func test_a_goal_pays_once_and_a_new_week_starts_again() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	var goal: Dictionary = sim.weekly.goals(7)[0]
	var item: String = goal.reward.keys()[0]
	sim.week = 7
	sim._count_week(1, p, goal.key, int(goal.need) - 1)
	check_eq(p.inventory.get(item, 0), 0, "not yet")
	sim._count_week(1, p, goal.key, 5)
	check_eq(p.inventory[item], int(goal.reward[item]), "paid")
	sim._count_week(1, p, goal.key, 5)
	check_eq(p.inventory[item], int(goal.reward[item]), "once")
	check_eq(Weekly.progress(p, 7, goal.key), int(goal.need), "full")
	check_eq(Weekly.progress(p, 8, goal.key), 0, "a new week starts at 0")
	sim._count_week(1, p, "no such goal", 3)
	var loaded := GameSim.create()
	loaded.load_state(sim.save_state())
	check_eq(Weekly.progress(loaded.players[1], 7, goal.key), int(goal.need), "saved")
