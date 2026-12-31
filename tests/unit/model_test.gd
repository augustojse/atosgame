extends "res://tests/test_case.gd"


func test_each_state_has_a_fitting_animation() -> void:
	check(PlayerModel.pick("walk", 0.0, false, true, false, false) == "Idle", "standing still")
	check(PlayerModel.pick("walk", 4.0, false, true, false, false) == "Walk", "walking")
	check(PlayerModel.pick("walk", 9.0, true, true, false, false) == "Run", "sprinting")
	check(PlayerModel.pick("walk", 4.0, false, false, false, false) == "Jump_Idle", "in the air")
	check(PlayerModel.pick("walk", 8.0, false, false, true, false) == "Jump_Idle", "gliding")
	check(PlayerModel.pick("climb", 0.0, false, false, false, false) == "Jump_Idle", "climbing")


func _model() -> PlayerModel:
	var model := PlayerModel.new()
	tree.root.add_child(model)
	return model


func _play(model: PlayerModel, mode: String, speed: float, gliding: bool, phase: float) -> void:
	for i in 30:
		model.animate(1.0 / 60.0, mode, speed, false, mode == "walk" and not gliding,
				gliding, false, phase, 0.0)


func test_climbing_raises_the_arms_and_gliding_spreads_them() -> void:
	var model := _model()
	_play(model, "walk", 0.0, false, 0.0)
	check(model.limb_direction("UpperArm.L").y < 0.0, "an arm hangs down at rest")
	_play(model, "climb", 0.0, false, 0.0)
	for bone: String in ["UpperArm.L", "UpperArm.R"]:
		check(model.limb_direction(bone).y > 0.4, "%s points %s when climbing" % [bone, model.limb_direction(bone)])
	_play(model, "walk", 8.0, true, 0.0)
	check(model.limb_direction("UpperArm.L").x < -0.9, "left arm out, %s" % model.limb_direction("UpperArm.L"))
	check(model.limb_direction("UpperArm.R").x > 0.9, "right arm out, %s" % model.limb_direction("UpperArm.R"))
	model.free()


func test_the_legs_follow_the_walk_phase() -> void:
	var model := _model()
	_play(model, "walk", 4.0, false, 0.0)
	var first := model.limb_direction("UpperLeg.L")
	_play(model, "walk", 4.0, false, PI)
	var second := model.limb_direction("UpperLeg.L")
	check(first.angle_to(second) > 0.3, "the leg moved from %s to %s" % [first, second])
	_play(model, "walk", 4.0, false, 0.0)
	check(first.angle_to(model.limb_direction("UpperLeg.L")) < 0.05, "the same phase gives the same step")
	model.free()
