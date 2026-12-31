class_name PlayerModel
extends Node3D
## The astronaut: a rigged model with a helmet made in code. The steps of walk and
## run are made in code from the game's walk phase, so a planted foot stays on its
## spot and keeps time with the footstep sounds. The pack's own walk and run made
## the feet slide. Feet are at the origin and the model faces -Z.

const SCENE := preload("res://assets/models/astronaut.glb")
const HEIGHT := 1.8
const PREFIX := "CharacterArmature|"
## Below this speed the player stands still.
const STILL_SPEED := 0.5
## The model's left side is -X and its right side is +X.
const SIDES: Array[float] = [-1.0, 1.0]
const SIDE_NAMES: Array[String] = ["L", "R"]
## Meters of ground in one walk cycle and one run cycle. Each foot is planted for
## 56% of a walk, so one foot is always down. A run has both feet in the air.
const WALK_CYCLE_M := 1.25
const RUN_CYCLE_M := TAU / 2.2
## How far a planted foot goes back under the body. The legs are short.
const WALK_STANCE_M := 0.70
const RUN_STANCE_M := 0.62
const GLOVE_SCALE := 0.65
## Where the middle of a step is, behind the origin.
const STEP_MIDDLE_Z := 0.17
## Where the hands hold the glider, on the right side.
const GLIDE_GRIP := Vector3(0.52, 1.55, -0.38)

var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _body := Node3D.new()
var _clip := ""
var _neck := -1
var _fingers: Array[int] = []
## For each side: [upper, lower, end] bones of an arm, and of a leg.
var _arms: Array[Array] = []
var _legs: Array[Array] = []
## The wrist and ankle, in the space of the lower bone.
var _wrists: Array[Vector3] = []
var _ankles: Array[Vector3] = []
var _hips := -1
var _waist := -1
var _gait := 0.0
var _land_left := 0.0
var _was_air := false


## How far the walk phase goes per meter. A foot lands every half turn.
static func phase_per_meter(running: bool) -> float:
	return TAU / (RUN_CYCLE_M if running else WALK_CYCLE_M)


## The animation that fits what the player does.
static func pick(mode: String, speed: float, sprinting: bool, grounded: bool,
		gliding: bool, swimming: bool) -> String:
	# Climbing and gliding pose the limbs in code, on top of the idle pose. The
	# jump clips lift the whole body, which would stretch the legs.
	if mode == "climb" or mode == "mount" or gliding:
		return "Idle"
	if swimming:
		return "Walk"
	if mode == "walk" and not grounded:
		return "Jump_Idle"
	if speed < STILL_SPEED:
		return "Idle"
	return "Run" if sprinting else "Walk"


func _ready() -> void:
	add_child(_body)
	var scene: Node3D = SCENE.instantiate()
	_body.add_child(scene)
	var pistol := scene.find_child("Pistol", true, false) as Node3D
	if pistol != null:
		pistol.visible = false
	_anim = scene.find_child("AnimationPlayer", true, false)
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_skeleton = scene.find_children("*", "Skeleton3D", true, false)[0]
	_neck = _skeleton.find_bone("Neck")
	for side in SIDE_NAMES:
		for finger: String in ["Thumb1.", "Index1.", "Middle1.", "Pinky1."]:
			_fingers.append(_skeleton.find_bone(finger + side))
	_hips = _skeleton.find_bone("Body")
	_waist = _skeleton.find_bone("Abdomen")
	for side in SIDE_NAMES:
		_arms.append(_limb("UpperArm." + side, "LowerArm." + side, "Middle1." + side))
		# The boot hangs from its own bone, not from the leg.
		_legs.append(_limb("UpperLeg." + side, "LowerLeg." + side, "Foot." + side))
	for i in 2:
		_wrists.append(_end_in(_arms[i]))
		_ankles.append(_end_in(_legs[i]))
	# The model faces +Z and its size is not in meters.
	scene.rotation.y = PI
	scene.scale = Vector3.ONE * _fit_scale()
	for clip in ["Idle", "Walk", "Jump_Idle"]:
		_anim.get_animation(PREFIX + clip).loop_mode = Animation.LOOP_LINEAR
	_add_helmet()
	animate(0.0, "walk", 0.0, false, true, false, false, 0.0, 0.0)


