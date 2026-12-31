class_name CreatureView
extends Node3D
## The Orrun model and its animation: six legs with two-bone IK and a tripod
## gait, a head that looks at the player, a swaying tail and warning plates.

signal foot_landed(pos: DVec3)

const HIP_Z := [-15.0, 0.0, 15.0]
const HIP_X := 7.5
const HIP_Y := -3.0
const UPPER := 17.0
const LOWER := 17.0

var sim: GameSim
var creature: CreatureSim
## Foot positions in universe space, one per leg.
var feet: Array[DVec3] = []

var _legs: Array = []
var _body := Node3D.new()
var _neck := Node3D.new()
var _head := Node3D.new()
var _tail: Array[Node3D] = []
var _plates: Array[Node3D] = []
var _pods: Array[Node3D] = []
var _burr := Node3D.new()
var _calm := Node3D.new()
## Tall things on the back that can hide a player: [node, centres, radius].
var _tall: Array = []
var _time := 0.0


func setup(game: GameSim) -> void:
	sim = game
	creature = game.creature
	add_child(_body)
	var mat := LowPoly.material(1.4)
	_build_body(mat)
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := i >> 1
		var leg := {"side": side, "z": HIP_Z[row], "group": (row + i % 2) % 2,
			"t": 1.0, "from": null, "to": null}
		for part in ["upper", "lower"]:
			var m := LowPoly.new()
			var skin := Color(0.36, 0.34, 0.50)
			if part == "upper":
				m.tube(Vector3.ZERO, Vector3(0, -UPPER, 0), 3.0, 1.7, 7, skin)
				m.blob(Vector3.ZERO, Vector3(3.3, 3.3, 3.3), skin)
			else:
				m.tube(Vector3.ZERO, Vector3(0, -LOWER, 0), 1.7, 1.2, 7, skin.darkened(0.1))
				m.blob(Vector3.ZERO, Vector3(2.0, 2.0, 2.0), skin)
				m.blob(Vector3(0, -LOWER + 0.6, 0), Vector3(2.6, 1.3, 2.6), skin.darkened(0.3))
				for k in 6:
					m.blob(Vector3(0, -2.5 * k - 2.0, 1.6), Vector3(0.6, 0.5, 0.6), Color(0.45, 0.72, 0.36))
			leg[part] = m.instance(mat, self)
		_legs.append(leg)
		feet.append(_home(leg))
		leg.from = feet[i]
		leg.to = feet[i]


