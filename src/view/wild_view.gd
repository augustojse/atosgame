class_name WildView
extends Node3D
## Draws the herd of generated animals. The body comes from the kind of the
## region: plan, size and colors.

var sim: GameSim
## Universe position of what the local companion found, or null. A light shows it.
var found: Variant = null
## player id -> [node, universe position, kind]
var _pets := {}
var _mark: MeshInstance3D
var _kind := -1
var _nodes: Array[Node3D] = []
var _face: Array[Vector3] = []
var _last: Array[Vector3] = []
var _time := 0.0


func update(dt: float, origin: DVec3) -> void:
	_time += dt
	_update_pets(dt, origin)
	_update_mark(origin)
	var wild := sim.wildlife
	if wild.kind != _kind:
		_kind = wild.kind
		_clear()
	var count := wild.herd.size() if _kind >= 0 else 0
	while _nodes.size() > count:
		_nodes.pop_back().free()
		_face.pop_back()
		_last.pop_back()
	while _nodes.size() < count:
		var made := make(wild.species[_kind])
		add_child(made)
		_nodes.append(made)
		_face.append(Vector3.ZERO)
		_last.append(Vector3.ZERO)
	for i in count:
		var h: Dictionary = wild.herd[i]
		var pos: DVec3 = h.pos
		var up := pos.normalized().to_v3()
		var at := pos.to_v3()
		var moved := at - _last[i]
		moved -= up * moved.dot(up)
		if moved.length() > 0.005:
			_face[i] = moved.normalized()
		if _face[i] == Vector3.ZERO:
			_face[i] = pos.tangent().to_v3().rotated(up, i * 1.7)
		_last[i] = at
		var moving: bool = h.goal != null
		var plan: String = wild.species[_kind].plan
		var lift := 0.0
		if plan == "floater":
			lift = 1.2 + sin(_time * 1.3 + i * 2.0) * 0.25
		elif moving:
			lift = absf(sin(_time * 8.0 + i)) * 0.08
		var forward := (_face[i] - up * _face[i].dot(up)).normalized()
		var node := _nodes[i]
		node.transform = Transform3D(Basis(forward.cross(up), up, -forward).orthonormalized(),
				pos.sub(origin).to_v3() + up * lift)
		# Legs swing while the animal walks.
		var legs: Node3D = node.get_child(0).get_child(1)
		for l in legs.get_child_count():
			var leg: Node3D = legs.get_child(l)
			leg.rotation.x = sin(_time * 8.0 + i + (PI if l % 2 == (l / 2) % 2 else 0.0)) * 0.45 \
					if moving and plan != "floater" else 0.0


## Each companion walks a little behind and beside its player.
func _update_pets(dt: float, origin: DVec3) -> void:
	for id in _pets.keys():
		if not sim.players.has(id) or int(sim.players[id].companion) != _pets[id][2] \
				or sim.players[id].in_ship:
			_pets[id][0].free()
			_pets.erase(id)
	for id in sim.players:
		var p: Dictionary = sim.players[id]
		var kind := int(p.companion)
		if kind < 0 or p.in_ship:
			continue
		var up: Vector3 = p.pos.normalized().to_v3()
		var face: Vector3 = p.face - up * p.face.dot(up)
		if face.length() < 0.1:
			face = p.pos.tangent().to_v3()
		face = face.normalized()
		var want: DVec3 = p.pos.add(DVec3.from_v3(face.cross(up) * 1.6 - face * 0.8))
		if not _pets.has(id):
			var young: Dictionary = sim.wildlife.species[kind].duplicate()
			young.size = 0.35
			var made := make(young)
			add_child(made)
			_pets[id] = [made, want.copy(), kind]
		var at: DVec3 = _pets[id][1]
		at = at.add(want.sub(at).scaled(1.0 - exp(-4.0 * dt)))
		# On the ground under it, or at the height of a player who swims or climbs.
		var height := maxf(sim.planet.height(at.normalized()), at.length() - sim.planet.radius - 1.0)
		at = at.normalized().scaled(sim.planet.radius + height)
		_pets[id][1] = at
		var lift := 1.0 + sin(_time * 1.5) * 0.15 if sim.wildlife.species[kind].plan == "floater" else 0.0
		var node: Node3D = _pets[id][0]
		var out: Vector3 = at.normalized().to_v3()
		var forward := (face - out * face.dot(out)).normalized()
		node.transform = Transform3D(Basis(forward.cross(out), out, -forward).orthonormalized(),
				at.sub(origin).to_v3() + out * lift)


func _update_mark(origin: DVec3) -> void:
	if _mark == null:
		var shape := LowPoly.new()
		shape.blob(Vector3.ZERO, Vector3(0.25, 0.4, 0.25), Color(1.0, 0.9, 0.3, 0.2), 4, 2)
		_mark = shape.instance(LowPoly.material(3.0), self)
	_mark.visible = found != null
	if found == null:
		return
	var at: DVec3 = found
	var up := at.normalized().to_v3()
	var side := at.tangent().to_v3()
	_mark.transform = Transform3D(Basis(up.cross(side), up, -side).orthonormalized().rotated(up, _time),
			at.sub(origin).to_v3() + up * (3.0 + sin(_time * 2.0) * 0.2))