## The scale that makes the neck of the model sit at shoulder height.
func _fit_scale() -> float:
	var neck := _skeleton.global_transform * _skeleton.get_bone_global_rest(_neck)
	var in_model := global_transform.affine_inverse() * neck
	return HEIGHT * 0.74 / maxf(0.01, in_model.origin.y)


## The pack has animal heads. A helmet with a dark visor replaces them.
func _add_helmet() -> void:
	var at := BoneAttachment3D.new()
	_skeleton.add_child(at)
	at.bone_name = "Torso"
	var helmet := Node3D.new()
	at.add_child(helmet)
	var m := LowPoly.new()
	var centre := Vector3(0, HEIGHT - 0.27, 0)
	m.blob(centre, Vector3(0.27, 0.27, 0.27), Color(0.90, 0.90, 0.92))
	m.blob(centre + Vector3(0, 0.0, -0.13), Vector3(0.21, 0.15, 0.17), Color(0.16, 0.34, 0.45, 0.3))
	m.blob(Vector3(0, 1.15, 0.28), Vector3(0.24, 0.30, 0.15), Color(0.92, 0.60, 0.24))
	m.instance(LowPoly.material(1.2), helmet)
	# Place the helmet in model space, then let the bone carry it.
	var bone := _skeleton.global_transform * _skeleton.get_bone_global_rest(at.bone_idx)
	helmet.transform = bone.affine_inverse() * global_transform
	# Two air tanks and a lamp on the pack.
	var pack := LowPoly.new()
	for side: float in SIDES:
		pack.tube(Vector3(side * 0.13, 0.95, 0.40), Vector3(side * 0.13, 1.34, 0.40), 0.07, 0.07, 6,
				Color(0.55, 0.58, 0.66))
	pack.blob(Vector3(0, 1.42, 0.36), Vector3(0.05, 0.05, 0.05), Color(0.45, 0.95, 0.90, 0.2), 5, 3)
	pack.instance(LowPoly.material(1.2), helmet)
	for side in SIDE_NAMES:
		_add_pad("UpperArm." + side, Vector3(0.11, 0.09, 0.11), Color(0.92, 0.60, 0.24))
		_add_pad("LowerLeg." + side, Vector3(0.09, 0.09, 0.09), Color(0.55, 0.58, 0.66))


## A plate on the joint at the start of a bone, such as a shoulder or a knee.
func _add_pad(bone_name: String, size: Vector3, color: Color) -> void:
	var at := BoneAttachment3D.new()
	_skeleton.add_child(at)
	at.bone_name = bone_name
	var pad := Node3D.new()
	at.add_child(pad)
	var bone := _skeleton.global_transform * _skeleton.get_bone_global_rest(at.bone_idx)
	var joint := global_transform.affine_inverse() * bone.origin
	var m := LowPoly.new()
	m.blob(joint, size, color, 6, 3)
	m.instance(LowPoly.material(1.0), pad)
	pad.transform = bone.affine_inverse() * global_transform


