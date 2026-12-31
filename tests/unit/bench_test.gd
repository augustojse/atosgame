extends TestCase


func test_summary_of_steady_frames_with_one_hitch() -> void:
	var times := PackedFloat64Array()
	for i in 99:
		times.append(0.010)
	times.append(0.080)
	var s := BenchStats.summarize(times)
	check_eq(s.frames, 100, "frames")
	check_eq(s.hitches, 1, "one frame above 50 ms")
	check_near(s.median_ms, 10.0, 0.001, "median")
	check_near(s.p99_ms, 10.0, 0.001, "99th leaves out one frame in 100")
	check_near(s.worst_ms, 80.0, 0.001, "worst")
	check_near(s.fps, 100.0 / 1.07, 0.01, "average fps")


func test_percentile_uses_the_nearest_rank() -> void:
	var sorted := PackedFloat64Array()
	for i in 20:
		sorted.append(i + 1)
	check_eq(BenchStats.percentile(sorted, 0.95), 19.0, "95th of 20")
	check_eq(BenchStats.percentile(sorted, 0.0), 1.0, "lowest")
	check_eq(BenchStats.percentile(sorted, 1.0), 20.0, "highest")


func test_empty_run_has_no_frames() -> void:
	var s := BenchStats.summarize(PackedFloat64Array())
	check_eq(s.frames, 0, "frames")
	check_eq(s.fps, 0.0, "fps")
	check_eq(BenchStats.percentile(PackedFloat64Array(), 0.5), 0.0, "percentile")


func test_frame_of_exactly_50_ms_is_not_a_hitch() -> void:
	check_eq(BenchStats.summarize(PackedFloat64Array([0.05])).hitches, 0, "limit")


## The game loads these only with --bench or --shots, so no other check does.
func test_measuring_tools_compile() -> void:
	for path in ["res://tools/bench.gd", "res://tools/tour.gd"]:
		var script: GDScript = load(path)
		check(script != null and script.can_instantiate(), path + " compiles")
