class_name PlayerModel
extends Node3D
## The astronaut: a rigged model with a helmet made in code. Walk and run follow
## the game's walk phase, so the feet keep time with the footstep sounds.
## Feet are at the origin and the model faces -Z.

const SCENE := preload("res://assets/models/astronaut.glb")
const HEIGHT := 1.8
const PREFIX := "CharacterArmature|"
## Below this speed the player stands still.
const STILL_SPEED := 0.5
## The model's left side is -X and its right side is +X.
const SIDES: Array[float] = [-1.0, 1.0]

var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _body := Node3D.new()
var _clip := ""
var _neck := -1
var _arms: Array[int] = []
var _legs: Array[int] = []
var _land_left := 0.0
var _was_air := false


## The animation that fits what the player does.
static func pick(mode: String, speed: float, sprinting: bool, grounded: bool,
		gliding: bool, swimming: bool) -> String:
	if mode == "climb":
		return "Jump_Idle"
	if swimming:
		return "Walk"
	if gliding or (mode == "walk" and not grounded):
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
	_arms = [_skeleton.find_bone("UpperArm.L"), _skeleton.find_bone("UpperArm.R")]
	_legs = [_skeleton.find_bone("UpperLeg.L"), _skeleton.find_bone("UpperLeg.R")]
	# The model faces +Z and its size is not in meters.
	scene.rotation.y = PI
	scene.scale = Vector3.ONE * _fit_scale()
	for clip in ["Idle", "Walk", "Run", "Jump_Idle"]:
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
	if clip != _clip:
		_clip = clip
		_anim.play(PREFIX + clip, 0.2)
	if clip == "Walk" or clip == "Run":
		# One cycle is two steps, and a step is half a turn of the walk phase.
		var length := _anim.get_animation(PREFIX + clip).length
		_anim.seek(fposmod(walk_phase / TAU * length - dt, length), false)
	_anim.advance(dt)
	_skeleton.set_bone_pose_scale(_neck, Vector3.ONE * 0.01)
	var lean := -0.9 if gliding else -1.1 if swimming else 0.0
	_body.rotation.x = lerp_angle(_body.rotation.x, lean, minf(1.0, dt * 8.0))
	# Lean around the hips, not the feet.
	_body.position = Vector3(0, 0.9, 0) - _body.basis * Vector3(0, 0.9, 0)
	if gliding:
		for i in 2:
			_aim(_arms[i], Vector3(SIDES[i], 0.15, 0.0))
	elif mode == "climb":
		var reach := sin(climb_t * 90.0)
		for i in 2:
			var up := 0.5 + 0.5 * reach * SIDES[i]
			_aim(_arms[i], Vector3(SIDES[i] * 0.35, 0.3 + up, -0.5))
			_aim(_legs[i], Vector3(SIDES[i] * 0.15, -1.0, -1.0 * (1.0 - up)))


## Point a limb bone along a direction of the body, on top of the animation.
func _aim(bone: int, direction: Vector3) -> void:
	var to_body := _body.global_transform.affine_inverse() * _skeleton.global_transform
	var child := _skeleton.get_bone_children(bone)[0]
	var from := to_body * _skeleton.get_bone_global_pose(bone).origin
	var along := (to_body * _skeleton.get_bone_global_pose(child).origin - from).normalized()
	var turn := Basis(Quaternion(along, direction.normalized()))
	var frame := (to_body.basis \
			* _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis).orthonormalized()
	var local := (frame.inverse() * turn * frame).get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(bone, local * _skeleton.get_bone_pose_rotation(bone))


## The direction a limb points now, in body axes. For tests.
func limb_direction(bone_name: String) -> Vector3:
	var bone := _skeleton.find_bone(bone_name)
	var to_body := _body.global_transform.affine_inverse() * _skeleton.global_transform
	var child := _skeleton.get_bone_children(bone)[0]
	return (to_body * _skeleton.get_bone_global_pose(child).origin
			- to_body * _skeleton.get_bone_global_pose(bone).origin).normalized()
