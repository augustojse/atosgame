class_name SwimmerView
extends Node3D
## The Deepsail: a long body with a sail fin, side fins, a tail that beats and
## lights along its sides.

var _sim: GameSim
var _tail := Node3D.new()


func setup(sim: GameSim) -> void:
	_sim = sim
	var mat := LowPoly.material(1.5)
	var skin := Color(0.20, 0.36, 0.52)
	var belly := Color(0.72, 0.82, 0.86)
	var fin := Color(0.42, 0.28, 0.62)
	var glow := Color(0.45, 0.95, 0.90, 0.05)
	var body := LowPoly.new()
	# -Z is ahead.
	body.blob(Vector3(0, 0, -1), Vector3(2.3, 2.0, 6.0), skin, 10, 7)
	body.blob(Vector3(0, -0.7, -1.6), Vector3(1.9, 1.4, 4.8), belly, 9, 5)
	body.tri(Vector3(0, 1.7, -2.5), Vector3(0, 5.0, 1.0), Vector3(0, 1.6, 2.2), fin, Vector3(1, 2, 0))
	body.tri(Vector3(0, 1.7, -2.5), Vector3(0, 1.6, 2.2), Vector3(0, 5.0, 1.0), fin, Vector3(-1, 2, 0))
	for x: float in [-1.0, 1.0]:
		var root := Vector3(1.9 * x, -0.5, -2.5)
		var tip := Vector3(5.2 * x, -1.4, 0.2)
		var back := Vector3(1.8 * x, -0.6, -0.4)
		body.tri(root, tip, back, fin, Vector3(0, -6, 0))
		body.tri(root, back, tip, fin, Vector3(0, 6, 0))
		body.blob(Vector3(1.35 * x, 0.55, -5.4), Vector3(0.28, 0.28, 0.28), glow, 6, 4)
		for i in 6:
			body.blob(Vector3((2.28 - 0.02 * (i - 2) * (i - 2) * 2.0) * x, 0.1, -3.6 + i * 1.1),
					Vector3(0.18, 0.18, 0.18), glow, 5, 3)
	body.instance(mat, self)
	var tail := LowPoly.new()
	tail.tube(Vector3.ZERO, Vector3(0, 0.1, 4.6), 1.35, 0.35, 8, skin)
	for x: float in [-1.0, 1.0]:
		var root := Vector3(0, 0.1, 4.2)
		var tip := Vector3(3.2 * x, 0.2, 6.6)
		var notch := Vector3(0, 0.1, 5.4)
		tail.tri(root, tip, notch, fin, Vector3(0, -6, 0))
		tail.tri(root, notch, tip, fin, Vector3(0, 6, 0))
	tail.instance(mat, _tail)
	_tail.position = Vector3(0, 0, 4.2)
	add_child(_tail)
	visible = _sim.swimmer.lives()


func update(origin: DVec3) -> void:
	if not _sim.swimmer.lives():
		return
	var at := _sim.swimmer.pos(_sim.clock)
	var ahead := _sim.swimmer.forward(_sim.clock)
	position = at.sub(origin).to_v3()
	basis = Basis.looking_at(ahead, at.normalized().to_v3())
	_tail.rotation.x = sin(_sim.clock * 1.4) * 0.28
