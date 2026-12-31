class_name PlayerInput
extends RefCounted
## One frame of player intent. The keyboard, a gamepad or a test bot fill it.

## x = strafe right, y = forward.
var move := Vector2.ZERO
var look := Vector2.ZERO
var jump := false
var jump_pressed := false
var down := false
var sprint := false
var hold := false
var use_pressed := false
