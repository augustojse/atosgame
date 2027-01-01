extends TestCase


func test_the_goal_counts_what_is_missing_and_says_where_to_look() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	var goal := sim.objective(1)
	check(goal.contains("stone 0/3, fiber 0/4. Look for grey rocks"), goal)
	p.inventory = {"stone": 3, "fiber": 1}
	check(sim.objective(1).contains("stone 3/3, fiber 1/4. Look for yellow grass"), sim.objective(1))
	p.inventory = {"cutter": 1}
	check(sim.objective(1).contains("campfire"), "then the campfire")
	p.inventory = {"cutter": 1, "stone": 4, "reedwood": 5}
	check(sim.objective(1).contains("You have the materials"), "ready")
	var shown := Controls.fill(sim.objective(1), false)
	check(shown.contains("Press B") and not shown.contains("{"), shown)
	check(Controls.fill(sim.objective(1), true).contains("D-pad down"), "gamepad names")


func test_a_new_player_sees_a_short_task_page() -> void:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await frames(5)
	var rows: Array = game._task_rows()
	check(rows.size() <= 8, "short: %s" % str(rows))
	check(not rows.has("Goals of this week:"), "no weekly goals yet")
	game.sim.players[game.net.local_id()].inventory["cutter"] = 1
	check(game._task_rows().has("Goals of this week:"), "they come with the cutter")
	var unknown: Array = game._creature_rows().filter(
			func(r: String) -> bool: return r.begins_with("Unknown"))
	check_eq(unknown.size(), 1, "one line for the unknown animals")
	var makes: Array = game._inventory_rows().filter(
			func(r: Dictionary) -> bool: return String(r.get("argument", "")) in ["fish_stew", "boost"])
	check(makes.is_empty(), "no fish or ship modules yet")
	game.queue_free()
	await frames(2)