func _build_body(mat: Material) -> void:
	var half_w := float(creature.config.deck_half_width_m) + 2.0
	var half_l := float(creature.config.deck_half_length_m) + 6.0
	var m := LowPoly.new()
	var back := Color(0.30, 0.50, 0.40)
	var flank := Color(0.38, 0.36, 0.54)
	var belly := Color(0.66, 0.56, 0.62)
	var nx := 8
	var nz := 14
	for j in nz:
		for i in nx:
			var x0 := lerpf(-half_w, half_w, float(i) / nx)
			var x1 := lerpf(-half_w, half_w, float(i + 1) / nx)
			var z0 := lerpf(-half_l, half_l, float(j) / nz)
			var z1 := lerpf(-half_l, half_l, float(j + 1) / nz)
			var color := back.lightened(0.07) if (i + j) % 2 == 0 else back
			_quad(m, _top(x0, z0), _top(x1, z0), _top(x1, z1), _top(x0, z1), color, Vector3(0, -8, (z0 + z1) * 0.5))
			_quad(m, _bottom(x0, z0), _bottom(x1, z0), _bottom(x1, z1), _bottom(x0, z1),
					belly, Vector3(0, 0, (z0 + z1) * 0.5))
	for j in nz:
		var z0 := lerpf(-half_l, half_l, float(j) / nz)
		var z1 := lerpf(-half_l, half_l, float(j + 1) / nz)
		for x: float in [-half_w, half_w]:
			_quad(m, _top(x, z0), _top(x, z1), _bottom(x, z1), _bottom(x, z0), flank, Vector3(0, 0, (z0 + z1) * 0.5))
	for z: float in [-half_l, half_l]:
		for i in nx:
			var x0 := lerpf(-half_w, half_w, float(i) / nx)
			var x1 := lerpf(-half_w, half_w, float(i + 1) / nx)
			_quad(m, _top(x0, z), _top(x1, z), _bottom(x1, z), _bottom(x0, z), flank, Vector3(0, 0, z * 0.8))
	# Garden: moss, shrubs and glowing flowers along the back.
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 90:
		var x := rng.randf_range(-6.0, 6.0)
		var z := rng.randf_range(-19.0, 19.0)
		var at := _top(x, z)
		if i % 9 == 0:
			var shrub := LowPoly.new()
			shrub.tube(Vector3.ZERO, Vector3(0, 2.6, 0), 0.25, 0.1, 5, Color(0.30, 0.22, 0.30))
			shrub.blob(Vector3(0, 3.0, 0), Vector3(1.4, 0.8, 1.4), Color(0.56, 0.30, 0.70))
			var node := Node3D.new()
			node.position = at
			shrub.instance(mat, node)
			_body.add_child(node)
			_tall.append([node, [Vector3(0, 3.0, 0), Vector3(0, 1.6, 0)], 1.5])
		elif i % 4 == 0:
			m.blob(at + Vector3(0, 0.3, 0), Vector3(0.25, 0.35, 0.25), Color(0.55, 0.95, 0.90, 0.2), 5, 3)
		else:
			m.blob(at, Vector3(0.9, 0.35, 0.9), Color(0.30, 0.62, 0.34), 6, 3)
	m.instance(mat, _body)

	_build_task(mat)
	for i in int(creature.config.pods):
		var pod := Node3D.new()
		var pm := LowPoly.new()
		pm.tube(Vector3.ZERO, Vector3(0, 1.0, 0), 0.15, 0.1, 5, Color(0.25, 0.45, 0.25))
		pm.blob(Vector3(0, 1.5, 0), Vector3(0.55, 0.75, 0.55), Color(1.0, 0.80, 0.30, 0.1))
		pm.instance(mat, pod)
		pod.position = _top(-3.0 + 1.5 * i, -12.0 + 6.0 * i)
		_body.add_child(pod)
		_tall.append([pod, [Vector3(0, 1.5, 0)], 0.9])
		_pods.append(pod)

	for i in 7:
		var plate := Node3D.new()
		var pm := LowPoly.new()
		pm.tube(Vector3(0, -0.5, 0), Vector3(0, 3.0, 0.8), 1.3, 0.05, 4, Color(0.80, 0.55, 0.50))
		pm.instance(mat, plate)
		plate.position = _top(0.0, -18.0 + 6.0 * i)
		_body.add_child(plate)
		_plates.append(plate)
		_tall.append([plate, [Vector3(0, 0.6, 0.1), Vector3(0, 1.5, 0.3), Vector3(0, 2.4, 0.6)], 1.0])

	_neck.position = Vector3(0, 0, -half_l + 2.0)
	_body.add_child(_neck)
	var neck := LowPoly.new()
	neck.tube(Vector3.ZERO, Vector3(0, 7, -13), 3.8, 2.2, 8, flank)
	neck.instance(mat, _neck)
	_head.position = Vector3(0, 7, -13)
	_neck.add_child(_head)
	var head := LowPoly.new()
	head.blob(Vector3(0, 0.5, -2.5), Vector3(3.0, 2.3, 4.2), flank.lightened(0.08), 8, 5)
	for side: float in [-1.0, 1.0]:
		head.blob(Vector3(side * 2.5, 1.4, -3.2), Vector3(0.6, 0.6, 0.6), Color(1.0, 0.85, 0.35, 0.05), 6, 4)
		head.tube(Vector3(side * 1.5, 2.0, -1.0), Vector3(side * 4.5, 7.0, 1.5), 0.6, 0.05, 5, Color(0.85, 0.75, 0.80))
	head.instance(mat, _head)

	var parent: Node3D = _body
	var at := Vector3(0, 0, half_l - 2.0)
	for i in 4:
		var bone := Node3D.new()
		bone.position = at
		parent.add_child(bone)
		var tm := LowPoly.new()
		tm.tube(Vector3.ZERO, Vector3(0, -1.0, 6.5), 3.0 - i * 0.7, 2.3 - i * 0.7, 7, flank)
		if i == 3:
			tm.blob(Vector3(0, -1.0, 7.0), Vector3(1.0, 1.0, 1.4), Color(0.55, 0.95, 0.90, 0.1), 6, 4)
		tm.instance(mat, bone)
		_tail.append(bone)
		parent = bone
		at = Vector3(0, -1.0, 6.5)


