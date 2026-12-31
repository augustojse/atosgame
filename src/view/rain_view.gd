class_name RainView
extends MultiMeshInstance3D
## Rain near the camera. A storm has more drops and they fall at a slant.

const DROPS := 700
const BOX_M := 14.0

var _start := PackedVector3Array()
var _time := 0.0


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var line := QuadMesh.new()
	line.size = Vector2(0.015, 0.55)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.75, 0.85, 1.0, 0.45)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	line.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = line
	multimesh.instance_count = DROPS
	for i in DROPS:
		_start.append(Vector3(rng.randf_range(-BOX_M, BOX_M), rng.randf_range(0.0, BOX_M),
				rng.randf_range(-BOX_M, BOX_M)))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## `eye` is the camera in the scene, `up` points away from the planet. `strength`
## is 0 to 1.
func update(dt: float, eye: Vector3, up: Vector3, strength: float, storm: bool) -> void:
	visible = strength > 0.05
	if not visible:
		return
	_time += dt
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	var other := side.cross(up)
	var fall := 16.0 if storm else 11.0
	var slant := 0.35 if storm else 0.05
	var count := int(DROPS * strength * (1.0 if storm else 0.5))
	multimesh.visible_instance_count = count
	var tilt := (up + side * slant).normalized()
	for i in count:
		var at := _start[i]
		var y := fposmod(at.y - _time * fall, BOX_M) - BOX_M * 0.5
		var drift := fposmod(at.x - _time * fall * slant + BOX_M, BOX_M * 2.0) - BOX_M
		# Each drop turns to the camera around its own line.
		var flat := -(side * drift + other * at.z)
		var face := (flat - tilt * flat.dot(tilt)).normalized()
		var basis := Basis(tilt.cross(face), tilt, face)
		multimesh.set_instance_transform(i, Transform3D(basis, eye + side * drift + up * y + other * at.z))
