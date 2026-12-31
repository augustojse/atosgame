extends TestCase
## The ground must stay while the player stands still.


func test_the_ground_stays_when_the_view_does_not_move() -> void:
	var sim := GameSim.create()
	var view := PlanetView.new()
	view.setup(sim)
	tree.root.add_child(view)
	var at := sim.start_position()
	view.origin = at.copy()
	var end := Time.get_ticks_msec() + 120000
	view.update(at, at)
	while not view.is_settled() and Time.get_ticks_msec() < end:
		await tree.process_frame
		view.update(at, at)
	var shown := view.visible_chunks()
	check(shown > 0, "the ground is shown")
	# Longer than the time after which a chunk that is out of use is freed.
	for i in PlanetView.FORGET_FRAMES + 120:
		view.update(at, at)
	check_eq(view.visible_chunks(), shown, "the same ground is shown")
	view.queue_free()
	await frames(1)