## The burr near the tail and the soft moss near the head, where two players work.
func _build_task(mat: Material) -> void:
	var task: Dictionary = creature.config.task
	var burr := LowPoly.new()
	for i in 9:
		var dir := Vector3(cos(TAU * i / 9.0), 0.9 if i % 2 == 0 else 0.3, sin(TAU * i / 9.0)).normalized()
		burr.tube(Vector3(0, 0.5, 0), Vector3(0, 0.5, 0) + dir * 2.2, 0.35, 0.02, 4, Color(0.75, 0.18, 0.28))
	burr.blob(Vector3(0, 0.6, 0), Vector3(0.9, 0.7, 0.9), Color(0.35, 0.08, 0.20))
	burr.instance(mat, _burr)
	_burr.position = _top(0.0, float(task.cut_z))
	_body.add_child(_burr)
	var calm := LowPoly.new()
	for i in 7:
		calm.blob(Vector3(cos(TAU * i / 7.0) * 1.6, 0.1, sin(TAU * i / 7.0) * 1.6),
				Vector3(0.35, 0.2, 0.35), Color(0.45, 0.95, 0.85, 0.05), 5, 3)
	calm.instance(mat, _calm)
	_calm.position = _top(0.0, float(task.calm_z))
	_body.add_child(_calm)


func _quad(m: LowPoly, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, inside: Vector3) -> void:
	m.tri(a, b, c, color, inside)
	m.tri(a, c, d, color, inside)


## Hide the tall things that stand between the camera and the player. Call it
## each frame after update(), with places in the drawn world.
func clear_view(camera: Vector3, player_points: Array) -> void:
	for tall: Array in _tall:
		var node: Node3D = tall[0]
		var blocks := false
		for centre: Vector3 in tall[1]:
			var at: Vector3 = node.global_transform * centre
			for point: Vector3 in player_points:
				var line := camera - point
				var t := clampf((at - point).dot(line) / maxf(0.0001, line.length_squared()), 0.0, 1.0)
				if at.distance_to(point + line * t) < float(tall[2]):
					blocks = true
		# update() already hid the pods that are not ripe.
		if _pods.has(node):
			node.visible = node.visible and not blocks
		else:
			node.visible = not blocks


func _top(x: float, z: float) -> Vector3:
	return Vector3(x, creature.deck_height(x, z), z)


func _bottom(x: float, z: float) -> Vector3:
	var nx := x / (float(creature.config.deck_half_width_m) + 2.0)
	var nz := z / (float(creature.config.deck_half_length_m) + 6.0)
	return Vector3(x * 0.85, -6.0 + 3.0 * nx * nx + 3.0 * nz * nz, z)


func _home(leg: Dictionary) -> DVec3:
	var basis := creature.body_basis()
	var lead := 0.0 if creature.speed == 0.0 else float(creature.config.step_length_m) * 0.5
	var local := Vector3(leg.side * (HIP_X + 6.0), 0, leg.z - lead)
	var p := creature.pos.add_v3(basis * local)
	var dir := p.normalized()
	return dir.scaled(creature.planet.radius + creature.planet.height(dir))


