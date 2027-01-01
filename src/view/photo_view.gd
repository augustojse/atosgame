class_name PhotoView
extends Camera3D
## A free camera for pictures. The text is hidden. In solo play the world stops.

const SPEED := 6.0
const FAST := 20.0
## How far the camera can go from where it started.
const REACH_M := 40.0

var active := false
var upos: DVec3
var saved_path := ""

var _planet: Planet
var _start: DVec3
var _heading := Vector3.FORWARD
var _pitch := 0.0
var _hint := Label.new()
var _layer := CanvasLayer.new()


func _init() -> void:
	near = 0.15
	far = 30000.0
	_hint.position = Vector2(20, 20)
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_layer.add_child(_hint)
	_layer.visible = false
	add_child(_layer)


## Take over from `from`, the camera of the player.
func start(planet: Planet, from: Camera3D, origin: DVec3) -> void:
	_planet = planet
	active = true
	upos = origin.add_v3(from.global_position)
	_start = upos.copy()
	fov = from.fov
	var up := upos.normalized().to_v3()
	var look := -from.global_basis.z
	_pitch = asin(clampf(look.dot(up), -1.0, 1.0))
	_heading = (look - up * look.dot(up)).normalized()
	_hint.text = "Photo view. Move: WASD, Space, Ctrl. E saves a picture. Esc returns."
	_layer.visible = true
	_place(origin)
	make_current()


func stop(back: Camera3D) -> void:
	active = false
	_layer.visible = false
	back.make_current()


func step(dt: float, input: PlayerInput, origin: DVec3) -> void:
	var up := upos.normalized().to_v3()
	_heading = (_heading - up * _heading.dot(up)).normalized().rotated(up, -input.look.x)
	_pitch = clampf(_pitch - input.look.y, -1.4, 1.4)
	var right := _heading.cross(up)
	var wish := _heading * input.move.y + right * input.move.x
	wish += up * (float(input.jump) - float(input.down))
	var next := upos.add_v3(wish.limit_length(1.0) * (FAST if input.sprint else SPEED) * dt)
	if next.distance_to(_start) > REACH_M:
		next = _start.add_v3(next.sub(_start).to_v3().normalized() * REACH_M)
	# Not under the ground, or under the sea.
	var dir := next.normalized()
	var floor_m := _planet.radius + maxf(_planet.height(dir), 0.0) + 0.4
	if next.length() < floor_m and _start.length() >= floor_m - 0.4:
		next = dir.scaled(floor_m)
	upos = next
	_place(origin)


func _place(origin: DVec3) -> void:
	var up := upos.normalized().to_v3()
	var right := _heading.cross(up).normalized()
	var look := _heading.rotated(right, _pitch)
	position = upos.sub(origin).to_v3()
	basis = Basis(right, right.cross(look), -look)


## Save what the camera sees. The hint is not in the picture.
func take(folder: String = "user://photos") -> void:
	_layer.visible = false
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(folder)
	var path := "%s/atos-%d.png" % [folder, int(Time.get_unix_time_from_system() * 10.0)]
	var picture := get_viewport().get_texture().get_image()
	if picture != null and picture.save_png(path) == OK:
		saved_path = ProjectSettings.globalize_path(path)
		_hint.text = "Saved: %s" % saved_path
	else:
		_hint.text = "The picture was not saved."
	_layer.visible = active
