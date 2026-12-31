class_name FrameLog
extends RefCounted
## What the game did in one frame, so that a slow frame has a cause. The game
## adds times and counts; the benchmark reads `last` when a frame was slow.

static var last: Dictionary = {}
static var _now: Dictionary = {}


static func add(key: String, amount: float) -> void:
	_now[key] = _now.get(key, 0.0) + amount


## Add the milliseconds since `start_usec`, and return the time now.
static func time(key: String, start_usec: int) -> int:
	var now := Time.get_ticks_usec()
	add(key, (now - start_usec) / 1000.0)
	return now


## Work done after the last complete frame, such as this frame's physics tick.
static func pending() -> Dictionary:
	return _now


static func end_frame() -> void:
	last = _now
	_now = {}
