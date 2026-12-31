extends SceneTree
# Frame time of low-poly scatter with shadows at 1920x1080. Cases: MultiMesh cells and single nodes.
var root3d: Node3D
var cases := [["multimesh", 10000], ["multimesh", 50000], ["multimesh", 100000], ["multimesh", 250000],
	["multimesh_lod", 100000], ["multimesh_lod", 250000], ["multimesh_lod", 500000],
	["nodes", 1000], ["nodes", 5000], ["nodes", 10000], ["nodes", 20000]]

func tree_mesh(sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in [[0.3, 0.2, 0.0, 2.0], [1.8, 0.0, 1.5, 4.0], [1.4, 0.0, 3.0, 5.5]]:
		for i in sides:
			var a := TAU * i / sides
			var b := TAU * (i + 1) / sides
			var p0 := Vector3(cos(a) * part[0], part[2], sin(a) * part[0])
			var p1 := Vector3(cos(b) * part[0], part[2], sin(b) * part[0])
			var q0 := Vector3(cos(a) * part[1], part[3], sin(a) * part[1])
			var q1 := Vector3(cos(b) * part[1], part[3], sin(b) * part[1])
			for p in [p0, p1, q0, p1, q1, q0]:
				st.add_vertex(p)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.6, 0.3)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()

func build(kind: String, count: int) -> void:
	root3d = Node3D.new()
	root.add_child(root3d)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var high := tree_mesh(12)  # 72 triangles
	var low := tree_mesh(3)    # 18 triangles
	var side := sqrt(count) * 4.0  # constant density, one tree per 16 m2
	if kind == "nodes":
		for i in count:
			var mi := MeshInstance3D.new()
			mi.mesh = high
			mi.position = Vector3(rng.randf_range(-side / 2, side / 2), 0, rng.randf_range(-side / 2, side / 2))
			root3d.add_child(mi)
	else:
		var cells := maxi(1, int(side / 64.0))
		var size := side / cells
		var per := count / (cells * cells)
		for cx in cells:
			for cz in cells:
				var centre := Vector3(-side / 2 + (cx + 0.5) * size, 0, -side / 2 + (cz + 0.5) * size)
				var xf: Array[Transform3D] = []
				for i in per:
					xf.append(Transform3D(Basis(), Vector3(rng.randf_range(-size / 2, size / 2), 0, rng.randf_range(-size / 2, size / 2))))
				for level in ([[high, 0.0, 150.0], [low, 150.0, 900.0]] if kind == "multimesh_lod" else [[high, 0.0, 0.0]]):
					var mm := MultiMesh.new()
					mm.transform_format = MultiMesh.TRANSFORM_3D
					mm.mesh = level[0]
					mm.instance_count = per
					for i in per:
						mm.set_instance_transform(i, xf[i])
					var node := MultiMeshInstance3D.new()
					node.multimesh = mm
					node.position = centre
					node.visibility_range_begin = level[1]
					node.visibility_range_end = level[2]
					if level[1] > 0.0:
						node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					root3d.add_child(node)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(side, side)
	ground.mesh = plane
	root3d.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	sun.rotation_degrees = Vector3(-45, 30, 0)
	root3d.add_child(sun)
	var cam := Camera3D.new()
	cam.far = 2000.0
	cam.position = Vector3(0, 25, 0)
	cam.rotation_degrees = Vector3(-10, 0, 0)
	root3d.add_child(cam)

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	run()

func run() -> void:
	await process_frame
	print("gpu=", RenderingServer.get_video_adapter_name(), " api=", RenderingServer.get_video_adapter_api_version(), " size=", DisplayServer.window_get_size())
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for c in cases:
		build(c[0], c[1])
		for i in 40:
			await process_frame
		var frames := 120
		var gpu := 0.0
		var cpu := 0.0
		var t := Time.get_ticks_usec()
		for i in frames:
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		var ms := (Time.get_ticks_usec() - t) / 1000.0 / frames
		print("%s count=%d frame_ms=%.2f fps=%.0f gpu_ms=%.2f cpu_render_ms=%.2f draws=%d tris=%d" % [c[0], c[1], ms, 1000.0 / ms, gpu / frames, cpu / frames,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if c[1] == 100000 and c[0] == "multimesh_lod":
			root.get_texture().get_image().save_png("user://shot.png")
			print("shot=", ProjectSettings.globalize_path("user://shot.png"))
		root3d.queue_free()
		await process_frame
	quit()
