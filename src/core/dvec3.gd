class_name DVec3
extends RefCounted
## A 3D vector of 64-bit floats for universe positions.
## Godot's Vector3 is 32-bit, so it loses accuracy far from the origin.

var x: float
var y: float
var z: float


func _init(px: float = 0.0, py: float = 0.0, pz: float = 0.0) -> void:
	x = px
	y = py
	z = pz


static func from_v3(v: Vector3) -> DVec3:
	return DVec3.new(v.x, v.y, v.z)


static func from_array(a: PackedFloat64Array) -> DVec3:
	return DVec3.new(a[0], a[1], a[2])


func to_array() -> PackedFloat64Array:
	return PackedFloat64Array([x, y, z])


func copy() -> DVec3:
	return DVec3.new(x, y, z)


func add(o: DVec3) -> DVec3:
	return DVec3.new(x + o.x, y + o.y, z + o.z)


func add_v3(v: Vector3) -> DVec3:
	return DVec3.new(x + v.x, y + v.y, z + v.z)


func sub(o: DVec3) -> DVec3:
	return DVec3.new(x - o.x, y - o.y, z - o.z)


func scaled(s: float) -> DVec3:
	return DVec3.new(x * s, y * s, z * s)


func dot(o: DVec3) -> float:
	return x * o.x + y * o.y + z * o.z


func length() -> float:
	return sqrt(x * x + y * y + z * z)


func distance_to(o: DVec3) -> float:
	return sub(o).length()


func normalized() -> DVec3:
	var l := length()
	return DVec3.new(0.0, 1.0, 0.0) if l == 0.0 else scaled(1.0 / l)


## Narrow to engine precision. Use only for offsets from a nearby origin.
func to_v3() -> Vector3:
	return Vector3(x, y, z)


func cross(o: DVec3) -> DVec3:
	return DVec3.new(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x)


## A unit vector at a right angle to this direction. Stable for a given input.
func tangent() -> DVec3:
	var n := normalized()
	var ref := DVec3.new(0, 1, 0) if absf(n.y) < 0.9 else DVec3.new(1, 0, 0)
	return ref.sub(n.scaled(ref.dot(n))).normalized()
