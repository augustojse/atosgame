class_name RemotePlayers
extends Node3D
## Draws the other players of a co-op game from the positions they report.

## Positions arrive about 20 times a second. This rate hides the steps.
const FOLLOW_RATE := 14.0
## A jump of this size is a respawn or a late packet, so do not glide to it.
const SNAP_M := 8.0
const SPRINT_SPEED := 5.5

var sim: GameSim
## Mesh cells along a cube face edge, to find the drawn ground.
var ground_cells := 0
## id -> {"node": Node3D, "model": PlayerModel, "tag": Label3D, "pos": DVec3, "speed": float, "phase": float}
var _shown := {}


func count() -> int:
	return _shown.size()


## Where a player is drawn now, or null.
func drawn_position(id: int) -> Variant:
	return _shown[id].pos if _shown.has(id) else null


func update(dt: float, own_id: int, origin: DVec3) -> void:
	for id: int in _shown.keys():
		if id == own_id or not sim.players.has(id) or sim.players[id].in_ship:
			_shown[id].node.queue_free()
			_shown.erase(id)
	for id: int in sim.players:
		if id != own_id and not sim.players[id].in_ship:
			_draw(dt, id, sim.players[id], origin)


func _draw(dt: float, id: int, p: Dictionary, origin: DVec3) -> void:
	if not _shown.has(id):
		_shown[id] = _make(p.pos)
	var s: Dictionary = _shown[id]
	s.tag.text = "Player %d" % p.number
	var target: DVec3 = p.pos
	var before: DVec3 = s.pos
	var far := before.distance_to(target) > SNAP_M
	var next := target.copy() if far \
			else before.add_v3(target.sub(before).to_v3() * (1.0 - exp(-FOLLOW_RATE * dt)))
	var up := next.normalized().to_v3()
	var moved := next.sub(before).to_v3()
	var flat := 0.0 if far else (moved - up * moved.dot(up)).length()
	s.pos = next
	s.speed = lerpf(s.speed, flat / maxf(dt, 0.001), minf(1.0, dt * 8.0))
	s.phase += flat * PlayerModel.phase_per_meter(s.speed > SPRINT_SPEED)
	var face: Vector3 = p.face - up * up.dot(p.face)
	if face.length() < 0.01:
		face = next.tangent().to_v3()
	face = face.normalized()
	var node: Node3D = s.node
	node.position = next.sub(origin).to_v3()
	var want := Basis(face.cross(up), up, -face).orthonormalized()
	node.basis = want if far else node.basis.orthonormalized().slerp(want, minf(1.0, dt * 12.0))
	var grounded: bool = p.riding or next.length() \
			- float(sim.planet.ground(next.normalized(), ground_cells).radius) < 0.4
	var mode := "climb" if p.climbing else "walk"
	var mounted: bool = p.get("mounted", false)
	if mounted and s.get("mount") == null:
		s.mount = HopperView.make()
		node.add_child(s.mount)
	elif not mounted and s.get("mount") != null:
		s.mount.queue_free()
		s.mount = null
	var lift := 0.0
	if mounted:
		mode = "mount"
		var hop := HopperView.hop_height(Time.get_ticks_msec() / 1000.0, s.speed > 0.5)
		s.mount.position.y = hop
		lift = HopperView.SEAT_M + hop
	s.model.position.y = lift
	s.model.animate(dt, mode, s.speed, s.speed > SPRINT_SPEED and not mounted, grounded, p.gliding, false,
			s.phase, s.phase / 90.0)


func _make(pos: DVec3) -> Dictionary:
	var node := Node3D.new()
	var model := PlayerModel.new()
	node.add_child(model)
	var tag := Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0, 2.3, 0)
	tag.pixel_size = 0.008
	tag.outline_size = 10
	node.add_child(tag)
	add_child(node)
	return {"node": node, "model": model, "tag": tag, "pos": pos.copy(), "speed": 0.0, "phase": 0.0}
