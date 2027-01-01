class_name Player
extends CharacterBody3D
## The local player: walking, swimming, climbing and riding the Orrun, and
## flying the Lark. Movement happens here; rules happen in GameSim.

const HALF_HEIGHT := 0.9
## A jump still works this long after the ground drops away under a step.
const COYOTE_S := 0.15
const FLOOR_PRESS := 0.5
## The largest step down that the feet follow in one physics step.
const SNAP_DOWN := 0.35

var sim: GameSim
## The body of the player. It stands along the up of the planet, not of the world.
var _capsule := CollisionShape3D.new()
var net: NetSession
var creature_view: CreatureView
var origin := DVec3.new()
## Mesh cells along a cube face edge, so the feet match the drawn ground.
var ground_cells := 0

var mode := "walk"  # walk, climb, ride, ship
var upos: DVec3
## Horizontal look direction, universe axes, at a right angle to "up".
var heading := Vector3.FORWARD
var pitch := -0.15
var first_person := false
var ship_velocity := Vector3.ZERO
var ship_forward := Vector3.FORWARD
var ride_local := Vector3.ZERO

var camera := Camera3D.new()
var _model := Node3D.new()
var _astronaut := PlayerModel.new()
var _swimming := false
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
var _climb_t := 0.0
var _hop := 0.0
var _hop_speed := 0.0
var _fall_speed := 0.0
var _walk_phase := 0.0
var _ride_speed := 0.0
## The animal under the player, drawn while they ride it.
var _mount: Node3D
var _hop_time := 0.0
var _ground_left := 0.0
var _on_ground := false
var _warps := 0
var gliding := false
var _glider := Node3D.new()


func setup(game: GameSim, session: NetSession, orrun: CreatureView) -> void:
	sim = game
	net = session
	creature_view = orrun
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = HALF_HEIGHT * 2.0
	_capsule.shape = shape
	add_child(_capsule)
	floor_snap_length = 1.0
	floor_max_angle = deg_to_rad(52.0)
	_build_model()
	add_child(_model)
	camera.near = 0.15
	camera.far = 30000.0
	camera.fov = 70.0
	camera.top_level = true


func _ready() -> void:
	add_child(camera)
	camera.make_current()


func spawn(pos: DVec3, face: DVec3) -> void:
	upos = pos.copy()
	mode = "walk"
	velocity = Vector3.ZERO
	var up := up_vector()
	var want := face.sub(upos).to_v3()
	_align_capsule(up)
	var flat := want - up * want.dot(up)
	# Without a direction, for example at the target itself, face any way.
	heading = flat.normalized() if flat.length() > 0.01 else upos.tangent().to_v3()
	position = upos.sub(origin).to_v3() + up * HALF_HEIGHT
	# Stand up at once. A paused game takes no step that would do it.
	if is_inside_tree():
		_pose(up, heading, 1.0)


## Put the player back where a save left them, also on the Orrun or in the ship.
func restore(p: Dictionary, view: Dictionary) -> void:
	_warps = p.warps
	spawn(p.pos, sim.ship_pos)
	heading = view.heading
	pitch = view.pitch
	ride_local = view.ride
	if p.in_ship:
		mode = "ship"
		ship_velocity = Vector3.ZERO
		_model.visible = false
	elif view.mode == "ride" or view.mode == "climb":
		mode = "ride"
		ride_local.y = sim.creature.deck_height(ride_local.x, ride_local.z)
		upos = sim.creature.to_universe(ride_local)
		position = upos.sub(origin).to_v3() + up_vector() * HALF_HEIGHT


func state() -> Dictionary:
	return sim.players[net.local_id()]


## On the ground, or only just off it.
func is_grounded() -> bool:
	return _ground_left > 0.0


## How far the walk cycle is, in radians. A foot lands every half turn.
func walk_phase() -> float:
	return _walk_phase


func up_vector() -> Vector3:
	return upos.normalized().to_v3()


