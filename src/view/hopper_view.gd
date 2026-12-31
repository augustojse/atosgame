class_name HopperView
extends Node3D
## Draws the ridgehopper herd: hops, grazing and sleep.

var sim: GameSim
var _nodes: Array[Node3D] = []
var _last: Array[Vector3] = []
var _face: Array[Vector3] = []
var _time := 0.0

## How high the back of an animal is above its feet, for a rider.
const SEAT_M := 0.55


func update(dt: float, origin: DVec3) -> void:
	_time += dt
	var herd: Array = sim.hoppers.herd
	while _nodes.size() < herd.size():
		var node_new := make()
		add_child(node_new)
		_nodes.append(node_new)
		_last.append(Vector3.ZERO)
		_face.append(Vector3.ZERO)
	while _nodes.size() > herd.size():
		_nodes.pop_back().free()
		_last.pop_back()
		_face.pop_back()
	for i in herd.size():
		var pos: DVec3 = herd[i].pos
		var up := pos.normalized().to_v3()
		var at := pos.to_v3()
		var moved := at - _last[i]
		moved -= up * moved.dot(up)
		if moved.length() > 0.005:
			_face[i] = moved.normalized()
		if _face[i] == Vector3.ZERO:
			_face[i] = pos.tangent().to_v3()
		_last[i] = at
		var moving: bool = herd[i].goal != null
		var hop := absf(sin(_time * (10.0 if herd[i].flee > 0.0 else 7.0) + i)) if moving else 0.0
		var forward := (_face[i] - up * _face[i].dot(up)).normalized()
		var node := _nodes[i]
		node.transform = Transform3D(Basis(forward.cross(up), up, -forward).orthonormalized(),
				pos.sub(origin).to_v3() + up * hop * 0.55)
		var asleep := not moving and sim.is_night_at(pos)
		var body: Node3D = node.get_child(0)
		body.position.y = -0.45 if asleep else 0.0
		body.rotation.x = hop * 0.25
		# The head goes down to graze and comes up to look.
		var head: Node3D = body.get_child(1)
		var graze := 0.0 if moving else clampf(sin(_time * 0.7 + i * 2.1) * 2.0, 0.0, 1.0)
		head.rotation.x = -1.2 * (1.0 if asleep else graze)


## The height of a hop above the ground, for an animal that moves.
static func hop_height(time: float, moving: bool) -> float:
	return absf(sin(time * 9.0)) * 0.3 if moving else 0.0


static func make() -> Node3D:
	var material := LowPoly.material(2.0)
	var node := Node3D.new()
	var body := Node3D.new()
	node.add_child(body)
	var coat := Color(0.55, 0.40, 0.22)
	var trunk := LowPoly.new()
	trunk.blob(Vector3(0, 0.95, 0.15), Vector3(0.48, 0.45, 0.75), coat, 8, 5)
	trunk.blob(Vector3(0, 1.05, 0.85), Vector3(0.18, 0.18, 0.22), coat.lightened(0.35), 6, 3)
	for side: float in [-1.0, 1.0]:
		# Long back legs to hop with, short front legs.
		trunk.tube(Vector3(side * 0.35, 0.85, 0.45), Vector3(side * 0.45, 0.45, 0.8), 0.17, 0.1, 5, coat)
		trunk.tube(Vector3(side * 0.45, 0.45, 0.8), Vector3(side * 0.42, 0.0, 0.4), 0.09, 0.05, 5, coat.darkened(0.3))
		trunk.tube(Vector3(side * 0.22, 0.75, -0.35), Vector3(side * 0.24, 0.0, -0.45), 0.09, 0.04, 5, coat.darkened(0.3))
	trunk.instance(material, body)
	var head := Node3D.new()
	head.position = Vector3(0, 1.2, -0.4)
	body.add_child(head)
	var m := LowPoly.new()
	m.tube(Vector3.ZERO, Vector3(0, 0.45, -0.3), 0.17, 0.12, 6, coat)
	m.blob(Vector3(0, 0.55, -0.45), Vector3(0.18, 0.17, 0.3), coat.lightened(0.15), 7, 4)
	for side: float in [-1.0, 1.0]:
		m.tube(Vector3(side * 0.1, 0.68, -0.35), Vector3(side * 0.34, 1.15, -0.2), 0.06, 0.01, 4,
				Color(0.95, 0.75, 0.35))
		m.blob(Vector3(side * 0.15, 0.6, -0.55), Vector3(0.045, 0.045, 0.045), Color(0.1, 0.05, 0.1), 5, 3)
	m.instance(material, head)
	return node
