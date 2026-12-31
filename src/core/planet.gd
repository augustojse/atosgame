class_name Planet
extends RefCounted
## Seeded planet shape and colors. Pure data: no scene nodes.
## The planet center is the universe origin. Heights are meters above sea level.

## Axes per cube face: [normal, u, v] with u x v = normal.
const FACES: Array = [
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
	[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
	[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
]

var config: Dictionary
var radius: float
var seed_value: int

var _continent := FastNoiseLite.new()
var _mountain := FastNoiseLite.new()
var _hill := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _biome := FastNoiseLite.new()


func _init(cfg: Dictionary) -> void:
	config = cfg
	radius = float(cfg.radius_m)
	seed_value = int(cfg.seed)
	_setup(_continent, 1, float(cfg.continent_wavelength_m), 4)
	_setup(_mountain, 2, float(cfg.mountain_wavelength_m), 4)
	_mountain.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_setup(_hill, 3, float(cfg.hill_wavelength_m), 3)
	_setup(_detail, 4, float(cfg.detail_wavelength_m), 2)
	_setup(_biome, 5, 3000.0, 2)


func _setup(noise: FastNoiseLite, offset: int, wavelength: float, octaves: int) -> void:
	noise.seed = seed_value + offset
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0 / wavelength
	noise.fractal_octaves = octaves


## Unit direction for a point (a, b) in [-1, 1] on a cube face.
## The tangent warp keeps chunk sizes similar across the face.
static func face_direction(face: int, a: float, b: float) -> DVec3:
	var n: Vector3 = FACES[face][0]
	var u: Vector3 = FACES[face][1]
	var v: Vector3 = FACES[face][2]
	var ta := tan(a * PI * 0.25)
	var tb := tan(b * PI * 0.25)
	return DVec3.new(
		n.x + u.x * ta + v.x * tb,
		n.y + u.y * ta + v.y * tb,
		n.z + u.z * ta + v.z * tb).normalized()


func height(dir: DVec3) -> float:
	var p := Vector3(dir.x * radius, dir.y * radius, dir.z * radius)
	var c := _continent.get_noise_3dv(p) + float(config.land_bias)
	var h := c * float(config.continent_height_m)
	var inland := smoothstep(0.12, 0.45, c)
	if inland > 0.0:
		h += inland * maxf(0.0, _mountain.get_noise_3dv(p) * 0.5 + 0.35) * float(config.mountain_height_m)
	var coast := smoothstep(0.0, 0.08, absf(c))
	h += _hill.get_noise_3dv(p) * float(config.hill_height_m) * (0.3 + 0.7 * coast)
	h += _detail.get_noise_3dv(p) * float(config.detail_height_m)
	return h


## Universe position of the ground (seabed where under water) along a direction.
func surface_point(dir: DVec3, lift: float = 0.0) -> DVec3:
	return dir.scaled(radius + height(dir) + lift)


## Height of the given universe position above the ground.
func altitude(pos: DVec3) -> float:
	return pos.length() - radius - height(pos.normalized())


## "forest", "steppe", "fen" or "highlands".
func biome(dir: DVec3, h: float) -> String:
	if h > float(config.highland_height_m):
		return "highlands"
	var p := Vector3(dir.x * radius, dir.y * radius, dir.z * radius)
	var b := _biome.get_noise_3dv(p)
	if b < -0.14 and h < 22.0:
		return "fen"
	return "forest" if b < 0.12 else "steppe"


## Ground color from biome, height and slope (0 = flat, 1 = cliff).
func color(dir: DVec3, h: float, slope: float) -> Color:
	if h < 1.2:
		return Color(0.80, 0.70, 0.52)
	if slope > 0.3:
		return Color(0.40, 0.34, 0.44)
	var p := Vector3(dir.x * radius, dir.y * radius, dir.z * radius)
	var shade := _detail.get_noise_3dv(p * 0.37) * 0.12
	var base: Color
	match biome(dir, h):
		"forest":
			base = Color(0.20, 0.56, 0.44)
		"steppe":
			base = Color(0.68, 0.62, 0.30)
		"fen":
			base = Color(0.30, 0.34, 0.46)
		_:
			base = Color(0.56, 0.52, 0.55) if h < 130.0 else Color(0.90, 0.92, 0.97)
	return base.lightened(shade) if shade > 0.0 else base.darkened(-shade)


## True when there is open water within `range_m` of the direction.
func near_water(dir: DVec3, range_m: float) -> bool:
	if height(dir) < 0.3:
		return true
	var side := dir.tangent()
	var other := dir.cross(side)
	for i in 8:
		var a := TAU * i / 8.0
		var d := dir.add(side.scaled(cos(a) * range_m / radius)) \
				.add(other.scaled(sin(a) * range_m / radius)).normalized()
		if height(d) < 0.0:
			return true
	return false


## The crash site: flat forest ground with water within walking distance.
## The same seed always gives the same point.
func find_spawn() -> DVec3:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var fallback := DVec3.new(0, 0, 1)
	var found_fallback := false
	for i in 4000:
		var d := face_direction(4, rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6))
		var h := height(d)
		if h < 3.0 or h > 30.0:
			continue
		var side := d.tangent()
		var other := d.cross(side)
		var flat := true
		for axis: DVec3 in [side, other, side.scaled(-1.0), other.scaled(-1.0)]:
			flat = flat and absf(height(d.add(axis.scaled(15.0 / radius)).normalized()) - h) < 2.5
		if not flat:
			continue
		if not found_fallback:
			fallback = d
			found_fallback = true
		if biome(d, h) == "forest" and (near_water(d, 90.0) or near_water(d, 150.0)):
			return d
	return fallback
