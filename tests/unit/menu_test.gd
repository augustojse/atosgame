extends TestCase


func test_settings_keep_their_values_and_refuse_bad_ones() -> void:
	var path := "user://test_settings.cfg"
	var first := Settings.new()
	first.put("volume", 0.25)
	first.put("look_speed", 99.0)
	first.put("invert_y", "yes")
	first.put("no_such_setting", 1)
	check_eq(first.values.look_speed, 3.0, "stays in range")
	check_eq(first.values.invert_y, false, "a wrong type is ignored")
	check_eq(first.write(path), OK, "written")
	var second := Settings.new()
	second.read(path)
	check_eq(second.values.volume, 0.25, "volume read back")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("not a settings file [[[")
	file.close()
	var third := Settings.new()
	third.read(path)
	check_eq(third.values.volume, 1.0, "a broken file leaves the defaults")
	DirAccess.remove_absolute(path)


func test_every_button_action_has_a_name_for_both_devices() -> void:
	Controls.setup()
	for action: String in Controls.BUTTONS:
		check(InputMap.has_action(action), "%s exists" % action)
		check(Controls.label(action, false) != "" and Controls.label(action, true) != "", action)
	var jump := InputMap.action_get_events("jump")
	check(jump.any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton), "jump on a gamepad")


func test_the_first_steps_go_one_by_one() -> void:
	var lessons := Tutorial.new()
	check("W A S D" in lessons.text(false), lessons.text(false))
	check("left stick" in lessons.text(true), lessons.text(true))
	lessons.watch(0.0, 0.0, true, true, false)
	check_eq(lessons.step, 0, "a jump does not finish the walking step")
	for i in 100:
		lessons.watch(0.1, 0.02, false, false, false)
	check_eq(lessons.step, 2, "walked and looked")
	lessons.watch(0.0, 0.0, true, false, false)
	lessons.watch(0.0, 0.0, false, true, false)
	lessons.watch(0.0, 0.0, false, true, true)
	check(lessons.is_done(), "all steps done")
	check_eq(lessons.text(false), "", "no more text")


func test_the_menu_pages_open_and_go_back() -> void:
	var sim := GameSim.create()
	var menu := GameMenu.new()
	menu.settings = Settings.new()
	menu.recipes = sim.items.recipes
	menu.buildings = sim.items.buildings
	var asked: Array = []
	menu.chosen.connect(func(command: String, argument: String) -> void:
		asked.append([command, argument]))
	tree.root.add_child(menu)
	menu.open("pause")
	menu._show("make")
	var buttons := menu._box.get_children().filter(func(c: Node) -> bool: return c is Button)
	check_eq(buttons.size(), sim.items.recipes.size() + sim.items.buildings.size() + 1, "make list")
	(buttons[0] as Button).pressed.emit()
	check_eq(asked.back()[0], "craft", "a recipe button asks to craft")
	menu.back()
	check_eq(menu.page, "pause", "back to pause")
	menu.back()
	check_eq(asked.back()[0], "resume", "back from pause resumes")
	menu.queue_free()
	await frames(1)


func test_the_pause_menu_stops_a_game_for_one() -> void:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await frames(5)
	game._open_menu()
	var clock: float = game.sim.clock
	await frames(20)
	check_eq(game.sim.clock, clock, "time stands still")
	game._on_menu("resume", "")
	await frames(20)
	check(game.sim.clock > clock, "time goes on")
	game.queue_free()
	await frames(2)


func test_joining_from_the_menu_has_a_player_at_once() -> void:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await frames(2)
	game._open_menu()
	# No host answers. The game must go on without errors.
	game._on_menu("join", "127.0.0.1")
	check(game.sim.players.has(game.net.local_id()), "the new player exists")
	check(not game.menu.is_open(), "the menu closed")
	await frames(10)
	game.queue_free()
	await frames(2)
	tree.get_multiplayer().multiplayer_peer = OfflineMultiplayerPeer.new()


func test_a_window_larger_than_the_screen_is_made_to_fit() -> void:
	var main: GDScript = load("res://src/main.gd")
	check_eq(main.fitted(Vector2i(1920, 1080), Vector2i(1536, 830)), Vector2i(1475, 830), "it fits")
	check_eq(main.fitted(Vector2i(1280, 720), Vector2i(1920, 1050)), Vector2i(1280, 720), "no change")
