extends TestCase
## The note in the log about slow frames.


func test_only_frames_that_stay_slow_are_written_down() -> void:
	var watch := SlowWatch.new()
	for i in 600:
		check(not watch.update(1.0 / 60.0), "fast frames")
	check(not watch.update(5.0), "one long frame")
	var lines := 0
	for i in 200:
		lines += 1 if watch.update(0.08) else 0
	check_eq(lines, 2, "after 3 s and again 10 s later")
