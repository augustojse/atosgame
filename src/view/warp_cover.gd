class_name WarpCover
extends Control
## Stars that streak out from the middle of the screen. It covers the screen
## while the world at the end of a flight is built.

const STREAKS := 220

var _time := 0.0
var _streaks: Array = []  # [angle, start 0..1, speed, color]


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in STREAKS:
		_streaks.append([rng.randf() * TAU, rng.randf(), rng.randf_range(0.35, 0.9),
				Color(0.55, 0.75, 1.0).lerp(Color(0.9, 0.7, 1.0), rng.randf())])
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	# A long frame of the world build must not make the streaks jump.
	_time += minf(delta, 0.05)
	queue_redraw()


func _draw() -> void:
	var middle := size * 0.5
	var reach := middle.length()
	for streak: Array in _streaks:
		var along := fposmod(float(streak[1]) + _time * float(streak[2]), 1.0)
		var way := Vector2.from_angle(streak[0])
		# Slow and short near the middle, fast and long near the edge.
		var far := 40.0 + along * along * reach
		var color: Color = streak[3]
		color.a = minf(1.0, along * 1.6)
		draw_line(middle + way * far, middle + way * (far + 4.0 + along * along * 140.0),
				color, 1.0 + along * 2.0, true)
