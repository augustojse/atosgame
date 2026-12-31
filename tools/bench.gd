extends Node
## Plays a fixed route through the real game, writes a performance report, then
## quits. Use `bash tools/bench.sh`, which also records the computer's state.
## Direct use: godot --path . --resolution 1920x1080 -- --bench=DIR [--route=60]

const WARMUP_S := 2.0
const MEASURE_S := 8.0
const FLIGHT_S := 45.0
const ROUTE_S := 60.0
## Targets from production/rival-plan.md.
const TARGET_P95_MS := 16.7
const TARGET_LOAD_S := 15.0
const TARGET_RAM_MB := 4096.0

var game: Node3D
var out_dir := ""
var route_s := ROUTE_S
var _segments: Array[Dictionary] = []
var _load_s := 0.0
var _load_start := ""
var _video_mb := 0.0
## One line for each frame above the hitch limit, with what the frame did.
var _slow: Array[String] = []
var _compiles := 0


func _ready() -> void:
	game = get_parent()
	game.input_override = PlayerInput.new()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bench="):
			out_dir = arg.trim_prefix("--bench=")
		elif arg.begins_with("--route="):
			route_s = maxf(1.0, float(arg.trim_prefix("--route=")))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_load_start = _first_line("/proc/loadavg")
	_run.call_deferred()


func _run() -> void:
	var sim: GameSim = game.sim
	var player: Player = game.player
	await _settle()
	# Time since the engine started, so this is "start to play".
	_load_s = Time.get_ticks_msec() / 1000.0
	print("bench: start to play %.1f s" % _load_s)
	print("bench: %s, %s" % [RenderingServer.get_video_adapter_name(), get_viewport().size])
	await _measure("crash site, turning", 0.6)
	_move_to(sim.planet.surface_point(
			sim.creature.pos.add(sim.creature.pos.tangent().scaled(70.0)).normalized(), 0.5), sim.creature.pos)
	var jump_start := Time.get_ticks_msec()
	await _settle()
	var area_s := (Time.get_ticks_msec() - jump_start) / 1000.0
	await _measure("near the Orrun, turning", 0.6)
	await _measure("walking forward", 0.0, Vector2(0, 1))
	_move_to(sim.start_position(), sim.ship_pos)
	await _settle()
	game.input_override.sprint = true
	await _measure("long run from the crash site", 0.05, Vector2(0, 1), route_s)
	game.input_override.sprint = false
	sim.submit(1, {"type": "debug_repair"})
	_move_to(sim.planet.surface_point(sim.ship_pos.normalized(), 0.5), sim.start_position())
	sim.players[1].pos = player.upos.copy()
	sim.submit(1, {"type": "board"})
	game.input_override.jump = true
	await _measure("flight from ground to space", 0.0, Vector2.ZERO, FLIGHT_S)
	_write_report(area_s)
	get_tree().quit()


func _move_to(pos: DVec3, face: DVec3) -> void:
	game.player.spawn(pos, face)
	game._rebase(game.player.upos.copy())


func _settle() -> void:
	for i in 100000:
		await get_tree().process_frame
		if i > 3 and game.planet_view.is_settled() and not game.is_loading():
			return


## Keeps hunger, thirst and damage from ending a long route.
func _keep_alive() -> void:
	var p: Dictionary = game.player.state()
	for stat in ["health", "stamina", "water", "food"]:
		p[stat] = float(game.sim.rules["max_" + stat])


