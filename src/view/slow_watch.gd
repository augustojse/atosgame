class_name SlowWatch
extends RefCounted
## Writes a line to the log when the game stays slow, so that a rare slowdown
## leaves numbers behind. The log is in user://logs.

const SLOW_S := 1.0 / 30.0
const AFTER_S := 3.0
const AGAIN_S := 10.0

var _slow := 0.0
var _quiet := 0.0


## True when it is time to write a line: slow for 3 s, then each 10 s.
func update(dt: float) -> bool:
	_quiet = maxf(0.0, _quiet - dt)
	# One long frame, such as a load, is not a slow game.
	_slow = _slow + minf(dt, 0.25) if dt > SLOW_S else 0.0
	if _slow < AFTER_S or _quiet > 0.0:
		return false
	_quiet = AGAIN_S
	return true


static func report(viewport: Viewport) -> String:
	var rid := viewport.get_viewport_rid()
	return "Slow frames: %d fps, GPU %.1f ms, CPU %.1f ms, %d draw calls, %d primitives, %d MB video memory" % [
			Engine.get_frames_per_second(),
			RenderingServer.viewport_get_measured_render_time_gpu(rid),
			RenderingServer.viewport_get_measured_render_time_cpu(rid),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]
