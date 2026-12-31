extends TestCase
## Detail levels, view range and the finer models (design/art-guide.md).


func _triangles(mesh: ArrayMesh) -> int:
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return verts.size() / 3


func _ball(fine: bool, sides: int) -> int:
	var m := LowPoly.new()
	m.fine = fine
	m.blob(Vector3.ZERO, Vector3.ONE, Color.WHITE, sides, 3)
	return _triangles(m.mesh(null))


func test_round_forms_get_more_sides_and_beams_keep_their_shape() -> void:
	check_eq(_ball(true, 8), _ball(false, 10), "8 sides become 10")
	check_eq(_ball(true, 4), _ball(false, 4), "4 sides stay 4")


func test_far_giants_cost_much_less_than_near_ones() -> void:
	var near := FloraMeshes.build_all()
	var far := FloraMeshes.build_far()
	for kind: String in FloraMeshes.TRUNKS:
		check(far.has(kind), "%s has a far copy" % kind)
		check(_triangles(far[kind]) * 2 <= _triangles(near[kind]),
				"%s: far %d, near %d" % [kind, _triangles(far[kind]), _triangles(near[kind])])
		var tall: float = near[kind].get_aabb().end.y
		check(absf(far[kind].get_aabb().end.y - tall) < tall * 0.1, "%s keeps its height" % kind)


func test_giants_show_farther_from_higher_places() -> void:
	var ground := PlanetView.giant_range(4000.0, 2.0)
	var high := PlanetView.giant_range(4000.0, 600.0)
	check(ground >= 1700.0 and ground < 2000.0, "on the ground: %d m" % ground)
	check(high >= ground * 1.8, "at 600 m: %d m" % high)
	check_eq(PlanetView.giant_range(4000.0, 90000.0), PlanetView.GIANT_MAX_RANGE_M, "it has a limit")