func _measure(label: String, turn: float, move := Vector2.ZERO, seconds := MEASURE_S) -> void:
	game.input_override.move = move
	var view := get_viewport().get_viewport_rid()
	var times := PackedFloat64Array()
	var total := 0.0
	var last := Time.get_ticks_usec()
	var warm := 0.0
	var cpu_ms := 0.0
	var gpu_ms := 0.0
	var check_in := 1.0
	var from: DVec3 = game.player.upos.copy()
	var stuck := 0
	while total < seconds:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000000.0
		last = now
		var look := turn * dt
		_keep_alive()
		# A tree or a cliff can stop a runner. Turn away and continue.
		if move != Vector2.ZERO:
			check_in -= dt
			if check_in <= 0.0:
				if game.player.upos.distance_to(from) < 1.0:
					look += 1.3
					stuck += 1
				from = game.player.upos.copy()
				check_in = 1.0
		game.input_override.look = Vector2(look, 0)
		if warm < WARMUP_S:
			warm += dt
			_compiles = _pipeline_compiles()
			continue
		times.append(dt)
		total += dt
		var compiles := _pipeline_compiles()
		if dt * 1000.0 > BenchStats.HITCH_MS:
			_slow.append(_describe_slow(label, total, dt, view, compiles - _compiles))
		_compiles = compiles
		cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(view) \
				+ RenderingServer.get_frame_setup_time_cpu()
		gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(view)
		_video_mb = maxf(_video_mb,
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	var s := BenchStats.summarize(times)
	s.name = label
	s.render_cpu_ms = cpu_ms / times.size()
	s.render_gpu_ms = gpu_ms / times.size()
	s.draw_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	s.triangles = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	s.turns_when_stuck = stuck
	_segments.append(s)
	print("bench: %-28s average %.1f fps, 95th %.1f ms, worst %.1f ms, hitches %d" % [
		label, s.fps, s.p95_ms, s.worst_ms, s.hitches])


func _pipeline_compiles() -> int:
	var sum := 0
	for monitor in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
			Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW,
			Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		sum += int(Performance.get_monitor(monitor))
	return sum


func _describe_slow(label: String, at: float, dt: float, view: RID, compiles: int) -> String:
	var parts: Array[String] = []
	for key: String in FrameLog.last:
		parts.append("%s %.1f" % [key, FrameLog.last[key]])
	for key: String in FrameLog.pending():
		parts.append("next tick %s %.1f" % [key, FrameLog.pending()[key]])
	return "%.1f ms in \"%s\" at %.0f s: render CPU %.1f ms, GPU %.1f ms, new shader pipelines %d, %s" % [
		dt * 1000.0, label, at,
		RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.viewport_get_measured_render_time_gpu(view), compiles, ", ".join(parts)]


func _first_line(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_line().strip_edges() if file != null else "unknown"


## Highest resident memory of the game process, in MB.
func _peak_ram_mb() -> float:
	var file := FileAccess.open("/proc/self/status", FileAccess.READ)
	if file != null:
		for i in 200:
			var line := file.get_line()
			if line.begins_with("VmHWM:"):
				return float(line.split(":")[1]) / 1024.0
	return -1.0


func _power_profile() -> String:
	var out: Array = []
	if OS.execute("powerprofilesctl", ["get"], out) == 0 and not out.is_empty():
		return String(out[0]).strip_edges()
	return "unknown"


## "yes", "no" or "unknown": whether the computer runs on mains power.
func _mains_power() -> String:
	var root := "/sys/class/power_supply"
	for supply in DirAccess.get_directories_at(root):
		if _first_line(root.path_join(supply).path_join("type")) == "Mains":
			return "yes" if _first_line(root.path_join(supply).path_join("online")) == "1" else "no"
	return "unknown"


func _env(name: String) -> String:
	var value := OS.get_environment(name)
	return value if value != "" else "unknown"


func _conditions() -> Dictionary:
	var size: Vector2i = get_window().size
	return {
		"date": Time.get_datetime_string_from_system(true) + "Z",
		"commit": _env("BENCH_COMMIT"),
		"gpu": RenderingServer.get_video_adapter_name(),
		"cpu": OS.get_processor_name(),
		"ram_total_mb": int(OS.get_memory_info().physical / 1048576.0),
		"system": OS.get_distribution_name() + " " + OS.get_version(),
		"godot": Engine.get_version_info().string,
		"resolution": "%dx%d" % [size.x, size.y],
		"power_profile": _power_profile(),
		"mains_power": _mains_power(),
		"cpu_governor": _first_line("/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor"),
		"cpu_busy_before_percent": _env("BENCH_CPU_BUSY"),
		"ram_available_before_mb": _env("BENCH_RAM_AVAILABLE_MB"),
		"shader_cache_before": _env("BENCH_SHADER_CACHE"),
		"load_average_start": _load_start,
		"load_average_end": _first_line("/proc/loadavg"),
	}


func _verdict(ok: bool) -> String:
	return "met" if ok else "**not met**"


func _write_report(area_s: float) -> void:
	var c := _conditions()
	var ram := _peak_ram_mb()
	var hitches := 0
	var worst_p95 := 0.0
	var worst_ms := 0.0
	for s in _segments:
		hitches += s.hitches
		worst_p95 = maxf(worst_p95, s.p95_ms)
		worst_ms = maxf(worst_ms, s.worst_ms)
	var lines: Array[String] = ["# Performance report %s" % c.date, ""]
	if "llvmpipe" in String(c.gpu) or c.resolution != "1920x1080":
		lines.append_array(["**Note: this run does not describe the target PC** (%s at %s)."
				% [c.gpu, c.resolution], ""])
	var seconds := 0.0
	for s in _segments:
		seconds += s.seconds
	lines.append_array(["## Targets", "", "| Measure | Target | Result | State |", "|---|---|---|---|",
		"| 95th percentile frame, slowest scene | %.1f ms or less | %.1f ms | %s |"
				% [TARGET_P95_MS, worst_p95, _verdict(worst_p95 <= TARGET_P95_MS)],
		"| Start to play | %.0f s or less | %.1f s | %s |"
				% [TARGET_LOAD_S, _load_s, _verdict(_load_s <= TARGET_LOAD_S)],
		"| Frames above %.0f ms | 0 | %d (longest frame %.1f ms) | %s |"
				% [BenchStats.HITCH_MS, hitches, worst_ms, _verdict(hitches == 0)],
		"| Peak game memory | %.0f MB or less | %.0f MB | %s |"
				% [TARGET_RAM_MB, ram, _verdict(ram > 0.0 and ram <= TARGET_RAM_MB)],
		"",
		"The run measured %.0f s of play. The hitch target in the plan is for a 10 minute route." % seconds,
		"", "## Scenes", "",
		"| Scene | Seconds | Average fps | Median ms | 95th ms | 99th ms | Worst ms | Hitches | Render CPU ms | GPU ms | Draw calls | Triangles |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"])
	for s in _segments:
		lines.append("| %s | %.0f | %.1f | %.1f | %.1f | %.1f | %.1f | %d | %.1f | %.1f | %d | %d |" % [
			s.name, s.seconds, s.fps, s.median_ms, s.p95_ms, s.p99_ms, s.worst_ms, s.hitches,
			s.render_cpu_ms, s.render_gpu_ms, s.draw_calls, s.triangles])
	lines.append_array(["", "- Peak video memory: %.0f MB." % _video_mb,
		"- A jump to a new area takes %.1f s to build." % area_s,
		"", "## Slow frames", ""])
	lines.append_array(_slow.map(func(s: String) -> String: return "- " + s) if not _slow.is_empty() else ["None."])
	lines.append_array(["", "## Conditions", "", "| Item | Value |", "|---|---|"])
	for key: String in c:
		lines.append("| %s | %s |" % [key.replace("_", " "), c[key]])
	lines.append("")
	if out_dir == "":
		print("\n".join(lines))
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	_save("report.md", "\n".join(lines))
	_save("report.json", JSON.stringify({"conditions": c, "load_s": _load_s, "area_load_s": area_s,
			"peak_ram_mb": ram, "peak_video_mb": _video_mb, "scenes": _segments, "slow_frames": _slow}, "  ") + "\n")
	print("bench: report in %s" % out_dir.path_join("report.md"))


func _save(file_name: String, text: String) -> void:
	var file := FileAccess.open(out_dir.path_join(file_name), FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s: %s" % [file_name, error_string(FileAccess.get_open_error())])
		return
	file.store_string(text)
