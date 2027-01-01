extends SceneTree
## One long play through the features, in the real game: build, story, village,
## wreck, water, animals, riding, flight to Vesh and back, save and load.
## Run it with tools/session.sh, which keeps it away from your own save.
var game: Node3D
var sim: GameSim
var fails := 0
func _init():
	_run.call_deferred()
func ok(c: bool, what: String):
	if not c:
		fails += 1
	printerr("PASS " if c else "FAIL ", what)
func wait(n: int):
	for i in n:
		await physics_frame
func load_wait():
	await wait(3)
	while current_scene == null or not current_scene.is_inside_tree() or current_scene.is_loading():
		await process_frame
	game = current_scene
	game._close_menu()
	game.input_override = PlayerInput.new()
	sim = game.sim
	await wait(60)
func p() -> Dictionary:
	return sim.players[1]
func go(at: DVec3, lift := 0.3):
	p().pos = sim.planet.surface_point(at.normalized(), lift)
	p().warps += 1
	await wait(90)
func press() -> String:
	# One physics step only: a second one would press E twice.
	await process_frame
	var what: String = game.prompt
	game.input_override.use_pressed = true
	await physics_frame
	await process_frame
	game.input_override.use_pressed = false
	await wait(10)
	game._close_menu()
	return what
func beside(at: DVec3, metres: float) -> DVec3:
	return at.add_v3(at.normalized().tangent().to_v3() * metres)
func pages():
	for name in ["pause"]:
		game.menu.open(name)
		await wait(2)
	for name in ["inventory", "build", "tasks", "skills", "creatures", "settings"]:
		game.menu._show(name)
		await wait(3)
		ok(game.menu.page == name, "page %s opens" % name)
	game.menu.back()
	game._close_menu()
	await wait(2)