func animate(dt: float, mode: String, speed: float, sprinting: bool, grounded: bool,
		gliding: bool, swimming: bool, walk_phase: float, climb_t: float) -> void:
	var clip := pick(mode, speed, sprinting, grounded, gliding, swimming)
	var air := mode == "walk" and not grounded and not swimming
	if _was_air and not air:
		_land_left = 0.2
	_was_air = air
	_land_left = maxf(0.0, _land_left - dt)
	if _land_left > 0.0 and clip == "Idle":
		clip = "Jump_Land"
	# Walk and run start from the upright idle pose. Swimming uses the pack's walk.
	var stepping := (clip == "Walk" or clip == "Run") and not swimming
	var base := "Idle" if stepping else clip
	if base != _clip:
		_clip = base
		_anim.play(PREFIX + base, 0.2)
	# Bones that no animation moves would keep the last pose set here.
	_skeleton.reset_bone_poses()
	_anim.advance(dt)
	_skeleton.set_bone_pose_scale(_neck, Vector3.ONE * 0.01)
	# The pack's gloves are very large. They hung to the knees.
	for finger in _fingers:
		_skeleton.set_bone_pose_scale(finger, Vector3.ONE * GLOVE_SCALE)
	var lean := -0.35 if gliding else -1.1 if swimming else 0.0
	_body.rotation.x = lerp_angle(_body.rotation.x, lean, minf(1.0, dt * 8.0))
	# Lean around the hips, not the feet.
	_body.position = Vector3(0, 0.9, 0) - _body.basis * Vector3(0, 0.9, 0)
	_gait = move_toward(_gait, 1.0 if stepping else 0.0, dt * 8.0) if mode != "climb" else 0.0
	if _gait > 0.0:
		_step_legs(walk_phase / TAU, clip == "Run")
	if gliding:
		for i in 2:
			_reach(_arms[i], _wrists[i], GLIDE_GRIP * Vector3(SIDES[i], 1, 1), Vector3(SIDES[i], -1, 0.3))
			# The legs hang back a little.
			var foot := Vector3(SIDES[i] * 0.24, 0.14 + 0.06 * i, 0.42)
			_reach(_legs[i], _ankles[i], foot, Vector3(0, 0, -1))
			_place_foot(_legs[i], foot)
	elif mode == "mount":
		# Sit: the legs go down the sides, and the hands hold the neck.
		for i in 2:
			var foot := Vector3(SIDES[i] * 0.55, 0.35, -0.15)
			_reach(_legs[i], _ankles[i], foot, Vector3(SIDES[i], 0, -1))
			_place_foot(_legs[i], foot)
			_reach(_arms[i], _wrists[i], Vector3(SIDES[i] * 0.18, 0.95, -0.45), Vector3(SIDES[i], -0.5, 0.2))
	elif mode == "climb":
		var swing := sin(climb_t * 90.0)
		for i in 2:
			var up := 0.5 + 0.5 * swing * SIDES[i]
			_reach(_arms[i], _wrists[i], Vector3(SIDES[i] * 0.4, 1.35 + 0.55 * up, -0.45),
					Vector3(SIDES[i], -0.3, 0.2))
			var foot := Vector3(SIDES[i] * 0.3, 0.06 + 0.34 * (1.0 - up), -0.12)
			_reach(_legs[i], _ankles[i], foot, Vector3(SIDES[i] * 0.7, 0, -1))
			_place_foot(_legs[i], foot)


## Both legs and arms for a point in the walk cycle, `cycle` in turns.
func _step_legs(cycle: float, running: bool) -> void:
	var length := RUN_CYCLE_M if running else WALK_CYCLE_M
	var stance := RUN_STANCE_M if running else WALK_STANCE_M
	var duty := stance / length
	# The hips bob twice a cycle. In a run they ride a little higher.
	var bob := (0.07 if running else 0.025) * absf(sin(cycle * TAU))
	_lift_hips(((0.02 if running else 0.0) + bob) * _gait)
	_skeleton.set_bone_pose_rotation(_waist, _skeleton.get_bone_pose_rotation(_waist)
			* Quaternion(Vector3.RIGHT, (0.16 if running else 0.04) * _gait))
	for i in 2:
		var u := fposmod(cycle - 0.5 * i, 1.0)
		var rest := _rest_position(_legs[i][2])
		var foot := Vector3(rest.x * 0.85, rest.y, 0)
		if u < duty:
			# Planted: it goes back exactly as far as the body goes forward.
			foot.z = STEP_MIDDLE_Z - stance * 0.5 + u * length
		else:
			var s := (u - duty) / (1.0 - duty)
			foot.z = STEP_MIDDLE_Z + stance * (0.5 - smoothstep(0.0, 1.0, s))
			foot.y += (0.34 if running else 0.14) * sin(PI * s)
		foot = rest.lerp(foot, _gait)
		_reach(_legs[i], _ankles[i], foot, Vector3(SIDES[i] * 0.1, 0, -1))
		_place_foot(_legs[i], foot)
		# An arm swings forward with the leg of the other side.
		var swing := cos(cycle * TAU) * -SIDES[i] * _gait
		var upper := Vector3(SIDES[i] * 0.4, -1.0, swing * (0.9 if running else 0.65))
		var lower := Vector3(SIDES[i] * 0.15, -0.2, -1.0) if running \
				else Vector3(SIDES[i] * 0.2, -0.75, -0.65 + swing * 0.5)
		_aim(_arms[i][0], _rest_offset(_arms[i][0], _arms[i][1]), upper)
		_aim(_arms[i][1], _wrists[i], lower)


