extends TestCase
## Snap building: the grid, the support rule, the cost and the save.


func _rich_sim() -> GameSim:
	var sim := GameSim.create()
	var p := sim.add_player(1)
	p.inventory = {"reedwood": 999, "stone": 999, "ferrite_plate": 999, "ferrite": 999,
			"glowsap": 999, "fiber": 999}
	return sim


func _spot(sim: GameSim, kind: String, turn: int, level: int = 0) -> Dictionary:
	var p: Dictionary = sim.players[1]
	var up: Vector3 = p.pos.normalized().to_v3()
	var side: Vector3 = p.pos.tangent().to_v3()
	return sim.building.aim(kind, p.pos, (side - up * side.dot(up)).normalized(), level, turn)


func _place(sim: GameSim, kind: String, turn: int = 0, level: int = 0) -> bool:
	return sim.submit(1, {"type": "place", "kind": kind, "spot": _spot(sim, kind, turn, level)})


func test_there_are_thirty_pieces_and_each_has_a_shape() -> void:
	var sim := GameSim.create()
	var data := sim.building.data
	check_eq(data.pieces.size(), 30, "pieces")
	for kind: String in data.pieces:
		var piece: Dictionary = data.pieces[kind]
		check(data.shapes.has(piece.shape), "%s has a shape" % kind)
		for item: String in piece.cost:
			check(int(piece.cost[item]) > 0, "%s costs %s" % [kind, item])


func test_a_floor_walls_and_a_roof_make_a_hut() -> void:
	var sim := _rich_sim()
	check(_place(sim, "wood_floor"), "floor on the ground")
	check(not _place(sim, "wood_floor"), "the place is taken")
	check_eq(sim.building.bases.size(), 1, "one base")
	for turn in 4:
		check(_place(sim, "wood_wall" if turn > 0 else "wood_doorway", turn), "wall %d" % turn)
	check(_place(sim, "wood_roof", 0), "a roof on the walls")
	check(sim.building.count() >= 6, "%d pieces" % sim.building.count())
	check_eq(sim.players[1].inventory.reedwood, 999 - 2 - 4 * 2 - 2, "the wood is paid")


func test_a_wall_is_the_same_edge_from_both_cells() -> void:
	var b := GameSim.create().building
	check(b.local_transform(Vector4i(1, 0, 0, Building.WALL_WEST), 3).origin.is_equal_approx(
			Vector3(1, 0, 0)), "the west edge of cell 1 is at 1 m")


func test_a_piece_in_the_air_is_refused_and_support_holds() -> void:
	var sim := _rich_sim()
	check(_place(sim, "wood_floor"), "floor")
	check(not _place(sim, "wood_floor", 0, 3), "nothing holds a floor 6 m up")
	check(_place(sim, "wood_pillar"), "pillar")
	check(_place(sim, "wood_pillar", 0, 1), "a pillar on the pillar")
	var low: Variant = sim.building.piece_at(_spot(sim, "wood_pillar", 0))
	check(sim.building.can_remove(0, low), "the floor cell still holds it")


func test_removing_gives_the_materials_back() -> void:
	var sim := _rich_sim()
	_place(sim, "stone_floor")
	var stone: int = sim.players[1].inventory.stone
	sim.players[1].inventory.stone = 10
	check(sim.submit(1, {"type": "unplace", "spot": _spot(sim, "stone_floor", 0)}), "removed")
	check_eq(sim.players[1].inventory.stone, 12, "refund")
	check_eq(sim.building.bases.size(), 0, "an empty base goes away")


func test_a_far_or_unpaid_piece_is_refused() -> void:
	var sim := _rich_sim()
	var spot := _spot(sim, "wood_floor", 0)
	sim.players[1].pos = sim.players[1].pos.add(sim.players[1].pos.tangent().scaled(30.0))
	check(not sim.submit(1, {"type": "place", "kind": "wood_floor", "spot": spot}), "too far")
	sim = _rich_sim()
	sim.players[1].inventory = {}
	check(not _place(sim, "wood_floor"), "no materials")
	check(not sim.submit(1, {"type": "place", "kind": "nothing", "spot": {}}), "nonsense")


func test_500_pieces_survive_a_save_and_stay_small() -> void:
	var sim := _rich_sim()
	_place(sim, "wood_floor")
	var base: Dictionary = sim.building.bases[0]
	for i in 499:
		base.pieces[Vector4i(i % 10 + 1, i / 100, i / 10 % 10, Building.FLOOR)] = ["metal_floor", 0]
	sim.building.revision += 1
	var bytes := var_to_bytes(sim.building.snapshot()).size()
	check(bytes < 16000, "%d bytes for 500 pieces" % bytes)
	var path := "user://test_building_save.dat"
	check_eq(SaveGame.write(sim, {}, path), OK, "save")
	var later := GameSim.create()
	SaveGame.apply(later, SaveGame.read(later, path))
	DirAccess.remove_absolute(path)
	check_eq(later.building.count(), 500, "every piece is back")
	check_eq(later.building.snapshot(), sim.building.snapshot(), "in the same place")


func test_the_view_makes_pieces_solid() -> void:
	var sim := _rich_sim()
	_place(sim, "wood_floor")
	_place(sim, "wood_wall")
	var view := BuildingView.new()
	view.building = sim.building
	tree.root.add_child(view)
	view.update(sim.start_position())
	check_eq(view.find_children("*", "CollisionShape3D", true, false).size(), 2, "a floor and a wall")
	view.show_ghost("wood_roof", _spot(sim, "wood_roof", 0), true, sim.start_position())
	sim.players[1].inventory.reedwood = 10
	sim.submit(1, {"type": "unplace", "spot": _spot(sim, "wood_wall", 0)})
	view.update(sim.start_position())
	check_eq(view.find_children("*", "CollisionShape3D", true, false).size(), 1, "built again")
	view.queue_free()
	await frames(1)


func test_placing_a_piece_builds_only_its_part_of_a_large_base() -> void:
	var sim := _rich_sim()
	_place(sim, "wood_floor")
	var pieces: Dictionary = sim.building.bases[0].pieces
	for i in 500:
		pieces[Vector4i(i % 25 + 1, 0, i / 25, Building.FLOOR)] = ["metal_floor", 0]
	sim.building.revision += 1
	var view := BuildingView.new()
	view.building = sim.building
	tree.root.add_child(view)
	view.update(sim.start_position())
	var before := view.find_children("*", "MeshInstance3D", true, false)
	pieces[Vector4i(1, 1, 1, Building.BLOCK)] = ["crate", 0]
	sim.building.revision += 1
	view.update(sim.start_position())
	var after := view.find_children("*", "MeshInstance3D", true, false)
	var kept := after.filter(func(n: Node) -> bool: return before.has(n)).size()
	check(before.size() > 20 and kept == before.size() - 1,
			"kept %d of %d meshes" % [kept, before.size()])
	sim.building.bases.clear()
	sim.building.revision += 1
	view.update(sim.start_position())
	check_eq(view.find_children("*", "CollisionShape3D", true, false).size(), 0, "all gone")
	view.queue_free()
	await frames(1)
