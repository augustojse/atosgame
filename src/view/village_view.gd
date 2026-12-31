class_name VillageView
extends Node3D
## Draws the village: huts, a lamp post and the people.

var village: Village
## [node, universe position]
var _parts: Array = []


func setup(on: Village, origin: DVec3) -> void:
	village = on
	if village.centre == null:
		return
	var material := LowPoly.material(2.0)
	var centre := village.centre
	var lamp := LowPoly.new()
	lamp.tube(Vector3(0, -0.3, 0), Vector3(0, 4.0, 0), 0.18, 0.12, 5, Color(0.40, 0.28, 0.20))
	lamp.blob(Vector3(0, 4.3, 0), Vector3(0.45, 0.45, 0.45), Color(1.0, 0.55, 0.2, 0.0), 7, 4)
	lamp.tube(Vector3(0, 5.0, 0), Vector3(0, 45.0, 0), 0.14, 0.03, 4, Color(1.0, 0.5, 0.15, 0.0))
	var post := _add(centre, Vector3.ZERO)
	lamp.instance(material, post)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.3)
	light.omni_range = 18.0
	light.light_energy = 1.6
	light.position.y = 4.0
	post.add_child(light)
	var up := centre.normalized().to_v3()
	for i in village.places.size():
		var who: Dictionary = village.data.people[i]
		var place := village.places[i]
		var out := place.sub(centre).to_v3()
		out = (out - up * out.dot(up)).normalized()
		var person := _add(place, -out)
		_person(Color(who.color[0], who.color[1], who.color[2])).instance(material, person)
		# The hut of each person stands behind them.
		var hut := _add(village.planet.surface_point(
				centre.add(DVec3.from_v3(out * 9.0)).normalized()), -out)
		_hut(Color(who.color[0], who.color[1], who.color[2])).instance(material, hut)
		_make_solid(hut)
	update(origin)


## A node on the ground at `at`, facing `face` (or any way).
func _add(at: DVec3, face: Vector3) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var up := at.normalized().to_v3()
	var forward := face - up * face.dot(up)
	if forward.length() < 0.1:
		forward = at.tangent().to_v3()
	forward = forward.normalized()
	node.basis = Basis(forward.cross(up), up, -forward).orthonormalized()
	_parts.append([node, at.copy()])
	return node


## Nobody walks through a wall.
func _make_solid(hut: Node3D) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var round_wall := CylinderShape3D.new()
	round_wall.radius = 2.6
	round_wall.height = 5.0
	shape.shape = round_wall
	shape.position.y = 1.9
	body.add_child(shape)
	hut.add_child(body)


func update(origin: DVec3) -> void:
	for part: Array in _parts:
		part[0].position = part[1].sub(origin).to_v3()


static func _person(cloth: Color) -> LowPoly:
	var m := LowPoly.new()
	var skin := Color(0.82, 0.62, 0.48)
	for side: float in [-0.14, 0.14]:
		m.tube(Vector3(side, 0.0, 0), Vector3(side, 0.75, 0), 0.09, 0.12, 5, cloth.darkened(0.4))
		m.tube(Vector3(side * 2.2, 1.35, 0), Vector3(side * 3.2, 0.8, -0.05), 0.09, 0.06, 5, cloth)
	m.tube(Vector3(0, 0.72, 0), Vector3(0, 1.45, 0), 0.34, 0.24, 7, cloth)
	m.blob(Vector3(0, 1.68, 0), Vector3(0.22, 0.24, 0.22), skin, 8, 5)
	m.tube(Vector3(0, 1.82, 0), Vector3(0, 2.1, 0), 0.34, 0.02, 7, cloth.lightened(0.25))
	for side: float in [-0.08, 0.08]:
		m.blob(Vector3(side, 1.7, -0.21), Vector3(0.035, 0.035, 0.035), Color(0.08, 0.05, 0.1), 5, 3)
	return m


static func _hut(roof: Color) -> LowPoly:
	var m := LowPoly.new()
	var wall := Color(0.66, 0.52, 0.38)
	m.tube(Vector3(0, -0.6, 0), Vector3(0, 2.2, 0), 2.6, 2.4, 9, wall)
	m.tube(Vector3(0, 2.1, 0), Vector3(0, 4.4, 0), 3.2, 0.1, 9, roof.darkened(0.15))
	# The door looks at the lamp.
	m.tube(Vector3(0, -0.2, -2.45), Vector3(0, 1.5, -2.35), 0.55, 0.5, 4, Color(0.25, 0.16, 0.12))
	return m
