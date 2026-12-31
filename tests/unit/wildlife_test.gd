extends TestCase


func test_each_region_gets_its_own_kind_from_the_seed() -> void:
	var a := GameSim.create()
	var b := GameSim.create()
	check_eq(a.wildlife.species.size(), a.regions.centres.size(), "one for each region")
	var names := {}
	var plans := {}
	for i in a.wildlife.species.size():
		var s: Dictionary = a.wildlife.species[i]
		check_eq(b.wildlife.species[i].name, s.name, "same each time")
		names[s.name] = true
		plans[s.plan] = true
		check(a.study.data.species.has("wild%d" % i), "in the journal")
	check_eq(names.size(), a.wildlife.species.size(), "no two names are the same")
	check_eq(plans.size(), a.wildlife.data.plans.size(), "every body plan is used")


func test_a_herd_lives_near_a_player_and_can_be_scanned() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	for i in 40:
		sim.tick(0.5)
		if not sim.wildlife.herd.is_empty():
			break
	check(not sim.wildlife.herd.is_empty(), "a herd came")
	if sim.wildlife.herd.is_empty():
		return
	var species := "wild%d" % sim.wildlife.kind
	p.pos = sim.wildlife.herd[0].pos.copy()
	check(sim.submit(1, {"type": "scan", "species": species}), "scanned")
	var other := "wild%d" % ((sim.wildlife.kind + 1) % sim.wildlife.species.size())
	check(not sim.submit(1, {"type": "scan", "species": other}), "not a kind that is not here")
	var joined := GameSim.create()
	joined.add_player(1)
	joined.load_state(sim.save_state())
	check_eq(joined.wildlife.kind, sim.wildlife.kind, "saved")
	check_eq(joined.wildlife.herd.size(), sim.wildlife.herd.size(), "with the herd")


func test_every_body_plan_makes_a_small_model() -> void:
	var sim := GameSim.create()
	for s: Dictionary in sim.wildlife.species:
		var node := WildView.make(s)
		var triangles := 0
		var stack: Array[Node] = [node]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			if n is MeshInstance3D:
				var verts: PackedVector3Array = n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				triangles += verts.size() / 3
		check(triangles > 100 and triangles < 2500, "%s: %d triangles" % [s.plan, triangles])
		node.free()


func test_a_young_one_of_a_friendly_kind_searches_for_ore() -> void:
	var sim := GameSim.create()
	var p: Dictionary = sim.add_player(1)
	for i in 40:
		sim.tick(0.5)
		if not sim.wildlife.herd.is_empty():
			break
	check(not sim.wildlife.herd.is_empty(), "a herd came")
	if sim.wildlife.herd.is_empty():
		return
	p.pos = sim.wildlife.herd[0].pos.copy()
	check(not sim.submit(1, {"type": "adopt"}), "not before it is a friend")
	Study.entry(p, "wild%d" % sim.wildlife.kind).friend = true
	check(sim.submit(1, {"type": "adopt"}), "it comes")
	check_eq(int(p.companion), sim.wildlife.kind, "with the player")
	check(not sim.submit(1, {"type": "seek", "kind": "gold"}), "only known kinds")
	check(sim.submit(1, {"type": "seek", "kind": "bulbfruit"}), "food")
	var finder := Finder.new(sim.planet)
	var at: Variant = null
	for i in 20:
		at = finder.nearest(p.pos, "bulbfruit", sim.is_harvested)
	check(at != null and p.pos.distance_to(at) <= Finder.RANGE_M, "found near")
	var loaded := GameSim.create()
	loaded.add_player(1)
	loaded.load_state(sim.save_state())
	check_eq(int(loaded.players[1].companion), int(p.companion), "saved")
	check(sim.submit(1, {"type": "release"}), "sent home")
	check_eq(int(p.companion), -1, "gone")
