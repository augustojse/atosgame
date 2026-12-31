extends SceneTree
## The digging test, step G1 of production/rival-plan.md (ADR-0003). It puts one
## cave block and one dug block on the real planet, looks for cracks, measures
## digging and writes a report. Use `bash tools/dig_test.sh`.

const TOP := 2.0
const STEP := 1.0
## 2 m above the surface down to 24 m below it.
const LAYERS := 26
const DIGS := 20
const ORBIT_S := 30.0
## Spheres of the test hole: [east, north, height over the ground, radius].
const HOLE := [[0.0, 0.0, 0.0, 3.5], [1.5, 0.5, -2.5, 3.0], [3.0, 1.5, -4.5, 2.5]]
## A sloped way into the cave block, in the same form.
const ENTRANCE := [[-4.0, 0.0, 0.0, 2.5], [-2.0, 0.0, -2.0, 2.5], [0.0, 0.0, -4.0, 2.5],
		[2.0, 0.0, -6.0, 3.0]]
const KEY := Color(1.0, 0.0, 1.0)

var _game: Node3D
var _mesher: Object
var _camera := Camera3D.new()
var _cells := 0
var _blocks: Array[Dictionary] = []
var _out := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_run.call_deferred()


func _fail(text: String) -> void:
	printerr("dig test: " + text)
	quit(1)


func _run() -> void:
	if _out == "":
		return _fail("give --out=DIR")
	if GDExtensionManager.load_extension("res://native/atosvoxel.gdextension") \
			!= GDExtensionManager.LOAD_STATUS_OK:
		return _fail("cannot load the mesher. Run: bash tools/build_native.sh")
	_mesher = ClassDB.instantiate("VoxelMesher")
	DirAccess.make_dir_recursive_absolute(_out)
	_game = load("res://src/main.tscn").instantiate()
	_game.input_override = PlayerInput.new()
	root.add_child(_game)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _settle()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_game.hud.visible = false
	var sim: GameSim = _game.sim
	var view: PlanetView = _game.planet_view
	_cells = view.ground_cells()
	var home := sim.ship_pos.normalized()
	var east := home.tangent()
	var north := home.cross(east).normalized()
	var cave := DigField.block_at(home.add(east.scaled(35.0 / sim.planet.radius)).normalized(), _cells)
	var hole := DigField.block_at(home.add(north.scaled(35.0 / sim.planet.radius)).normalized(), _cells)
	if cave == hole:
		return _fail("the two test places are the same block")
	# Memory before any block exists.
	var rss_before := _rss_mb()
	var video_before := _video_mb()
	var noise := FastNoiseLite.new()
	noise.seed = sim.planet.seed_value + 40
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0 / 14.0
	_blocks = [
		{"key": cave, "noise": noise, "spheres": ENTRANCE},
		{"key": hole, "noise": null, "spheres": []},
	]
	for block in _blocks:
		sim.planet.dig_blocks[block.key] = true
	_drop_chunks()
	await _settle()
	for block in _blocks:
		block.layout = DigField.layout(sim.planet, block.key, _cells)
		block.node = MeshInstance3D.new()
		_game.add_child(block.node)
		_remesh(block)
	root.add_child(_camera)
	_camera.make_current()

	# Cracks: the sky is one loud color, and no pixel of it may show in a view
	# that looks straight down at the ground.
	var cracks := {}
	for block in _blocks:
		var name := "cave" if block.noise != null else "flat"
		cracks[name + " from above"] = await _crack_shot(block, name + "-top", 22.0, 0.01)
		cracks[name + " at a slant"] = await _crack_shot(block, name + "-slant", 16.0, 9.0)

	# The check must be able to fail: without the block there is a real gap.
	_blocks[1].node.visible = false
	var control := await _crack_shot(_blocks[1], "control", 22.0, 0.01)
	_blocks[1].node.visible = true

	# Digging: from the input to the drawn hole.
	var dig: Dictionary = _blocks[1]
	var dig_ms: Array[float] = []
	for i in DIGS:
		var sphere: Array = HOLE[i] if i < HOLE.size() \
				else [-3.0 + (i % 5) * 1.5, -3.0 + (i / 5) * 1.5, -1.0, 1.5]
		var start := Time.get_ticks_usec()
		dig.spheres = dig.spheres + [sphere]
		_remesh(dig)
		await process_frame
		await RenderingServer.frame_post_draw
		dig_ms.append((Time.get_ticks_usec() - start) / 1000.0)
	cracks["dug hole from above"] = await _crack_shot(dig, "dug-top", 14.0, 0.01)
	cracks["dug hole at a slant"] = await _crack_shot(dig, "dug-slant", 9.0, 7.0)
	cracks["cave entrance"] = await _crack_shot(_blocks[0], "cave-entrance", 9.0, 8.0)

	# Frame times: circle both blocks and dig once a second.
	var frames: Array[float] = []
	var began := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	var next_dig := 1.0
	while Time.get_ticks_msec() - began < ORBIT_S * 1000.0:
		var t := (Time.get_ticks_msec() - began) / 1000.0
		var block: Dictionary = _blocks[int(t / 7.5) % 2]
		_aim(block, 9.0, 16.0, t * 0.8)
		if t >= next_dig:
			next_dig += 1.0
			dig.spheres = dig.spheres + [[sin(t) * 4.0, cos(t) * 4.0, -1.5, 1.2]]
			_remesh(dig)
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000000.0)
		last = now
	_report(frames, dig_ms, cracks, control, _rss_mb() - rss_before, _video_mb() - video_before)
	quit()


func _settle() -> void:
	for i in 100000:
		await process_frame
		if i > 3 and _game.planet_view.is_settled() and not _game.is_loading():
			return


