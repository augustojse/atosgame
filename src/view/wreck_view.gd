class_name WreckView
extends Node3D
## Draws the wrecked cargo ship, its crates and the guard.

var sim: GameSim
## [node, universe position]
var _parts: Array = []
var _lids: Array[Node3D] = []
var _guard: Node3D
var _eye: OmniLight3D
var _shown: DVec3
var _time := 0.0


func setup(on: GameSim, origin: DVec3) -> void:
	sim = on
	var wreck := sim.wreck
	if wreck.centre == null:
		return
	var material := LowPoly.material(2.0)
	var hull := Color(0.42, 0.44, 0.50)
	var rust := Color(0.50, 0.30, 0.22)
	var body := LowPoly.new()
	body.tube(Vector3(-4.0, 0.6, 1.0), Vector3(1.5, 1.6, 0.0), 1.9, 2.2, 8, hull)
	body.tube(Vector3(2.6, 1.2, -0.4), Vector3(5.5, 0.2, -1.6), 1.7, 0.5, 8, rust)
	body.tube(Vector3(-1.0, 1.5, 1.5), Vector3(-2.5, 4.5, 4.5), 0.8, 0.1, 4, hull.darkened(0.2))
	body.tube(Vector3(0.5, 0.3, -2.0), Vector3(1.5, 0.2, -5.0), 0.6, 0.1, 4, rust)
	body.tube(Vector3(0, 3.5, 0), Vector3(0, 45.0, 0), 0.14, 0.03, 4, Color(1.0, 0.25, 0.2, 0.0))
	body.instance(material, _add(wreck.centre))
	for i in wreck.crates.size():
		var node := _add(wreck.crates[i])
		var box := LowPoly.new()
		box.tube(Vector3(0, 0.0, 0), Vector3(0, 0.7, 0), 0.65, 0.65, 4, rust.lightened(0.1))
		box.blob(Vector3(0, 0.4, -0.47), Vector3(0.09, 0.09, 0.05), Color(0.4, 0.9, 1.0, 0.0), 5, 3)
		box.instance(material, node)
		var lid := LowPoly.new()
		lid.tube(Vector3(0, 0.7, 0), Vector3(0, 0.95, 0), 0.72, 0.55, 4, hull)
		_lids.append(lid.instance(material, node))
	var guard := LowPoly.new()
	guard.blob(Vector3(0, 0, 0), Vector3(0.6, 0.55, 0.6), hull.darkened(0.3), 8, 5)
	guard.blob(Vector3(0, 0.05, -0.55), Vector3(0.18, 0.18, 0.1), Color(1.0, 0.2, 0.15, 0.0), 7, 4)
	for side: float in [-1.0, 1.0]:
		guard.tube(Vector3(side * 0.5, 0, 0), Vector3(side * 1.1, -0.35, -0.35), 0.14, 0.04, 5, rust)
		guard.tube(Vector3(side * 0.25, 0.4, 0), Vector3(side * 0.5, 0.95, 0.15), 0.05, 0.01, 4, rust)
	_guard = Node3D.new()
	add_child(_guard)
	guard.instance(material, _guard)
	_eye = OmniLight3D.new()
	_eye.light_color = Color(1.0, 0.3, 0.2)
	_eye.omni_range = 6.0
	_eye.position = Vector3(0, 0, -0.9)
	_guard.add_child(_eye)
	_shown = wreck.guard_pos.copy()
	update(0.0, origin, 1)


func _add(at: DVec3) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var up := at.normalized().to_v3()
	var forward := at.tangent().to_v3()
	node.basis = Basis(forward.cross(up), up, -forward).orthonormalized()
	_parts.append([node, at.copy()])
	return node


func update(dt: float, origin: DVec3, id: int) -> void:
	if sim == null or sim.wreck.centre == null:
		return
	_time += dt
	for part: Array in _parts:
		part[0].position = part[1].sub(origin).to_v3()
	for i in _lids.size():
		_lids[i].visible = not sim.players.has(id) or not sim.has_looted(sim.players[id], i)
	var awake := sim.wreck.awake(sim.clock)
	var goal := sim.wreck.guard_pos
	_shown = _shown.add(goal.sub(_shown).scaled(1.0 - exp(-12.0 * dt))) if dt > 0.0 else goal.copy()
	var up := _shown.normalized().to_v3()
	var forward := _shown.tangent().to_v3()
	if sim.players.has(id):
		var to: Vector3 = sim.players[id].pos.sub(_shown).to_v3()
		to -= up * to.dot(up)
		if to.length() > 0.5 and to.length() < float(sim.wreck.data.guard.sight_m):
			forward = to.normalized()
	forward = (forward - up * forward.dot(up)).normalized()
	var height := 1.4 + sin(_time * 2.0) * 0.12 if awake else 0.4
	_guard.transform = Transform3D(Basis(forward.cross(up), up, -forward).orthonormalized(),
			_shown.sub(origin).to_v3() + up * height)
	_eye.visible = awake
