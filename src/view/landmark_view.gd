class_name LandmarkView
extends Node3D
## Draws the giant landmarks. They are solid, and far ones are hidden.

var sim: GameSim
var _nodes: Array[Node3D] = []


func setup(game: GameSim, origin: DVec3) -> void:
	sim = game
	var material := LowPoly.material(2.0)
	for i in sim.regions.landmarks.size():
		var node := Node3D.new()
		var m := LowPoly.new()
		var solid := _build(String(sim.regions.data.regions[i].kind), m)
		m.instance(material, node)
		var body := StaticBody3D.new()
		# [centre, radius, height] of each part that stops a player.
		for part: Array in solid:
			var shape := CylinderShape3D.new()
			shape.radius = part[1]
			shape.height = part[2]
			var col := CollisionShape3D.new()
			col.shape = shape
			col.position = part[0]
			body.add_child(col)
		node.add_child(body)
		# Place it first. A new solid body would start on top of the player.
		node.transform = _standing(sim.regions.landmarks[i], origin)
		add_child(node)
		_nodes.append(node)
	update(origin, origin)


func update(origin: DVec3, player: DVec3) -> void:
	for i in _nodes.size():
		var pos: DVec3 = sim.regions.landmarks[i]
		_nodes[i].visible = pos.distance_to(player) < float(sim.regions.data.draw_m)
		var want := _standing(pos, origin)
		if not _nodes[i].transform.is_equal_approx(want):
			_nodes[i].transform = want
			_nodes[i].get_child(1).force_update_transform()


func _standing(pos: DVec3, origin: DVec3) -> Transform3D:
	var up := pos.normalized().to_v3()
	var side := pos.tangent().to_v3()
	return Transform3D(Basis(up.cross(side), up, -side).orthonormalized(), pos.sub(origin).to_v3())


## Every part starts below the ground, so that a slope shows no gap.
func _build(kind: String, m: LowPoly) -> Array:
	var rock := Color(0.46, 0.38, 0.52)
	var bone := Color(0.85, 0.80, 0.72)
	var solid: Array = []
	match kind:
		"arch":
			var last := Vector3(-22, -6, 0)
			for i in range(1, 13):
				var a := PI - PI * i / 12.0
				var next := Vector3(cos(a) * 22.0, sin(a) * 38.0, 0)
				m.tube(last, next, 5.0, 5.0, 7, rock.lightened(0.04 * (i % 3)))
				last = next
			m.tube(last, last + Vector3(0, -6, 0), 5.0, 5.0, 7, rock)
			solid = [[Vector3(-22, 6, 0), 4.5, 20.0], [Vector3(22, 6, 0), 4.5, 20.0]]
		"crystals":
			for i in 7:
				var out := Vector3(cos(i * 0.9), 0, sin(i * 0.9)) * (2.0 + i * 1.8)
				var tall := 46.0 - i * 4.5
				m.tube(out + Vector3(0, -4, 0), out * 1.5 + Vector3(0, tall, 0), 3.4 - i * 0.25, 0.1, 6,
						Color(0.45, 0.85, 0.95, 0.35))
			solid = [[Vector3(0, 8, 0), 6.0, 24.0]]
		"needle":
			m.tube(Vector3(0, -6, 0), Vector3(0, 70, 0), 9.0, 0.3, 7, rock.darkened(0.15))
			m.blob(Vector3(0, 52, 0), Vector3(5.0, 1.2, 5.0), rock.lightened(0.2))
			solid = [[Vector3(0, 8, 0), 7.5, 28.0]]
		"cap":
			m.tube(Vector3(0, -6, 0), Vector3(3, 34, 0), 5.0, 3.0, 8, bone)
			m.blob(Vector3(3, 38, 0), Vector3(26, 10, 26), Color(0.20, 0.62, 0.62), 12, 6)
			for i in 9:
				var a := TAU * i / 9.0
				m.blob(Vector3(3 + cos(a) * 18, 31, sin(a) * 18), Vector3(1.2, 2.2, 1.2),
						Color(0.95, 0.90, 0.55, 0.1), 6, 4)
			solid = [[Vector3(1, 14, 0), 4.5, 40.0]]
		"ribs":
			for i in 8:
				var a := TAU * i / 8.0
				var foot := Vector3(cos(a), 0, sin(a)) * 24.0
				var knee := foot * 1.15 + Vector3(0, 20, 0)
				m.tube(foot + Vector3(0, -5, 0), knee, 2.4, 1.6, 6, bone)
				m.tube(knee, foot * 0.35 + Vector3(0, 34, 0), 1.6, 0.2, 6, bone)
				solid.append([foot + Vector3(0, 6, 0), 2.6, 20.0])
		"stack":
			var y := -4.0
			for i in 8:
				var r := 11.0 - i * 1.1
				m.blob(Vector3(sin(i * 2.1) * 1.5, y + r * 0.45, cos(i * 1.7) * 1.5), Vector3(r, r * 0.55, r),
						Color(0.70, 0.42, 0.34).lightened(0.05 * (i % 2)), 9, 5)
				y += r * 0.9
			solid = [[Vector3(0, 8, 0), 9.0, 24.0]]
		"horns":
			for side: float in [-1.0, 1.0]:
				m.tube(Vector3(side * 20, -5, 0), Vector3(side * 16, 28, 0), 4.5, 2.6, 7, Color(0.36, 0.20, 0.30))
				m.tube(Vector3(side * 16, 28, 0), Vector3(side * 2, 46, 0), 2.6, 0.1, 7, Color(0.62, 0.24, 0.34))
				for i in 4:
					var at := Vector3(side * (19 - i), 6.0 + i * 6.0, 0)
					m.tube(at, at + Vector3(side * 6, 3, 0), 1.0, 0.05, 5, Color(0.80, 0.30, 0.40))
				solid.append([Vector3(side * 19, 8, 0), 4.5, 24.0])
		"beacon":
			m.tube(Vector3(0, -5, 0), Vector3(0, 44, 0), 4.0, 2.0, 4, Color(0.30, 0.34, 0.42))
			for i in 4:
				var a := TAU * i / 4.0
				m.tube(Vector3(cos(a) * 12, -4, sin(a) * 12), Vector3(0, 20, 0), 1.2, 0.8, 4,
						Color(0.40, 0.44, 0.52))
			m.blob(Vector3(0, 50, 0), Vector3(4, 4, 4), Color(1.0, 0.82, 0.40, 0.05), 8, 5)
			solid = [[Vector3(0, 8, 0), 4.0, 26.0]]
	return solid