## The finest chunks were built before the blocks existed, so build them again.
func _drop_chunks() -> void:
	var view: PlanetView = _game.planet_view
	for n: Vector4i in view._chunks.keys():
		if n.y == view._max_level:
			view._chunks[n].node.queue_free()
			view._chunks.erase(n)
	view._dirty = true


func _remesh(block: Dictionary) -> void:
	var layout: Dictionary = block.layout
	var removes := PackedVector4Array()
	for s: Array in block.spheres:
		var at: Vector3 = _local(layout, s[0], s[1], s[2])
		removes.append(Vector4(at.x, at.y, at.z, s[3]))
	var cave := PackedFloat32Array([0.35, 0.0, 18.0]) if block.noise != null else PackedFloat32Array()
	var built: Array = _mesher.build(layout.points, layout.ups, layout.colors, layout.side, TOP,
			LAYERS, STEP, layout.center.to_v3(), removes, PackedVector4Array(), block.noise, cave)
	var mesh := ArrayMesh.new()
	if not (built[0] as PackedVector3Array).is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = built[0]
		arrays[Mesh.ARRAY_NORMAL] = built[1]
		arrays[Mesh.ARRAY_COLOR] = built[2]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, _game.planet_view._terrain_material)
	block.node.mesh = mesh
	block.node.position = layout.center.sub(_game.origin).to_v3()
	block.triangles = (built[0] as PackedVector3Array).size() / 3


## A point of a block, relative to its center: meters east, north and above the
## ground in the middle column.
func _local(layout: Dictionary, east: float, north: float, height: float) -> Vector3:
	var side: int = layout.side
	var mid := (side / 2) * side + side / 2
	var up: Vector3 = layout.ups[mid]
	var a: Vector3 = (layout.points[mid + 1] - layout.points[mid]).normalized()
	var b: Vector3 = up.cross(a).normalized()
	return layout.points[mid] + a * east + b * north + up * height


func _aim(block: Dictionary, away: float, height: float, turn: float) -> void:
	var layout: Dictionary = block.layout
	var from: Vector3 = block.node.position + _local(layout, cos(turn) * away, sin(turn) * away, height)
	var to: Vector3 = block.node.position + _local(layout, 0.0, 0.0, -1.0)
	var up: Vector3 = layout.ups[(layout.side / 2) * layout.side + layout.side / 2]
	if absf((to - from).normalized().dot(up)) > 0.99:
		up = (layout.points[1] - layout.points[0]).normalized()
	_camera.look_at_from_position(from, to, up)


## Saves a screenshot, and a second one with a magenta sky. Returns the number
## of magenta pixels, which show gaps in the ground.
func _crack_shot(block: Dictionary, name: String, height: float, away: float) -> int:
	_aim(block, away, height, 0.7)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	var loud := Environment.new()
	loud.background_mode = Environment.BG_COLOR
	loud.background_color = KEY
	loud.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	loud.ambient_light_color = Color.WHITE
	_camera.environment = loud
	# A narrow view keeps the horizon out of the picture.
	_camera.fov = 40.0
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var count := 0
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.r > 0.9 and c.g < 0.1 and c.b > 0.9:
				count += 1
	if count > 0:
		image.save_png(_out.path_join(name + "-gaps.png"))
	_camera.environment = null
	_camera.fov = 75.0
	return count


func _rss_mb() -> float:
	for line in FileAccess.get_file_as_string("/proc/self/status").split("\n"):
		if line.begins_with("VmRSS:"):
			return line.to_int() / 1024.0
	return OS.get_static_memory_usage() / 1048576.0


func _video_mb() -> float:
	return Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0


func _report(frames: Array[float], dig_ms: Array[float], cracks: Dictionary, control: int,
		rss: float,
		video: float) -> void:
	var sorted := PackedFloat64Array(frames)
	sorted.sort()
	var dig := PackedFloat64Array(dig_ms)
	dig.sort()
	var p95 := sorted[int(ceil(sorted.size() * 0.95)) - 1] * 1000.0
	var hitches := 0
	for f in sorted:
		hitches += 1 if f > 0.05 else 0
	var gaps := 0
	for c: int in cracks.values():
		gaps += c
	var rows := [
		["Gap pixels with one block hidden (the check works)", "more than 0", "%d" % control, control > 0],
		["Gap pixels in all views", "0", "%d" % gaps, gaps == 0],
		["Dig input to drawn hole, slowest of %d" % DIGS, "100 ms or less", "%.1f ms" % dig[dig.size() - 1], dig[dig.size() - 1] <= 100.0],
		["Frame time, 95th percentile", "16.7 ms or less", "%.1f ms" % p95, p95 <= 16.7],
		["Frames above 50 ms", "0", "%d" % hitches, hitches == 0],
		["Extra memory, game and video", "300 MB or less", "%.0f MB" % (rss + video), rss + video <= 300.0],
	]
	var text := "# Digging test G1\n\n- Computer: %s, %s\n- Window: %s\n- Frames measured: %d in %d s\n" % [
		OS.get_name(), RenderingServer.get_video_adapter_name(), root.size, frames.size(), int(ORBIT_S)]
	text += "\n| Measure | Limit | Result | State |\n|---|---|---|---|\n"
	for r: Array in rows:
		text += "| %s | %s | %s | %s |\n" % [r[0], r[1], r[2], "pass" if r[3] else "**fail**"]
	text += "\n- Dig time, median: %.1f ms\n- Gap pixels per view: %s\n" % [dig[dig.size() / 2], cracks]
	for block in _blocks:
		text += "- Triangles of the %s block: %d\n" % ["cave" if block.noise != null else "dug", block.triangles]
	var file := FileAccess.open(_out.path_join("report.md"), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print(text)
