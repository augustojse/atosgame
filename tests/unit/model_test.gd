extends "res://tests/test_case.gd"


func test_each_state_has_a_fitting_animation() -> void:
	check(PlayerModel.pick("walk", 0.0, false, true, false, false) == "Idle", "standing still")
	check(PlayerModel.pick("walk", 4.0, false, true, false, false) == "Walk", "walking")
	check(PlayerModel.pick("walk", 9.0, true, true, false, false) == "Run", "sprinting")
	check(PlayerModel.pick("walk", 4.0, false, false, false, false) == "Jump_Idle", "in the air")
	check(PlayerModel.pick("walk", 8.0, false, false, true, false) == "Idle", "gliding")
	check(PlayerModel.pick("climb", 0.0, false, false, false, false) == "Idle", "climbing")


func _model() -> PlayerModel:
	var model := PlayerModel.new()
	tree.root.add_child(model)
	return model


func _play(model: PlayerModel, mode: String, speed: float, gliding: bool, phase: float) -> void:
	for i in 30:
		model.animate(1.0 / 60.0, mode, speed, false, mode == "walk" and not gliding,
				gliding, false, phase, 0.0)


func test_climbing_raises_the_arms() -> void:
	var model := _model()
	_play(model, "walk", 0.0, false, 0.0)
	check(model.limb_direction("UpperArm.L").y < 0.0, "an arm hangs down at rest")
	_play(model, "climb", 0.0, false, 0.0)
	for bone: String in ["UpperArm.L", "UpperArm.R"]:
		var hand := model.joint_position(bone.replace("UpperArm", "Middle1")).y
		check(hand > model.joint_position(bone).y, "the hand of %s is at %.2f m" % [bone, hand])
	model.free()


func test_the_legs_follow_the_walk_phase() -> void:
	var model := _model()
	_play(model, "walk", 4.0, false, 0.0)
	var left := model.joint_position("Foot.L")
	var right := model.joint_position("Foot.R")
	check(left.z < right.z - 0.2, "the left foot leads: %s and %s" % [left, right])
	_play(model, "walk", 4.0, false, PI)
	check(model.joint_position("Foot.R").z < model.joint_position("Foot.L").z - 0.2, "then the right foot")
	_play(model, "walk", 4.0, false, 0.0)
	check(left.distance_to(model.joint_position("Foot.L")) < 0.02, "the same phase gives the same step")
	model.free()


## Move the model as the game does and watch a boot in the world. While it is
## near the ground it must not slide.
func _planted_speed(speed: float, running: bool) -> Array:
	var model := _model()
	var dt := 1.0 / 120.0
	var phase := 0.0
	var travelled := 0.0
	var last: Variant = null
	var worst := 0.0
	var planted := 0
	for i in 600:
		phase += speed * dt * PlayerModel.phase_per_meter(running)
		travelled += speed * dt
		model.animate(dt, "walk", speed, running, true, false, false, phase, 0.0)
		var boot := model.joint_position("Foot.L")
		# The model faces -Z, so forward travel is along -Z.
		var world := boot.z - travelled
		# The ankle is 0.03 m above the sole.
		var down := i > 60 and boot.y < 0.0305
		if down and last != null:
			worst = maxf(worst, absf(world - float(last)) / dt)
			planted += 1
		last = world if down else null
	model.free()
	return [worst, planted]


func test_a_planted_foot_does_not_slide() -> void:
	for gait: Array in [[4.0, false], [7.0, true], [1.5, false]]:
		var result := _planted_speed(gait[0], gait[1])
		check(result[1] > 40, "%d planted frames at %.1f m/s" % [result[1], gait[0]])
		check(result[0] < 0.25, "a planted foot moves %.2f m/s at %.1f m/s" % [result[0], gait[0]])


func test_the_boots_move_in_a_climb() -> void:
	var model := _model()
	for i in 30:
		model.animate(1.0 / 60.0, "climb", 0.0, false, false, false, false, 0.0, PI / 180.0)
	var first := model.joint_position("Foot.L").y
	var other := model.joint_position("Foot.R").y
	model.animate(1.0 / 60.0, "climb", 0.0, false, false, false, false, 0.0, -PI / 180.0)
	check(absf(model.joint_position("Foot.L").y - first) > 0.2, "the left boot moved")
	check(absf(first - other) > 0.2, "one boot is higher than the other")
	model.free()


func test_the_hands_hold_the_glider() -> void:
	var model := _model()
	_play(model, "walk", 8.0, true, 0.0)
	for side: Array in [["Middle1.L", -1.0], ["Middle1.R", 1.0]]:
		var grip: Vector3 = PlayerModel.GLIDE_GRIP * Vector3(side[1], 1, 1)
		var off := model.joint_position(side[0]).distance_to(grip)
		check(off < 0.12, "%s is %.2f m from its grip" % [side[0], off])
	model.free()


## The part of a gait cycle in which each foot, and at least one foot, is down.
func _ground_contact(speed: float, running: bool) -> Array:
	var model := _model()
	var dt := 1.0 / 120.0
	var phase := 0.0
	var left := 0
	var right := 0
	var any := 0
	var total := 0
	for i in 600:
		phase += speed * dt * PlayerModel.phase_per_meter(running)
		model.animate(dt, "walk", speed, running, true, false, false, phase, 0.0)
		if i <= 60:
			continue
		var l := model.joint_position("Foot.L").y < 0.0305
		var r := model.joint_position("Foot.R").y < 0.0305
		left += int(l)
		right += int(r)
		any += int(l or r)
		total += 1
	model.free()
	return [left / float(total), right / float(total), any / float(total)]


func test_a_walk_always_has_a_foot_on_the_ground() -> void:
	var walk := _ground_contact(3.0, false)
	check(walk[0] > 0.5 and walk[1] > 0.5, "each foot is down %.0f%% and %.0f%% of a walk" % [walk[0] * 100, walk[1] * 100])
	check(walk[2] > 0.99, "a foot is down %.0f%% of a walk" % (walk[2] * 100))
	var run := _ground_contact(7.0, true)
	check(run[2] > 0.3 and run[2] < 0.7, "a run has both feet in the air: %.0f%% down" % (run[2] * 100))
