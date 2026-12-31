extends TestCase
## Tall things on the Orrun must not hide the rider from the camera.


func test_tall_things_between_the_camera_and_a_rider_are_hidden() -> void:
	var sim := GameSim.create()
	var view := CreatureView.new()
	view.setup(sim)
	tree.root.add_child(view)
	await frames(1)
	view.update(0.1, sim.creature.pos, sim.creature.pos)
	var body: Transform3D = view._body.global_transform
	var deck := func(x: float, z: float, lift: float) -> Vector3:
		return body * Vector3(x, sim.creature.deck_height(x, z) + lift, z)
	# The plate at z = 18 stands between a rider at 16 and a camera at 26.
	view.clear_view(deck.call(0.0, 26.0, 3.0), [deck.call(0.0, 16.0, 1.0)])
	var plate: Node3D = view._plates[6]
	check(not plate.visible, "the plate in the way is hidden")
	check(view._plates[0].visible, "a plate far away stays")
	view.clear_view(deck.call(0.0, 26.0, 3.0), [])
	check(plate.visible, "it comes back")
	view.queue_free()
	await frames(1)