func rebase(new_origin: DVec3) -> void:
	var shift := origin.sub(new_origin).to_v3()
	position += shift
	origin = new_origin


func _build_model() -> void:
	var mat := LowPoly.material(1.2)
	_astronaut.position.y = -HALF_HEIGHT
	_model.add_child(_astronaut)
	var g := LowPoly.new()
	var cloth := Color(0.55, 0.85, 0.80)
	for side: float in [-1.0, 1.0]:
		g.tri(Vector3(0, 1.45, -0.4), Vector3(side * 2.3, 1.2, 0.5), Vector3(0, 1.4, 0.6), cloth, Vector3(0, 0, 0))
		# A strut from each hand to the wing.
		var grip := PlayerModel.GLIDE_GRIP * Vector3(side, 1, 1) - Vector3(0, HALF_HEIGHT, 0)
		g.tube(grip - Vector3(0, 0.08, 0), Vector3(side * 1.0, 1.29, 0.1), 0.035, 0.035, 4, Color(0.3, 0.2, 0.2))
	g.instance(mat, _glider)
	_glider.visible = false
	_model.add_child(_glider)


func step(dt: float, input: PlayerInput) -> void:
	var p := state()
	if p.warps != _warps:
		_warps = p.warps
		spawn(p.pos, sim.ship_pos)
	_look(input)
	if mode != "walk":
		gliding = false
		_swimming = false
	match mode:
		"walk":
			_walk(dt, input, p)
		"climb":
			_climb(dt, input, p)
		"ride":
			_ride(dt, input, p)
		"ship":
			_fly(dt, input, p)
	if p.in_ship and mode != "ship":
		mode = "ship"
		ship_velocity = Vector3.ZERO
	sim.report_motion(net.local_id(), upos.copy(), p.sprinting, mode == "climb", mode == "ride",
			heading if velocity.length() < 0.5 else _model.basis * Vector3.FORWARD, gliding,
			mode == "ride" and input.hold)


func _look(input: PlayerInput) -> void:
	var up := up_vector()
	heading = heading - up * heading.dot(up)
	if heading.length() < 0.01:
		heading = upos.tangent().to_v3()
	heading = heading.normalized().rotated(up, -input.look.x)
	pitch = clampf(pitch - input.look.y, -1.45, 1.45)


func _wish(input: PlayerInput) -> Vector3:
	var right := heading.cross(up_vector())
	return (heading * input.move.y + right * input.move.x).limit_length(1.0)


func _align_capsule(up: Vector3) -> void:
	_capsule.basis = Basis(Quaternion(Vector3.UP, up))


