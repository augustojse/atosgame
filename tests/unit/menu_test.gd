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
	menu.buildings = sim.items.buildings
	menu.pieces = sim.building.data.pieces
	menu.inventory_rows = func() -> Array:
		return [{"text": "Cutter", "command": "craft", "argument": "cutter", "open": true}]
	var asked: Array = []
	menu.chosen.connect(func(command: String, argument: String) -> void:
		asked.append([command, argument]))
	tree.root.add_child(menu)
	menu.open("pause")
	menu._open_from_pause("inventory")
	var make := menu._first_control(menu._box) as Button
	check(make != null, "a gamepad has a button to start from")
	make.pressed.emit()
	check_eq(asked.back(), ["craft", "cutter"], "a recipe button asks to craft")
	menu.back()
	check_eq(menu.page, "pause", "back to pause")
	menu._open_from_pause("build")
	(menu._first_control(menu._box) as Button).pressed.emit()
	check_eq(asked.back()[0], "build", "a camp button asks to build")
	menu.back()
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


func test_tab_and_b_open_their_pages_and_close_them() -> void:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await frames(5)
	for pair: Array in [["inventory", "inventory"], ["build", "build"]]:
		var key := InputEventAction.new()
		key.action = pair[0]
		key.pressed = true
		check(game._page_key(key), "%s opens" % pair[0])
		check_eq(game.menu.page, pair[1], "the page")
		check(game._page_key(key), "%s closes" % pair[0])
		check(not game.menu.is_open(), "closed")
	game.sim.players[game.net.local_id()].inventory = {"stone": 3, "fiber": 4}
	game._on_menu("craft", "cutter")
	await frames(3)
	check_eq(game.sim.count(game.net.local_id(), "cutter"), 1, "the inventory makes a cutter")
	game._on_menu("piece", "wood_wall")
	check(game.build_mode and game.piece_kind() == "wood_wall", "the build menu picks a piece")
	game.queue_free()
	await frames(2)


func test_a_long_page_starts_at_the_top_and_can_scroll() -> void:
	var menu := GameMenu.new()
	menu.task_rows = func() -> Array:
		var rows: Array = []
		for i in 80:
			rows.append("line %d" % i)
		return rows
	tree.root.add_child(menu)
	menu.open("tasks")
	await frames(4)
	var scroll: ScrollContainer = menu.find_children("*", "ScrollContainer", true, false)[0]
	check(scroll.get_v_scroll_bar().max_value > scroll.size.y, "taller than the screen")
	check_eq(scroll.scroll_vertical, 0, "from the top")
	menu.queue_free()


func test_the_photo_view_moves_its_own_camera_and_goes_back() -> void:
	var game: Node3D = load("res://src/main.tscn").instantiate()
	game.input_override = PlayerInput.new()
	tree.root.add_child(game)
	await frames(5)
	var stood: DVec3 = game.player.upos.copy()
	var clock: float = game.sim.clock
	game._on_menu("photo", "")
	game.input_override.move = Vector2(0, 1)
	game.input_override.sprint = true
	await frames(240)
	check(game.photo.active and not game.hud.visible, "on, with no text")
	check(game.photo.upos.distance_to(stood) > 10.0, "the camera moved")
	check(game.photo.upos.distance_to(stood) < 60.0, "and it stays near")
	check(game.player.upos.distance_to(stood) < 0.5, "the player did not")
	check_eq(game.sim.clock, clock, "a solo world stops")
	game.leave_photo()
	check(not game.photo.active and game.hud.visible, "off")
	check(game.get_viewport().get_camera_3d() == game.player.camera, "the camera of the player")
	game.queue_free()
	await frames(2)
