class_name Quadtree
extends RefCounted
## Cube-sphere quadtree math. A node is Vector4i(face, level, x, y).


static func roots() -> Array[Vector4i]:
	var out: Array[Vector4i] = []
	for f in 6:
		out.append(Vector4i(f, 0, 0, 0))
	return out


static func children(n: Vector4i) -> Array[Vector4i]:
	var l := n.y + 1
	var x := n.z * 2
	var y := n.w * 2
	return [Vector4i(n.x, l, x, y), Vector4i(n.x, l, x + 1, y),
		Vector4i(n.x, l, x, y + 1), Vector4i(n.x, l, x + 1, y + 1)]


## Face coordinates in [-1, 1] of the node's low corner, and its width.
static func bounds(n: Vector4i) -> Array[float]:
	var w := 2.0 / float(1 << n.y)
	return [-1.0 + n.z * w, -1.0 + n.w * w, w]


static func center_direction(n: Vector4i) -> DVec3:
	var b := bounds(n)
	return Planet.face_direction(n.x, b[0] + b[2] * 0.5, b[1] + b[2] * 0.5)


## Approximate edge length on the ground, in meters.
static func size_m(level: int, radius: float) -> float:
	return radius * PI * 0.5 / float(1 << level)


static func key(n: Vector4i) -> String:
	return "%d:%d:%d:%d" % [n.x, n.y, n.z, n.w]


## All nodes at `level` whose center is within `range_m` of `pos`.
static func nodes_near(planet: Planet, pos: DVec3, level: int, range_m: float) -> Array[Vector4i]:
	var out: Array[Vector4i] = []
	var ground := pos.normalized().scaled(planet.radius)
	var stack := roots()
	while not stack.is_empty():
		var n: Vector4i = stack.pop_back()
		var size := size_m(n.y, planet.radius)
		var d := center_direction(n).scaled(planet.radius).distance_to(ground)
		if d - size * 0.75 > range_m:
			continue
		if n.y == level:
			if d <= range_m:
				out.append(n)
		else:
			stack.append_array(children(n))
	return out