func _walk(dt: float, input: PlayerInput, p: Dictionary) -> void:
	var rules := sim.rules
	var up := up_vector()
	_align_capsule(up)
	up_direction = up
	var height := upos.length() - sim.planet.radius
	var swimming := height < -1.2 and sim.planet.height(upos.normalized()) < -1.2
	_swimming = swimming
	var mounted: bool = p.mounted
	# The animal does not swim.
	if mounted and swimming:
		net.request({"type": "dismount"})
	var wish := _wish(input)
	p.sprinting = input.sprint and wish.length() > 0.1 and p.stamina > 1.0 and not swimming \
			and not mounted
	var speed := float(rules.swim_speed) if swimming \
			else float(rules.run_speed) if p.sprinting else float(rules.walk_speed)
	if mounted:
		# The animal runs, not the player, so it takes no stamina.
		speed = float(sim.hoppers.config.ride_run_speed if input.sprint else sim.hoppers.config.ride_speed)
	var vertical := up * velocity.dot(up)
	var flat := velocity - vertical
	flat = flat.lerp(wish * speed, 1.0 - exp(-10.0 * dt))
	var gravity := float(sim.planet.config.gravity)
	var standing := _on_ground or is_on_floor()
	_ground_left = COYOTE_S if standing else maxf(0.0, _ground_left - dt)
	if swimming:
		vertical = up * swim_climb(height, input.jump, input.down, float(rules.swim_speed))
	elif standing:
		# A small push into the ground. A speed that points up, even by a rounding
		# error, stops the floor snap and throws the player into the air.
		vertical = -up * FLOOR_PRESS
	else:
		vertical -= up * gravity * dt
	if not swimming and input.jump_pressed and is_grounded():
		vertical = up * sqrt(2.0 * gravity * float(
				sim.hoppers.config.ride_jump_m if mounted else rules.jump_height_m))
		_ground_left = 0.0
	# Hold jump while falling to open the glider.
	gliding = input.jump and not swimming and not standing and velocity.dot(up) < -1.0 \
			and p.inventory.get("glider", 0) > 0 and not mounted
	if gliding:
		flat = flat.lerp(heading * sim.rule_for(net.local_id(), "glide_speed", "glide_speed"), 1.0 - exp(-3.0 * dt))
		vertical = -up * sim.rule_for(net.local_id(), "glide_sink", "glide_sink")
	velocity = flat + vertical
	_fall_speed = maxf(0.0, -velocity.dot(up))
	var jumping := velocity.dot(up) > 0.5
	move_and_slide()
	_sync_from_body()
	_stand_on_terrain(standing and not jumping and not swimming)
	if not standing and (_on_ground or is_on_floor()) and _fall_speed > sim.rule_for(net.local_id(), "safe_fall", "safe_fall_speed"):
		net.request({"type": "fall", "speed": _fall_speed})
	_walk_phase += flat.length() * dt * PlayerModel.phase_per_meter(p.sprinting)
	_pose(up, heading if flat.length() < 0.3 else flat.normalized(), dt)
	if input.hold and p.stamina > 5.0 and not mounted:
		_try_climb()


## Speed up (positive) or down in water. `height` is the height of the feet above
## sea level. Near the surface the player floats. Deeper, they rise slowly.
static func swim_climb(height: float, up: bool, down: bool, speed: float) -> float:
	if down:
		return -speed
	if up:
		return speed if height < -0.8 else clampf((-1.0 - height) * 3.0, -1.0, speed)
	if height > -2.0:
		return clampf((-1.0 - height) * 3.0, -1.0, speed)
	return 0.5


## The terrain is not a physics shape. The player stands on the same triangles
## that are drawn, which exist even before a chunk is loaded. Trunks and rocks
## still use physics. `follow` keeps the feet down on a slope.
func _stand_on_terrain(follow: bool) -> void:
	var up := up_vector()
	var ground: Dictionary = sim.planet.ground(upos.normalized(), ground_cells)
	var above := upos.length() - float(ground.radius)
	_on_ground = false
	if above > (SNAP_DOWN if follow else 0.02):
		return
	# A floor or stairs of a base holds the player above the terrain. Do not
	# pull them down into it.
	if above > 0.02 and _on_built():
		return
	var normal: Vector3 = ground.normal
	var steep := normal.angle_to(up) > floor_max_angle
	if steep and above > 0.0:
		return
	if steep:
		# Push straight out of the slope, so a cliff cannot be walked up.
		var out := normal * (-above * normal.dot(up))
		position += out
		velocity -= normal * minf(0.0, velocity.dot(normal))
	else:
		position -= up * above
		velocity -= up * velocity.dot(up)
		_on_ground = true
	_sync_from_body()


func _on_built() -> bool:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as Node
		if body != null and body.is_in_group("built") \
				and hit.get_normal().angle_to(up_vector()) <= floor_max_angle + 0.01:
			return true
	return false


func _sync_from_body() -> void:
	var feet := position - up_vector() * HALF_HEIGHT
	upos = origin.add_v3(feet)