func _limb(upper: String, lower: String, end: String) -> Array:
	return [_skeleton.find_bone(upper), _skeleton.find_bone(lower), _skeleton.find_bone(end)]


## The end of a limb in the space of its lower bone, from the rest pose.
func _end_in(limb: Array) -> Vector3:
	return _rest_offset(limb[1], limb[2])


func _rest_offset(bone: int, to: int) -> Vector3:
	return _skeleton.get_bone_global_rest(bone).affine_inverse() \
			* _skeleton.get_bone_global_rest(to).origin


## From skeleton space to this node, so that a leaning body does not move targets.
func _to_model() -> Transform3D:
	return global_transform.affine_inverse() * _skeleton.global_transform


func _rest_position(bone: int) -> Vector3:
	var rest := _skeleton.get_bone_global_rest(bone).origin
	return _body.transform.affine_inverse() * (_to_model() * rest)


func _joint(bone: int, local: Vector3 = Vector3.ZERO) -> Vector3:
	return _to_model() * (_skeleton.get_bone_global_pose(bone) * local)


func _lift_hips(meters: float) -> void:
	var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(_hips))
	var up := (_to_model() * parent).basis.inverse() * Vector3(0, meters, 0)
	_skeleton.set_bone_pose_position(_hips, _skeleton.get_bone_pose_position(_hips) + up)


## Bend a two-bone limb so that its end is at `target`, in this node's space.
## `pole` is the direction in which the knee or elbow points.
func _reach(limb: Array, end: Vector3, target: Vector3, pole: Vector3) -> void:
	var start := _joint(limb[0])
	var a := start.distance_to(_joint(limb[1]))
	var b := _joint(limb[1]).distance_to(_joint(limb[1], end))
	var to := target - start
	var d := clampf(to.length(), absf(a - b) + 0.001, a + b - 0.001)
	var along := to.normalized()
	var side := (pole - along * pole.dot(along)).normalized()
	var angle := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	_aim(limb[0], _rest_offset(limb[0], limb[1]), along * cos(angle) + side * sin(angle))
	_aim(limb[1], end, start + along * d - _joint(limb[1]))


## The boot is not part of the leg chain, so it moves to the ankle target itself.
func _place_foot(limb: Array, target: Vector3) -> void:
	var foot: int = limb[2]
	var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(foot))
	var in_skeleton := _to_model().affine_inverse() * target
	_skeleton.set_bone_pose_position(foot, parent.affine_inverse() * in_skeleton)


## Turn a bone so that `end`, a point in its space, lies along `direction`.
func _aim(bone: int, end: Vector3, direction: Vector3) -> void:
	var to_model := _to_model()
	var along := (_joint(bone, end) - _joint(bone)).normalized()
	var turn := Basis(Quaternion(along, direction.normalized()))
	var frame := (to_model.basis \
			* _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis).orthonormalized()
	var local := (frame.inverse() * turn * frame).get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(bone, local * _skeleton.get_bone_pose_rotation(bone))


## Where a joint is now, in this node's space. For tests.
func joint_position(bone_name: String) -> Vector3:
	return _joint(_skeleton.find_bone(bone_name))


## The direction a limb points now, in body axes. For tests.
func limb_direction(bone_name: String) -> Vector3:
	var bone := _skeleton.find_bone(bone_name)
	var child := _skeleton.get_bone_children(bone)[0]
	return (_joint(child) - _joint(bone)).normalized()
