class_name StationView
extends Node3D
## The trade station: two rings around a core, with lights. They turn slowly.
## With two rings, a ship never sees only a line.

var _at: DVec3
var _ring := Node3D.new()


func setup(at: DVec3, origin: DVec3) -> void:
	_at = at
	var mat := LowPoly.material(1.4)
	var hull := Color(0.62, 0.64, 0.72)
	var trim := Color(0.86, 0.56, 0.30)
	var core := LowPoly.new()
	core.blob(Vector3.ZERO, Vector3(9, 14, 9), hull, 10, 6)
	core.tube(Vector3(0, 12, 0), Vector3(0, 26, 0), 2.0, 0.2, 6, trim)
	core.blob(Vector3(0, 27, 0), Vector3(1.4, 1.4, 1.4), Color(1.0, 0.75, 0.35, 0.05), 6, 4)
	core.tube(Vector3(0, -12, 0), Vector3(0, -20, 0), 5.0, 3.0, 8, hull.darkened(0.2))
	core.instance(mat, self)
	var ring := LowPoly.new()
	var sides := 20
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides)) * 28.0
		var b := Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides)) * 28.0
		ring.tube(a, b, 2.6, 2.6, 6, trim if i % 5 == 0 else hull)
		ring.blob(a + Vector3(0, 2.8, 0), Vector3(0.6, 0.6, 0.6), Color(0.55, 0.95, 0.90, 0.05), 5, 3)
		if i % 5 == 0:
			ring.tube(a * 0.3, a, 1.1, 1.1, 5, hull.darkened(0.1))
	ring.instance(mat, _ring)
	var upright := Node3D.new()
	upright.rotation.x = PI / 2.0
	ring.instance(mat, upright)
	_ring.add_child(upright)
	add_child(_ring)
	var up := at.normalized().to_v3()
	var side := at.normalized().tangent().to_v3()
	basis = Basis(side, up, side.cross(up))
	update(0.0, origin)


func update(dt: float, origin: DVec3) -> void:
	position = _at.sub(origin).to_v3()
	_ring.rotate_y(dt * 0.08)