func _try_climb() -> void:
	var leg := creature_view.nearest_leg(upos)
	var creature := sim.creature
	if leg[1] < 0 or leg[0] > float(creature.config.climb_range_m) \
			or creature.alarm_left > 0.0 or creature.shake_left > 0.0:
		return
	mode = "climb"
	_climb_from = creature.to_local(upos)
	_climb_to = creature_view.leg_top(leg[1])
	_climb_t = 0.0


func _climb(dt: float, input: PlayerInput, p: Dictionary) -> void:
	var creature := sim.creature
	p.sprinting = false
	if not input.hold or p.stamina <= 0.0 or creature.shake_left > 0.0:
		_fall_off()
		return
	_climb_t = minf(1.0, _climb_t + dt * sim.rule_for(net.local_id(), "climb_speed", "climb_speed") \
			/ _climb_from.distance_to(_climb_to))
	upos = creature.to_universe(_climb_from.lerp(_climb_to, _climb_t))
	_place(creature.body_basis().y, heading, dt)
	if _climb_t >= 1.0:
		mode = "ride"
		ride_local = _climb_to
		_hop = 0.0


func _ride(dt: float, input: PlayerInput, p: Dictionary) -> void:
	var creature := sim.creature
	var basis := creature.body_basis()
	var wish := basis.inverse() * _wish(input)
	p.sprinting = input.sprint and Vector2(wish.x, wish.z).length() > 0.1 and p.stamina > 1.0
	var speed := float(sim.rules.run_speed if p.sprinting else sim.rules.walk_speed)
	ride_local.x += wish.x * speed * dt
	ride_local.z += wish.z * speed * dt
	if input.jump_pressed and _hop == 0.0:
		_hop_speed = 4.8
		_hop = 0.001
		net.request({"type": "jump"})
	if _hop > 0.0:
		_hop_speed -= float(sim.planet.config.gravity) * dt
		_hop = maxf(0.0, _hop + _hop_speed * dt)
	ride_local.y = creature.deck_height(ride_local.x, ride_local.z) + _hop
	upos = creature.to_universe(ride_local)
	var grabbing: bool = input.hold and p.stamina > 0.0
	if (creature.shake_left > 0.0 and not grabbing) or not creature.on_deck(ride_local.x, ride_local.z):
		_fall_off()
		return
	_ride_speed = Vector2(wish.x, wish.z).length() * speed
	_walk_phase += _ride_speed * dt * PlayerModel.phase_per_meter(p.sprinting)
	var face := basis * Vector3(wish.x, 0, wish.z)
	_place(basis.y, heading if face.length() < 0.1 else face.normalized(), dt)


func _fall_off() -> void:
	mode = "walk"
	var up := up_vector()
	position = upos.sub(origin).to_v3() + up * HALF_HEIGHT
	velocity = sim.creature.body_basis().x * signf(ride_local.x) * 3.0


func _fly(dt: float, input: PlayerInput, p: Dictionary) -> void:
	var up := up_vector()
	p.sprinting = false
	var right := heading.cross(up)
	ship_forward = heading.rotated(right.normalized(), pitch)
	var wish := ship_forward * input.move.y + right * input.move.x
	wish += up * (float(input.jump) - float(input.down))
	var result := Flight.step(sim.planet, sim.ship_flight(), upos, ship_velocity, wish, dt)
	upos = result.pos
	ship_velocity = result.velocity
	position = upos.sub(origin).to_v3() + up * HALF_HEIGHT
	sim.ship_pos = upos.copy()
	_model.visible = false


## Put the body at `upos` without physics (climbing and riding).
func _place(up: Vector3, face: Vector3, dt: float) -> void:
	velocity = Vector3.ZERO
	position = upos.sub(origin).to_v3() + up * HALF_HEIGHT
	_pose(up, face, dt)


func leave_ship() -> void:
	mode = "walk"
	var side := heading.cross(up_vector()).normalized()
	upos = sim.planet.surface_point(upos.add_v3(side * 7.0).normalized(), 0.3)
	position = upos.sub(origin).to_v3() + up_vector() * HALF_HEIGHT
	velocity = Vector3.ZERO


