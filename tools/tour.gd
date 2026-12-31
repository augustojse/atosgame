extends Node
## Takes screenshots of fixed scenes and prints render counts.
## Use: godot --path . -- --shots=DIR (needs a display; Xvfb is enough).

var out_dir := ""
var _rows: Array[String] = []

var game: Node3D
var player: Player
var sim: GameSim


func _ready() -> void:
	game = get_parent()
	player = game.player
	sim = game.sim
	game.input_override = PlayerInput.new()
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _settle(extra: int = 8) -> void:
	for i in 4000:
		await get_tree().process_frame
		if i > 3 and game.planet_view.is_settled() and not game.is_loading():
			break
	for i in extra:
		await get_tree().process_frame


func _look_at(target: DVec3, look_pitch: float) -> void:
	var up := player.up_vector()
	var d := target.sub(player.upos).to_v3()
	player.heading = (d - up * d.dot(up)).normalized()
	player.pitch = look_pitch


func _go(dir: DVec3, lift: float) -> void:
	player.spawn(sim.planet.surface_point(dir, lift), sim.ship_pos)
	game._rebase(player.upos.copy())


func _shot(name: String) -> void:
	await _settle()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join(name + ".png"))
	var chunks: int = game.planet_view.visible_chunks()
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var triangles := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var video := int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	print("shot %s: chunks %d, draw calls %d, triangles %d, video MB %d" % [name, chunks, draws,
		triangles, video])
	_rows.append("| %s | %d | %d | %d | %d |" % [name, chunks, draws, triangles, video])


## The render counts of each shot, as a section for the performance report.
func _write_counts() -> void:
	var file := FileAccess.open(out_dir.path_join("shots.md"), FileAccess.WRITE)
	if file == null:
		push_error("Cannot write shots.md: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string("\n".join(["## Fixed screenshots", "",
		"| Shot | Chunks | Draw calls | Triangles | Video MB |", "|---|---|---|---|---|"] + _rows) + "\n")


func _near(point: DVec3, meters: float, turn: float) -> DVec3:
	var side := point.tangent()
	var other := point.normalized().cross(side)
	return point.add(side.scaled(cos(turn) * meters)).add(other.scaled(sin(turn) * meters)).normalized()


func _run() -> void:
	await _settle(30)
	# The crash site.
	var spawn := sim.start_position()
	_look_at(sim.ship_pos, -0.12)
	await _shot("01-crash-site")
	# The Orrun from the ground.
	var creature := sim.creature
	_go(_near(creature.pos, 75.0, 3.6), 0.3)
	await _settle()
	_look_at(creature.pos, 0.22)
	await _shot("02-orrun")
	# On its back.
	player.mode = "ride"
	player.ride_local = Vector3(1.0, 0.0, 12.0)
	await _settle()
	_look_at(creature.to_universe(Vector3(0, 0, -20)), -0.22)
	await _shot("03-on-the-orrun")
	player.mode = "walk"
	# Fen and highlands, if the planet has them nearby.
	for biome in ["fen", "steppe"]:
		var found := _find_biome(biome)
		if found != null:
			_go(found, 0.5)
			await _settle()
			_look_at(player.upos.add(player.upos.tangent().scaled(30.0)), -0.1)
			await _shot("04-" + biome)
	# Night.
	_go(spawn.normalized(), 0.5)
	sim.clock = float(sim.planet.config.day_length_s) * 0.83
	await _settle()
	_look_at(sim.ship_pos, 0.02)
	await _shot("05-night")
	sim.clock = float(sim.planet.config.day_length_s) * 0.2
	# The canyon and the Elder Belltree.
	var canyon := sim.planet.canyon_center()
	_go(canyon, 1.0)
	await _settle()
	_look_at(sim.planet.surface_point(canyon.add(sim.planet._canyon_axis.scaled(0.05)).normalized(), 40.0), 0.05)
	await _shot("08-canyon")
	var elder := sim.planet.surface_point(sim.elder_dir)
	_go(_near(elder, 210.0, 1.0), 0.5)
	await _settle()
	_look_at(elder, 0.45)
	await _shot("09-elder-belltree")
	# Flight.
	sim.submit(1, {"type": "debug_repair"})
	_go(spawn.normalized(), 0.5)
	sim.players[1].pos = sim.ship_pos.copy()
	player.upos = sim.ship_pos.copy()
	sim.submit(1, {"type": "board"})
	for spec in [["06-climb-300m", 300.0, -0.35], ["07-orbit-2000m", 2100.0, -0.75]]:
		player.mode = "ship"
		player.upos = sim.spawn_dir.scaled(sim.planet.radius + spec[1])
		game._rebase(player.upos.copy())
		player.pitch = spec[2]
		player.ship_velocity = Vector3.ZERO
		await _shot(spec[0])
	_write_counts()
	get_tree().quit()


func _find_biome(biome: String) -> DVec3:
	for ring in range(1, 40):
		for i in 24:
			var d := _near(sim.ship_pos, ring * 80.0, TAU * i / 24.0)
			var h := sim.planet.height(d)
			if h > 1.5 and sim.planet.biome(d) == biome:
				return d
	return null
