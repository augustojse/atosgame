extends SceneTree
# Terrain chunk build: GDScript against a C++ GDExtension, one thread and all threads.
const N := 65
const R := 4000.0
const AMP := 120.0
const CHUNKS := 96

var noise := FastNoiseLite.new()
var cpp: Object

func build_gd(u0: float, v0: float, size: float) -> Array:
	var verts := PackedVector3Array(); verts.resize(N * N)
	var normals := PackedVector3Array(); normals.resize(N * N)
	var idx := PackedInt32Array(); idx.resize((N - 1) * (N - 1) * 6)
	for y in N:
		for x in N:
			var d := Vector3(u0 + size * x / (N - 1), v0 + size * y / (N - 1), 1.0).normalized()
			var h := noise.get_noise_3dv(d * R) * AMP
			verts[y * N + x] = d * (R + h)
	for y in N:
		for x in N:
			var dx := verts[y * N + mini(x + 1, N - 1)] - verts[y * N + maxi(x - 1, 0)]
			var dy := verts[mini(y + 1, N - 1) * N + x] - verts[maxi(y - 1, 0) * N + x]
			normals[y * N + x] = dx.cross(dy).normalized()
	var k := 0
	for y in N - 1:
		for x in N - 1:
			var a := y * N + x
			var c := a + N
			idx[k] = a; idx[k + 1] = a + 1; idx[k + 2] = c
			idx[k + 3] = a + 1; idx[k + 4] = c + 1; idx[k + 5] = c
			k += 6
	var out := []; out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts; out[Mesh.ARRAY_NORMAL] = normals; out[Mesh.ARRAY_INDEX] = idx
	return out

func one(i: int, native: bool) -> Array:
	var u := -1.0 + (i % 8) * 0.25
	var v := -1.0 + (i / 8 % 8) * 0.25
	if native:
		return cpp.build(noise, u, v, 0.25, N, R, AMP)
	return build_gd(u, v, 0.25)

func _initialize() -> void:
	noise.seed = 42
	noise.frequency = 0.002
	noise.fractal_octaves = 6
	cpp = ClassDB.instantiate("ChunkBuilder")
	print("cpu=", OS.get_processor_name(), " threads=", OS.get_processor_count(), " debug=", OS.is_debug_build())
	var a: Array = one(5, false); var b: Array = one(5, true)
	var diff := 0.0
	for i in N * N:
		diff = maxf(diff, a[Mesh.ARRAY_VERTEX][i].distance_to(b[Mesh.ARRAY_VERTEX][i]))
	print("max_vertex_difference_m=", diff)
	for native in [false, true]:
		var label := "cpp" if native else "gdscript"
		var t := Time.get_ticks_usec()
		for i in CHUNKS:
			one(i, native)
		var serial := (Time.get_ticks_usec() - t) / 1000.0
		t = Time.get_ticks_usec()
		var g := WorkerThreadPool.add_group_task(func(i): one(i, native), CHUNKS, -1, true)
		WorkerThreadPool.wait_for_group_task_completion(g)
		var par := (Time.get_ticks_usec() - t) / 1000.0
		print("%s ms_per_chunk_1thread=%.3f chunks_per_s_1thread=%.0f chunks_per_s_pool=%.0f" % [label, serial / CHUNKS, CHUNKS * 1000.0 / serial, CHUNKS * 1000.0 / par])
	var t2 := Time.get_ticks_usec()
	for i in CHUNKS:
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	print("mesh_upload_ms_per_chunk_headless=%.3f" % [(Time.get_ticks_usec() - t2) / 1000.0 / CHUNKS])
	quit()