func _pose(up: Vector3, face: Vector3, dt: float) -> void:
	_model.visible = not first_person
	_glider.visible = gliding
	face = face - up * face.dot(up)
	if face.length() < 0.01:
		face = heading
	var target := Basis(face.normalized().cross(up), up, -face.normalized()).orthonormalized()
	_model.basis = _model.basis.orthonormalized().slerp(target, minf(1.0, dt * 12.0))
	var speed := (velocity - up * velocity.dot(up)).length()
	if mode == "ride":
		speed = _ride_speed
	var mounted: bool = state().mounted and mode == "walk"
	_draw_mount(dt, mounted, speed)
	_astronaut.animate(dt, "mount" if mounted else mode, speed, state().sprinting, is_grounded(),
			gliding, _swimming, _walk_phase, _climb_t)


func _draw_mount(dt: float, mounted: bool, speed: float) -> void:
	if mounted and _mount == null:
		_mount = HopperView.make()
		_model.add_child(_mount)
	elif not mounted and _mount != null:
		_mount.queue_free()
		_mount = null
	var lift := 0.0
	if mounted:
		_hop_time += dt
		var hop := HopperView.hop_height(_hop_time, speed > 0.5 and is_grounded())
		_mount.position.y = -HALF_HEIGHT + hop
		lift = HopperView.SEAT_M + hop
	_astronaut.position.y = -HALF_HEIGHT + lift


func update_camera() -> void:
	var up := up_vector()
	var right := heading.cross(up).normalized()
	var look := heading.rotated(right, pitch)
	var target := upos.sub(origin).to_v3() + up * 1.6
	var distance := 0.0 if first_person else 6.0
	if mode == "walk" and state().mounted:
		distance = 0.0 if first_person else 7.5
		target += up * HopperView.SEAT_M
	if mode == "ship":
		target = upos.sub(origin).to_v3() + up * 3.0
		distance = 0.0 if first_person else 18.0
	elif mode != "walk" and not first_person:
		distance = 10.0
		target += up * 1.0
	var pos := target - look * distance + (up * 0.15 * distance)
	var u := origin.add_v3(pos)
	if mode != "ride" and sim.planet.altitude(u) < 0.6:
		pos = sim.planet.surface_point(u.normalized(), 0.6).sub(origin).to_v3()
	if mode == "walk" and not first_person:
		var free := before_trunk(get_world_3d().direct_space_state, target, pos)
		# A close camera goes up a little, so that the body does not fill the screen.
		pos = free + up * minf(0.4, pos.distance_to(free) * 0.1)
	# The camera of a diver stays under the water with them.
	if mode == "walk" and sim.is_diving(state()):
		var over := origin.add_v3(pos).length() - sim.planet.radius + 0.4
		if over > 0.0:
			pos -= up * over
	camera.global_position = pos
	camera.look_at(target if not first_person and sim.is_diving(state()) else pos + look, up)
	# The head and the body of a rider must stay in view.
	var body := upos.sub(origin).to_v3()
	creature_view.clear_view(pos, [body + up * 0.6, body + up * 1.6] if mode == "ride" else [])


## Where the camera can stand: in front of a trunk that is between it and the
## player, not behind it.
static func before_trunk(space: PhysicsDirectSpaceState3D, target: Vector3, pos: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(target, pos, PlanetView.TRUNK_LAYER)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return pos
	var line := pos - target
	var reach := maxf(0.6, target.distance_to(hit.position) - 0.4)
	return target + line.normalized() * minf(reach, line.length())


## Ship orientation for drawing: nose along the flight direction.
func ship_basis() -> Basis:
	var up := up_vector()
	var right := heading.cross(up).normalized()
	var forward := heading.rotated(right, clampf(pitch, -0.6, 0.6))
	return Basis(forward.cross(right.cross(forward).normalized()), right.cross(forward).normalized(), -forward).orthonormalized()