func _clear() -> void:
	for node in _nodes:
		node.free()
	_nodes.clear()
	_face.clear()
	_last.clear()


## One animal. Its front is -Z. Child 0 holds the body (0) and the legs (1),
## scaled by the size of the kind.
static func make(species: Dictionary) -> Node3D:
	var material := LowPoly.material(1.8)
	var color: Color = species.color
	var accent: Color = species.accent
	accent.a = 0.6
	var dark := color.darkened(0.3)
	var root := Node3D.new()
	var frame := Node3D.new()
	frame.scale = Vector3.ONE * float(species.size)
	root.add_child(frame)
	var body := LowPoly.new()
	var hips: Array[Vector3] = []
	var thick := 0.11
	match String(species.plan):
		"strider":
			body.blob(Vector3(0, 1.6, 0.1), Vector3(0.38, 0.34, 0.62), color, 8, 5)
			body.tube(Vector3(0, 1.7, -0.35), Vector3(0, 2.6, -0.75), 0.14, 0.09, 6, color)
			body.blob(Vector3(0, 2.68, -0.85), Vector3(0.17, 0.15, 0.28), color.lightened(0.15), 7, 4)
			body.tube(Vector3(0, 2.75, -0.75), Vector3(0, 3.1, -0.55), 0.07, 0.01, 4, accent)
			hips = [Vector3(-0.25, 1.45, -0.25), Vector3(0.25, 1.45, -0.25),
					Vector3(-0.25, 1.45, 0.45), Vector3(0.25, 1.45, 0.45)]
			thick = 0.08
		"grazer":
			body.blob(Vector3(0, 0.75, 0.05), Vector3(0.6, 0.52, 0.72), color, 9, 6)
			body.blob(Vector3(0, 0.72, -0.78), Vector3(0.28, 0.26, 0.32), color.lightened(0.15), 8, 5)
			for side: float in [-1.0, 1.0]:
				body.tube(Vector3(side * 0.18, 0.9, -0.85), Vector3(side * 0.42, 1.25, -1.0), 0.08, 0.01, 4, accent)
			for i in 4:
				body.blob(Vector3(0, 1.26 - 0.05 * i, -0.25 + 0.24 * i), Vector3(0.09, 0.09, 0.09), accent, 5, 3)
			hips = [Vector3(-0.35, 0.45, -0.35), Vector3(0.35, 0.45, -0.35),
					Vector3(-0.35, 0.45, 0.45), Vector3(0.35, 0.45, 0.45)]
			thick = 0.14
		"crawler":
			for i in 5:
				var wide := 0.36 - 0.04 * absi(i - 2)
				body.blob(Vector3(0, 0.55, -0.7 + 0.36 * i), Vector3(wide, wide * 0.8, 0.26), color, 8, 4)
				body.tube(Vector3(0, 0.7, -0.7 + 0.36 * i), Vector3(0, 1.0, -0.6 + 0.36 * i), 0.1, 0.01, 4, accent)
			for side: float in [-1.0, 1.0]:
				body.tube(Vector3(side * 0.12, 0.65, -0.9), Vector3(side * 0.45, 1.05, -1.3), 0.03, 0.01, 4, dark)
			for z: float in [-0.45, 0.05, 0.55]:
				hips.append(Vector3(-0.3, 0.45, z))
				hips.append(Vector3(0.3, 0.45, z))
			thick = 0.07
		"floater":
			body.blob(Vector3(0, 1.3, 0), Vector3(0.6, 0.55, 0.6), color, 10, 6)
			body.blob(Vector3(0, 1.85, 0), Vector3(0.3, 0.2, 0.3), accent, 8, 4)
			body.blob(Vector3(0, 1.2, -0.55), Vector3(0.22, 0.2, 0.18), color.lightened(0.2), 7, 4)
			for i in 6:
				var a := TAU * i / 6.0
				var out := Vector3(cos(a), 0, sin(a))
				body.tube(out * 0.3 + Vector3(0, 0.9, 0), out * 0.55 + Vector3(0, 0.0, 0), 0.06, 0.01, 4, dark)
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * 0.13, 0.0, 0.0)
		match String(species.plan):
			"strider":
				eye += Vector3(0, 2.71, -0.99)
			"grazer":
				eye += Vector3(0, 0.82, -1.06)
			"crawler":
				eye += Vector3(0, 0.65, -0.94)
			"floater":
				eye += Vector3(0, 1.28, -0.72)
		body.blob(eye, Vector3(0.05, 0.05, 0.05), Color(0.06, 0.03, 0.08), 5, 3)
	body.instance(material, frame)
	var legs := Node3D.new()
	frame.add_child(legs)
	for hip in hips:
		var leg := LowPoly.new()
		var foot := Vector3(signf(hip.x) * 0.12, -hip.y, -0.05)
		leg.tube(Vector3.ZERO, foot * 0.5 + Vector3(signf(hip.x) * 0.08, 0, 0.08), thick, thick * 0.7, 5, color)
		leg.tube(foot * 0.5 + Vector3(signf(hip.x) * 0.08, 0, 0.08), foot, thick * 0.7, thick * 0.5, 5, dark)
		var node := leg.instance(material, legs)
		node.position = hip
	return root
