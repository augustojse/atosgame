extends Node
## Measures frame times in fixed scenes, then quits.
## Use: godot --path . --resolution 1920x1080 -- --bench
## Add --gpu-index N before "--" to choose a graphics card.

const WARMUP_S := 2.0
const MEASURE_S := 8.0

var game: Node3D


func _ready() -> void:
	game = get_parent()
	game.input_override = PlayerInput.new()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_run.call_deferred()


func _run() -> void:
	var sim: GameSim = game.sim
	var player: Player = game.player
	var start := Time.get_ticks_msec()
	await _settle()
	print("bench: first load %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	print("bench: %s, %s" % [RenderingServer.get_video_adapter_name(), get_viewport().size])
	await _measure("crash site, turning", 0.6)
	player.spawn(sim.planet.surface_point(
			sim.creature.pos.add(sim.creature.pos.tangent().scaled(70.0)).normalized(), 0.5), sim.creature.pos)
	game._rebase(player.upos.copy())
	await _settle()
	await _measure("near the Orrun, turning", 0.6)
	await _measure("walking forward", 0.0, Vector2(0, 1))
	sim.submit(1, {"type": "debug_repair"})
	player.spawn(sim.planet.surface_point(sim.ship_pos.normalized(), 0.5), sim.start_position())
	game._rebase(player.upos.copy())
	sim.players[1].pos = player.upos.copy()
	sim.submit(1, {"type": "board"})
	game.input_override.jump = true
	await _measure("flight from ground to space", 0.0, Vector2.ZERO, 45.0)
	get_tree().quit()


func _settle() -> void:
	for i in 100000:
		await get_tree().process_frame
		if i > 3 and game.planet_view.is_settled():
			return


func _measure(label: String, turn: float, move := Vector2.ZERO, seconds := MEASURE_S) -> void:
	game.input_override.move = move
	var times := PackedFloat64Array()
	var total := 0.0
	var last := Time.get_ticks_usec()
	var warm := 0.0
	while total < seconds:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000000.0
		last = now
		game.input_override.look = Vector2(turn * dt, 0)
		if warm < WARMUP_S:
			warm += dt
			continue
		times.append(dt)
		total += dt
	times.sort()
	var worst := times[int((times.size() - 1) * 0.99)]
	print("bench: %-28s average %.1f fps, 99th percentile frame %.1f ms, worst %.1f ms, draws %d" % [
		label, times.size() / total, worst * 1000.0, times[times.size() - 1] * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
