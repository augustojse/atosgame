class_name RuinView
extends Node3D
## A ring of broken pillars around the garden heart on the rare world.

const PILLARS := 14
const RING_M := 9.0


func setup(planet: Planet, heart: DVec3, origin: DVec3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.54, 0.60)
	material.roughness = 1.0
	var up := heart.normalized()
	var side := up.tangent().to_v3()
	for i in PILLARS:
		var angle := TAU * i / PILLARS
		var at := heart.add(DVec3.from_v3(side.rotated(up.to_v3(), angle) * RING_M)).normalized()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.6
		mesh.bottom_radius = 0.8
		mesh.height = rng.randf_range(2.0, 9.0)
		mesh.radial_segments = 8
		mesh.material = material
		var shape := CylinderShape3D.new()
		shape.radius = 0.75
		shape.height = mesh.height
		var part := MeshInstance3D.new()
		part.mesh = mesh
		var collision := CollisionShape3D.new()
		collision.shape = shape
		var body := StaticBody3D.new()
		body.add_child(part)
		body.add_child(collision)
		var y := at.to_v3()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		body.basis = Basis(x, y, x.cross(y))
		# Some pillars lean: they are old.
		body.rotate_object_local(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
		body.position = planet.surface_point(at, mesh.height * 0.5 - 0.3).sub(origin).to_v3()
		body.set_meta("at", planet.surface_point(at, mesh.height * 0.5 - 0.3))
		add_child(body)


## Move with the floating origin.
func rebase(origin: DVec3) -> void:
	for body: Node3D in get_children():
		body.position = (body.get_meta("at") as DVec3).sub(origin).to_v3()