func update(dt: float, origin: DVec3, look_target: DVec3) -> void:
	_time += dt
	var basis := creature.body_basis()
	var body_pos := creature.body_origin()
	var shake := Vector3.ZERO
	if creature.shake_left > 0.0:
		shake = basis.x * sin(_time * 23.0) * 1.2 + basis.y * sin(_time * 31.0) * 0.5
	_body.transform = Transform3D(basis, body_pos.sub(origin).to_v3() + shake)

	var stepping := [false, false]
	for leg in _legs:
		if leg.t < 1.0:
			stepping[leg.group] = true
	for i in _legs.size():
		var leg: Dictionary = _legs[i]
		var home := _home(leg)
		var limit := float(creature.config.step_length_m)
		if leg.t >= 1.0 and feet[i].distance_to(home) > limit * 0.75 \
				and (not stepping[1 - leg.group] or feet[i].distance_to(home) > limit * 2.0):
			leg.t = 0.0
			leg.from = feet[i]
			leg.to = home
			stepping[leg.group] = true
		if leg.t < 1.0:
			leg.t = minf(1.0, leg.t + dt / float(creature.config.step_time_s))
			var t := smoothstep(0.0, 1.0, leg.t)
			var from: DVec3 = leg.from
			var p := from.add(leg.to.sub(from).scaled(t))
			feet[i] = p.add(p.normalized().scaled(sin(t * PI) * 4.0))
			if leg.t >= 1.0:
				foot_landed.emit(feet[i])
		_pose_leg(leg, body_pos.add_v3(basis * Vector3(leg.side * HIP_X, HIP_Y, leg.z)),
				feet[i], basis, origin)

	# Secondary motion: neck, head, tail.
	var graze := 1.0 if creature.state == "grazing" or creature.state == "drinking" else 0.0
	_neck.rotation.x = lerp_angle(_neck.rotation.x, -1.35 * graze + sin(_time * 0.7) * 0.05, dt * 0.8)
	var to_player := basis.inverse() * look_target.sub(body_pos).to_v3() - Vector3(0, 7, -38)
	var yaw := 0.0
	var pitch := 0.0
	if to_player.length() < 90.0 and graze == 0.0:
		yaw = clampf(atan2(-to_player.x, -to_player.z), -0.9, 0.9)
		pitch = clampf(atan2(to_player.y, Vector2(to_player.x, to_player.z).length()), -0.7, 0.4)
	_head.rotation.y = lerp_angle(_head.rotation.y, yaw, dt * 1.5)
	_head.rotation.x = lerp_angle(_head.rotation.x, pitch, dt * 1.5)
	for i in _tail.size():
		_tail[i].rotation.y = sin(_time * 0.9 - i * 0.8) * 0.18
	var raised := creature.warning_left > 0.0 or creature.shake_left > 0.0
	for plate in _plates:
		plate.scale = plate.scale.lerp(Vector3(1, 2.2 if raised else 1.0, 1), minf(1.0, dt * 6.0))
	_burr.visible = sim.has_burr()
	_calm.visible = sim.has_burr()
	for i in _pods.size():
		_pods[i].visible = sim.pods_ready[i] <= sim.clock


func _pose_leg(leg: Dictionary, hip: DVec3, foot: DVec3, basis: Basis, origin: DVec3) -> void:
	var a := hip.sub(origin).to_v3()
	var b := foot.sub(origin).to_v3()
	var span := b - a
	var d := clampf(span.length(), 0.1, UPPER + LOWER - 0.01)
	var along := span.normalized()
	var x := (UPPER * UPPER - LOWER * LOWER + d * d) / (2.0 * d)
	var bend := sqrt(maxf(0.0, UPPER * UPPER - x * x))
	var pole := basis.x * float(leg.side) + basis.z * (0.6 if leg.z > 0.0 else -0.3)
	pole = (pole - along * pole.dot(along)).normalized()
	var knee := a + along * x + pole * bend
	leg.upper.transform = _segment(a, knee, basis)
	leg.lower.transform = _segment(knee, b, basis)


## A transform whose -Y axis points from `a` to `b`.
func _segment(a: Vector3, b: Vector3, basis: Basis) -> Transform3D:
	var y := (a - b).normalized()
	var z := basis.z - y * basis.z.dot(y)
	z = z.normalized()
	return Transform3D(Basis(y.cross(z), y, z), a)


## Horizontal distance from a point to the closest foot, and that leg's index.
func nearest_leg(pos: DVec3) -> Array:
	var best := [1e12, -1]
	for i in feet.size():
		var d := feet[i].distance_to(pos)
		if d < best[0]:
			best = [d, i]
	return best


## Where a climb up the given leg ends, in body coordinates.
func leg_top(i: int) -> Vector3:
	var x := float(_legs[i].side) * (float(creature.config.deck_half_width_m) - 1.0)
	var z := float(_legs[i].z)
	return Vector3(x, creature.deck_height(x, z), z)