func _run():
	change_scene_to_file("res://src/main.tscn")
	await load_wait()
	if "--verify" in OS.get_cmdline_user_args():
		var want: Array = FileAccess.open("user://expect", FileAccess.READ).get_var()
		ok(sim.world == "teyra" and p().inventory == want[0] and p().in_ship, "load keeps world, pack and ship")
		ok(sim.buildings.size() == want[1] and p().looted.size() == 1 and p().companion >= 0,
				"load keeps buildings, crates and companion")
		printerr("done, fails: ", fails)
		quit()
		return
	var id := 1
	await pages()
	# Craft and build.
	p().inventory = {"stone": 80, "fiber": 60, "reedwood": 60, "glowsap": 30, "ferrite": 30}
	game._on_menu("craft", "cutter")
	await wait(5)
	ok(sim.count(id, "cutter") == 1, "craft cutter")
	var at := sim.start_position()
	var n := 0
	for kind in ["campfire", "workbench", "tent", "beacon"]:
		await go(beside(at, 12.0 + 8.0 * n))
		n += 1
		var before: int = sim.buildings.size() + sim.building.snapshot().size()
		game._on_menu("build", kind)
		await wait(10)
		ok(sim.buildings.any(func(b): return b.kind == kind), "build " + kind)
	# Story beacon.
	await go(sim.story.places[0])
	var pr := await press()
	ok(p().logs.size() == 1, "read beacon (%s)" % pr)
	# Village.
	await go(sim.village.places[0])
	var task: Dictionary = sim.village.task(p(), 0)
	for item in task.get("want", {}):
		p().inventory[item] = int(task.want[item])
	pr = await press()
	ok(p().quests.size() == 1, "village task (%s)" % pr)
	# Wreck.
	await go(sim.wreck.guard_pos)
	var tries := 0
	while tries < 20 and sim.wreck.in_strike(game.player.upos, sim.clock):
		p().health = 100.0
		await press()
		tries += 1
	await go(sim.wreck.crates[0])
	pr = await press()
	ok(p().looted.size() == 1, "loot crate (%s, %d strikes)" % [pr, tries])
	# Water: fish and dive.
	var shore: DVec3 = null
	var deep: DVec3 = null
	var side := sim.spawn_dir.tangent().to_v3()
	for ring in range(1, 120):
		for step in 24:
			var dir := sim.spawn_dir.scaled(sim.planet.radius).add_v3(side.rotated(sim.spawn_dir.to_v3(), TAU * step / 24.0) * ring * 12.0).normalized()
			if shore == null and sim.planet.height(dir) > 0.2 and sim.planet.near_water(dir, 2.5):
				shore = dir
			if deep == null and sim.planet.height(dir) < -6.0:
				deep = dir
		if shore != null and deep != null:
			break
	ok(shore != null and deep != null, "water found")
	game._on_menu("craft", "rod")
	await wait(5)
	await go(shore)
	pr = await press()
	ok(p().bite_at > 0.0, "cast line (%s)" % pr)
	var waited := 0
	while waited < 700 and p().bite_at > 0.0 and sim.clock < p().bite_at:
		await wait(5)
		waited += 5
	await wait(20)
	pr = await press()
	ok(p().inventory.get("fish", 0) >= 1, "catch fish (%s)" % pr)
	p().pos = deep.scaled(sim.planet.radius - 0.5)
	p().warps += 1
	game.input_override.down = true
	var air: float = p().air
	await wait(240)
	ok(p().air < air, "dive uses air (%.0f -> %.0f)" % [air, p().air])
	game.input_override.down = false
	p().air = float(sim.rules.air_s)
	p().health = 100.0
	# Companion.
	var spot: DVec3 = null
	for k in 60:
		await go(beside(sim.start_position(), 40.0 + 25.0 * k))
		if sim.wildlife.kind >= 0:
			break
	ok(sim.wildlife.kind >= 0, "animals of a region are near")
	if sim.wildlife.kind >= 0:
		var species := sim.wildlife.id_of(sim.wildlife.kind)
		Study.entry(p(), species).merge({"seen": true, "watch": 99.0, "friend": true}, true)
		await wait(30)
		var near: DVec3 = sim.wildlife.herd[0].pos
		await go(near)
		pr = await press()
		ok(p().companion >= 0, "adopt a young one (%s)" % pr)
	# Ride.
	Study.entry(p(), "hopper").merge({"seen": true, "watch": 99.0, "friend": true}, true)
	await go(sim.hoppers.herd[0].pos)
	for k in 3:
		if p().mounted:
			break
		pr = await press()
	ok(p().mounted, "ride a ridgehopper (%s)" % pr)
	if p().mounted:
		await press()
		ok(not p().mounted, "get off")
	# Repair, fly, travel.
	await go(beside(sim.ship_pos, 3.0))
	for part in sim.items.repairs:
		sim.repaired[part] = true
	pr = await press()
	ok(p().in_ship, "board (%s)" % pr)
	var kept: Dictionary = p().inventory.duplicate()
	var built: int = sim.buildings.size()
	p().pos = sim.planet.surface_point(sim.spawn_dir, 2100.0)
	p().warps += 1
	await wait(30)
	pr = await press()
	ok(pr.contains("star map"), "star map prompt (%s)" % pr)
	game._on_menu("travel", "vesh")
	await load_wait()
	ok(sim.world == "vesh", "arrive on vesh")
	# A young animal stays on its own world.
	ok(p().inventory == kept and p().companion < 0, "pack carried, the companion waits on teyra")
	p().pos = sim.planet.surface_point(sim.spawn_dir, 2100.0)
	p().warps += 1
	await wait(30)
	game._on_menu("travel", "teyra")
	await load_wait()
	ok(sim.world == "teyra", "back on teyra")
	ok(sim.buildings.size() == built, "buildings kept %d of %d" % [sim.buildings.size(), built])
	ok(p().looted.size() == 1 and p().quests.size() == 1 and p().logs.size() == 1, "quests, crates and logs kept")
	ok(sim.repaired.size() == 3, "ship stays repaired")
	game.save_game()
	FileAccess.open("user://expect", FileAccess.WRITE).store_var([p().inventory, built])
	printerr("done, fails: ", fails)
	quit()
