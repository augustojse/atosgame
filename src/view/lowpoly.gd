class_name LowPoly
extends RefCounted
## Builds flat-shaded meshes with vertex colors. All game models are made here
## in code, so the repository holds no third-party art.

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
## Far copies of a model set this to false, to keep their triangle count low.
var fine := true

## Round forms get this many times their written number of sides.
const FINE_SIDES := 1.22


## Forms with 3 or 4 sides are beams and crystals, so they keep their shape.
func _sides(sides: int) -> int:
	return roundi(sides * FINE_SIDES) if fine and sides >= 5 else sides


## Add a triangle that faces away from `inside`.
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, inside: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.dot((a + b + c) / 3.0 - inside) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	n = n.normalized()
	for v: Vector3 in [a, b, c]:
		_verts.append(v)
		_normals.append(n)
		_colors.append(color)


## A tapered tube from `a` to `b`.
func tube(a: Vector3, b: Vector3, ra: float, rb: float, sides: int, color: Color) -> void:
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var mid := (a + b) * 0.5
	sides = _sides(sides)
	for i in sides:
		var p := u * cos(TAU * i / sides) + v * sin(TAU * i / sides)
		var q := u * cos(TAU * (i + 1) / sides) + v * sin(TAU * (i + 1) / sides)
		tri(a + p * ra, a + q * ra, b + p * rb, color, mid)
		tri(a + q * ra, b + q * rb, b + p * rb, color, mid)
		tri(a, a + q * ra, a + p * ra, color, mid)
		tri(b, b + p * rb, b + q * rb, color, mid)


## A squashed low-poly ball.
func blob(center: Vector3, size: Vector3, color: Color, sides: int = 7, rings: int = 4) -> void:
	sides = _sides(sides)
	for j in rings:
		var t0 := PI * j / rings - PI * 0.5
		var t1 := PI * (j + 1) / rings - PI * 0.5
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var p00 := center + Vector3(cos(t0) * cos(a0), sin(t0), cos(t0) * sin(a0)) * size
			var p01 := center + Vector3(cos(t0) * cos(a1), sin(t0), cos(t0) * sin(a1)) * size
			var p10 := center + Vector3(cos(t1) * cos(a0), sin(t1), cos(t1) * sin(a0)) * size
			var p11 := center + Vector3(cos(t1) * cos(a1), sin(t1), cos(t1) * sin(a1)) * size
			if j > 0:
				tri(p00, p01, p10, color, center)
			if j < rings - 1:
				tri(p01, p11, p10, color, center)


func mesh(material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out


func instance(material: Material, parent: Node) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(material)
	parent.add_child(node)
	return node


static func material(glow: float = 1.0, sway: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/view/shaders/lowpoly.gdshader")
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("sway", sway)
	return m
