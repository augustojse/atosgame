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


func test_the_camera_stops_in_front_of_a_trunk() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 | PlanetView.TRUNK_LAYER
	var shape := CylinderShape3D.new()
	shape.radius = 1.0
	shape.height = 20.0
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.position = Vector3(500, 0, 4)
	tree.root.add_child(body)
	for i in 2:
		await tree.physics_frame
	var space := body.get_world_3d().direct_space_state
	var target := Vector3(500, 1.6, 0)
	var near := Player.before_trunk(space, target, Vector3(500, 1.6, 6))
	check(near.z > 1.0 and near.z < 3.0, "the camera is in front of the trunk, z = %f" % near.z)
	var clear := Vector3(505, 1.6, 6)
	check_eq(Player.before_trunk(space, Vector3(505, 1.6, 0), clear), clear, "no trunk, no change")
	body.queue_free()
	await frames(1)
