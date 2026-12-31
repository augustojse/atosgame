class_name ShipView
extends Node3D
## The Lark, a two-seat survey ship. Broken parts stay visible until repaired.

var _engines: Array[Node3D] = []
var _patches: Node3D
var _damage: Node3D
var _core: MeshInstance3D
var _body := StaticBody3D.new()
var _hull := CollisionShape3D.new()


func setup() -> void:
	var mat := LowPoly.material(1.5)
	var hull := Color(0.72, 0.72, 0.74)
	var trim := Color(0.95, 0.52, 0.22)
	var dark := Color(0.22, 0.24, 0.30)
	var m := LowPoly.new()
	m.tube(Vector3(0, 1.6, 2.5), Vector3(0, 1.7, -1.5), 1.5, 1.4, 8, hull)
	m.tube(Vector3(0, 1.7, -1.5), Vector3(0, 1.3, -5.0), 1.4, 0.2, 8, hull)
	m.blob(Vector3(0, 2.6, -2.0), Vector3(0.9, 0.7, 1.6), Color(0.25, 0.70, 0.85, 0.75), 8, 4)
	for side: float in [-1.0, 1.0]:
		var root := Vector3(side * 1.2, 1.5, -0.5)
		var tip := Vector3(side * 5.0, 1.2, 2.2)
		var rear := Vector3(side * 1.2, 1.5, 2.5)
		m.tri(root, tip, rear, trim, root + Vector3(0, -2, 0))
		m.tri(root, tip, rear, trim.darkened(0.3), root + Vector3(0, 2, 0))
		m.tube(Vector3(side * 1.4, 1.1, 0.5), Vector3(side * 2.2, -0.1, 1.0), 0.15, 0.1, 5, dark)
		m.blob(Vector3(side * 2.2, 0.0, 1.0), Vector3(0.5, 0.15, 0.7), dark)
	m.tube(Vector3(0, 1.1, -3.0), Vector3(0, 0.0, -3.4), 0.15, 0.1, 5, dark)
	m.tri(Vector3(0, 2.8, 1.0), Vector3(0, 4.3, 3.2), Vector3(0, 2.6, 2.7), trim, Vector3(1, 3, 2))
	m.instance(mat, self)

	for side: float in [-1.0, 1.0]:
		var engine := Node3D.new()
		var e := LowPoly.new()
		e.tube(Vector3(0, 0, -0.9), Vector3(0, 0, 1.1), 0.55, 0.7, 7, dark)
		e.blob(Vector3(0, 0, 1.15), Vector3(0.45, 0.45, 0.2), Color(0.45, 0.85, 1.0, 0.05))
		e.instance(mat, engine)
		engine.position = Vector3(side * 2.0, 1.4, 2.4)
		add_child(engine)
		_engines.append(engine)

	_damage = Node3D.new()
	var d := LowPoly.new()
	d.blob(Vector3(1.25, 2.2, 0.4), Vector3(0.5, 0.45, 0.9), Color(0.14, 0.10, 0.10), 5, 3)
	d.blob(Vector3(-0.9, 2.7, 1.4), Vector3(0.6, 0.35, 0.5), Color(0.18, 0.12, 0.10), 5, 3)
	d.instance(mat, _damage)
	add_child(_damage)
	_patches = Node3D.new()
	var p := LowPoly.new()
	p.blob(Vector3(1.3, 2.2, 0.4), Vector3(0.3, 0.45, 0.8), Color(0.70, 0.74, 0.80), 4, 3)
	p.blob(Vector3(-0.9, 2.75, 1.4), Vector3(0.6, 0.2, 0.5), Color(0.70, 0.74, 0.80), 4, 3)
	p.instance(mat, _patches)
	add_child(_patches)
	var c := LowPoly.new()
	c.blob(Vector3(0, 3.15, 0.3), Vector3(0.45, 0.45, 0.45), Color(1.0, 0.82, 0.35, 0.05), 6, 4)
	_core = c.instance(mat, self)

	# The hull is solid, so that nobody walks into the ship and loses the view.
	# It starts off: the ship is at the origin, where the player stands.
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 3.2, 8.0)
	_hull.shape = box
	_hull.position = Vector3(0, 1.6, -1.0)
	_hull.disabled = true
	_body.add_child(_hull)
	add_child(_body)


## Turn the hull on after the ship stands in its place, and off in flight.
func set_solid(solid: bool) -> void:
	_hull.disabled = not solid
	_body.force_update_transform()


func show_repairs(repaired: Dictionary) -> void:
	_damage.visible = not repaired.has("hull")
	_patches.visible = repaired.has("hull")
	_core.visible = repaired.has("lift_core")
	_engines[1].rotation = Vector3.ZERO if repaired.has("engines") else Vector3(0.5, 0.3, 0.8)
	_engines[1].position = Vector3(2.0, 1.4, 2.4) if repaired.has("engines") else Vector3(3.4, 0.4, 3.4)
