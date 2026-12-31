class_name Tutorial
extends RefCounted
## Short first steps. Each one goes away when the player does it.

const WALK_M := 8.0
const LOOK_RAD := 1.5
const STEPS := ["move", "look", "jump", "gather", "menu"]

var step := 0
var _walked := 0.0
var _looked := 0.0


func is_done() -> bool:
	return step >= STEPS.size()


## Give what happened in one physics step.
func watch(walked_m: float, looked_rad: float, jumped: bool, has_items: bool, has_cutter: bool) -> void:
	if is_done():
		return
	_walked += walked_m
	_looked += absf(looked_rad)
	var done: bool = {
		"move": _walked >= WALK_M,
		"look": _looked >= LOOK_RAD,
		"jump": jumped,
		"gather": has_items,
		"menu": has_cutter,
	}[STEPS[step]]
	if done:
		step += 1


func text(pad: bool) -> String:
	if is_done():
		return ""
	match STEPS[step]:
		"move":
			return "Move with %s." % ("the left stick" if pad else "W A S D")
		"look":
			return "Look around with %s." % ("the right stick" if pad else "the mouse")
		"jump":
			return "Press %s to jump." % Controls.label("jump", pad)
		"gather":
			return "Go to a small plant or a stone. Press %s to gather it." % Controls.label("use", pad)
	return "Gather 3 stone and 4 fiber. %s to make a cutter." \
			% ("Press Start, then Make," if pad else "Press 1")
