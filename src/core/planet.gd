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
## Places kept free of giant plants, so that a landmark is in view. Set once,
## before any chunk is built.
var clearings: Array[DVec3] = []
## Blocks that DigField builds, as keys (face, x, y). Set before the chunks of
## that place are built.
var dig_blocks := {}
const CLEARING_M := 75.0
## The look of each region, set once by Regions before any chunk is built:
## {"centre": Vector3, "tone": Color, "amount": float, "land": String, "plants": Dictionary}.
var region_looks: Array[Dictionary] = []
var region_blend_m := 250.0
## Squared chord from a centre inside which no other region can reach.
var _region_safe := 0.0

var _continent := FastNoiseLite.new()
var _mountain := FastNoiseLite.new()
var _hill := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _biome := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _canyon_from: DVec3
var _canyon_axis: DVec3
var _canyon_side: DVec3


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
	_setup(_ridge, 6, float(cfg.ridge_wavelength_m), 1)
	_place_canyon()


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


## How much each region counts at a place, from 0 to 1. They add up to 1. Two
## regions blend over `region_blend_m`, so there is no hard line.
func region_weights(dir: DVec3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(region_looks.size())
	var at := dir.to_v3()
	var nearest := INF
	for i in region_looks.size():
		out[i] = at.distance_to(region_looks[i].centre) * radius
		nearest = minf(nearest, out[i])
	var total := 0.0
	for i in out.size():
		out[i] = clampf(1.0 - (out[i] - nearest) / region_blend_m, 0.0, 1.0)
		total += out[i]
	for i in out.size():
		out[i] /= total
	return out


## Call after `region_looks` is filled.
func seal_regions() -> void:
	var spacing := INF
	for i in region_looks.size():
		for j in i:
			spacing = minf(spacing, (region_looks[i].centre as Vector3).distance_to(region_looks[j].centre))
	_region_safe = pow(maxf(0.0, (spacing - region_blend_m / radius) * 0.5), 2.0)


## The one region of a place, or -1 where regions blend. Most places have one,
## and the terrain asks for every point, so this is the fast path.
func _only_region(dir: DVec3) -> int:
	var at := dir.to_v3()
	var best := 0
	var nearest := INF
	var second := INF
	for i in region_looks.size():
		var d := at.distance_squared_to(region_looks[i].centre)
		if d < _region_safe:
			return i
		if d < nearest:
			second = nearest
			nearest = d
			best = i
		elif d < second:
			second = d
	return best if (sqrt(second) - sqrt(nearest)) * radius >= region_blend_m else -1


## A biome plant mix, changed by the factors of the region of a place.
func plant_mix(dir: DVec3, mix: Dictionary) -> Dictionary:
	if region_looks.is_empty():
		return mix
	var one := _only_region(dir)
	if one >= 0 and region_looks[one].plants.is_empty():
		return mix
	var weights := PackedFloat32Array() if one >= 0 else region_weights(dir)
	var out := {}
	for kind in mix:
		var factor := 0.0
		if one >= 0:
			factor = region_looks[one].plants.get(kind, 1.0)
		else:
			for i in weights.size():
				factor += weights[i] * float(region_looks[i].plants.get(kind, 1.0))
		out[kind] = mix[kind] * factor
	return out


## The ground color of a place with the tone of its region.
func _toned(dir: DVec3, base: Color) -> Color:
	if region_looks.is_empty():
		return base
	var one := _only_region(dir)
	if one >= 0:
		var look := region_looks[one]
		return base if look.amount == 0.0 else base.lerp(look.tone, look.amount)
	var weights := region_weights(dir)
	var keep := 1.0
	var added := Color(0, 0, 0)
	for i in weights.size():
		var part := weights[i] * float(region_looks[i].amount)
		keep -= part
		added += (region_looks[i].tone as Color) * part
	return Color(base.r * keep + added.r, base.g * keep + added.g, base.b * keep + added.b)


## The height of a place with the landforms of its regions.
func _regional(dir: DVec3, h: float) -> float:
	var one := _only_region(dir)
	if one >= 0:
		var look := region_looks[one]
		var kind: String = look.land
		# Spines and pillars also rise from shallow sea. Other shapes keep the coast.
		var from_sea := kind == "spines" or kind == "pillars"
		var land := smoothstep(-25.0, -10.0, h) if from_sea else smoothstep(0.5, 8.0, h)
		# The ground at the landmark does not change.
		land *= smoothstep(90.0, 220.0, dir.to_v3().distance_to(look.centre) * radius)
		return h if kind == "" or land <= 0.0 else lerpf(h, _landform(kind, dir, h), land)
	var weights := region_weights(dir)
	var out := 0.0
	for i in weights.size():
		if weights[i] > 0.0:
			out += weights[i] * _landform(region_looks[i].land, dir, h)
	return lerpf(h, out, smoothstep(0.5, 8.0, h))


func _landform(kind: String, dir: DVec3, h: float) -> float:
	if kind == "":
		return h
	var p := Vector3(dir.x * radius, dir.y * radius, dir.z * radius)
	match kind:
		"flats":
			# A wide, low shelf.
			return 7.0 + (h - 7.0) * 0.2
		"spines":
			return h + pow(1.0 - absf(_ridge.get_noise_3dv(p * 0.6)), 5.0) * 55.0
		"isles":
			# Water covers the low parts.
			return h - (1.0 - smoothstep(-0.2, 0.15, _hill.get_noise_3dv(p * 0.7))) * minf(h + 6.0, 30.0)
		"pits":
			return maxf(2.0, h - smoothstep(0.1, 0.35, _hill.get_noise_3dv(p * 1.4)) * 30.0)
		"terraces":
			var level := floorf(h / 12.0)
			return (level + smoothstep(0.65, 0.95, h / 12.0 - level)) * 12.0
		"pillars":
			return h + smoothstep(0.55, 0.68, _ridge.get_noise_3dv(p * 1.6)) * 36.0
		"dunes":
			var wave := sin(p.dot(Vector3(0.62, 0.31, 0.72)) / 14.0 + _hill.get_noise_3dv(p) * 5.0)
			return h + pow(absf(wave), 0.6) * 7.0
	return h


func in_clearing(dir: DVec3) -> bool:
	for at in clearings:
		if dir.distance_to(at) * radius < CLEARING_M:
			return true
	return false


func height(dir: DVec3) -> float:
	var h := _shape(dir, base_height(dir))
	if not region_looks.is_empty():
		h = _regional(dir, h)
	var cut := canyon_depth_factor(dir)
	if cut > 0.0:
		# The floor stays above sea level.
		h = lerpf(h, maxf(3.0, h - float(config.canyon_depth_m)), cut)
	return h


## The drawn ground under a direction: the triangle of the finest terrain mesh.
## `cells` is the number of mesh cells along one cube face edge. It returns
## {"radius": distance from the planet center, "normal": Vector3}.
## It needs no loaded chunk, so there is never a hole in the ground.
func ground(dir: DVec3, cells: int) -> Dictionary:
	var face := 0
	var best := -INF
	for f in 6:
		var toward := dir.dot(_axis(FACES[f][0]))
		if toward > best:
			best = toward
			face = f
	var a := atan(dir.dot(_axis(FACES[face][1])) / best) * 4.0 / PI
	var b := atan(dir.dot(_axis(FACES[face][2])) / best) * 4.0 / PI
	var step := 2.0 / cells
	var x := (a + 1.0) / step
	var y := (b + 1.0) / step
	var i := clampi(int(x), 0, cells - 1)
	var j := clampi(int(y), 0, cells - 1)
	# The same two triangles per cell as ChunkBuilder.
	var lower := (x - i) + (y - j) <= 1.0
	var p0 := _corner(face, i + 1, j, step)
	var p1 := _corner(face, i, j, step) if lower else _corner(face, i + 1, j + 1, step)
	var p2 := _corner(face, i, j + 1, step)
	var normal := p1.sub(p0).to_v3().cross(p2.sub(p0).to_v3()).normalized()
	var n := _axis(normal)
	if n.dot(p0) < 0.0:
		normal = -normal
		n = _axis(normal)
	return {"radius": n.dot(p0) / n.dot(dir), "normal": normal}


func _corner(face: int, i: int, j: int, step: float) -> DVec3:
	var d := face_direction(face, -1.0 + i * step, -1.0 + j * step)
	return d.scaled(radius + height(d))


static func _axis(v: Vector3) -> DVec3:
	return DVec3.new(v.x, v.y, v.z)


## Continents, mountains and hills, before each biome shapes its own land.
func base_height(dir: DVec3) -> float:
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


## Each biome has its own landform. The weights fade so borders are smooth.
func _shape(dir: DVec3, base: float) -> float:
	# Coasts keep their shape.
	var land := smoothstep(0.5, 6.0, base)
	if land <= 0.0:
		return base
	var p := Vector3(dir.x * radius, dir.y * radius, dir.z * radius)
	var b := _biome.get_noise_3dv(p)
	var high := smoothstep(float(config.highland_height_m) - 15.0,
			float(config.highland_height_m) + 15.0, base)
	var low := (1.0 - high) * land
	var fen := low * (1.0 - smoothstep(-0.17, -0.11, b)) * (1.0 - smoothstep(16.0, 26.0, base))
	var steppe := low * smoothstep(0.09, 0.15, b)
	var h := base
	if fen > 0.0:
		# A flat basin with shallow pools.
		h = lerpf(h, 0.7 + _ridge.get_noise_3dv(p * 4.0) * 2.4, fen)
	if steppe > 0.0:
		# Open flats crossed by sharp, thin ridges.
		var crest := pow(1.0 - absf(_ridge.get_noise_3dv(p)), 10.0)
		var flat := h - _hill.get_noise_3dv(p) * float(config.hill_height_m) * 0.7
		h = lerpf(h, flat + crest * float(config.ridge_height_m), steppe)
	if high > 0.0:
		# Terraces: flat shelves joined by cliffs.
		var step_m := float(config.terrace_step_m)
		var level := floorf(h / step_m)
		var terraced := (level + smoothstep(0.6, 0.9, h / step_m - level)) * step_m
		h = lerpf(h, terraced, high)
	return h


## 0 outside the canyon, 1 on its floor.
func canyon_depth_factor(dir: DVec3) -> float:
	if _canyon_from == null:
		return 0.0
	var length := float(config.canyon_length_m) / radius
	var along := dir.dot(_canyon_axis)
	if dir.dot(_canyon_from) < 0.5 or along < -0.1 or along > length + 0.1:
		return 0.0
	var t := clampf(along / length, 0.0, 1.0)
	var bend := sin(t * TAU) * 45.0
	var across := absf(dir.dot(_canyon_side) * radius - bend)
	var width := float(config.canyon_width_m) * 0.5
	if across >= width:
		return 0.0
	var ends := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.85, 1.0, t))
	return (1.0 - smoothstep(0.35, 1.0, across / width)) * ends


## A point on the canyon floor, for tools and tests.
func canyon_center() -> DVec3:
	var half := float(config.canyon_length_m) / radius * 0.5
	return _canyon_from.add(_canyon_axis.scaled(half)).normalized()


## The canyon crosses the highest land found. The seed fixes its place.
func _place_canyon() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 11
	var best := DVec3.new(0, 0, 1)
	var best_h := -1e9
	for i in 600:
		var d := face_direction(rng.randi_range(0, 5), rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
		var h := base_height(d)
		if h > best_h:
			best_h = h
			best = d
	var side := best.tangent()
	var half := float(config.canyon_length_m) / radius * 0.5
	_canyon_from = best.sub(side.scaled(half)).normalized()
	_canyon_axis = side.sub(_canyon_from.scaled(side.dot(_canyon_from))).normalized()
	_canyon_side = _canyon_from.cross(_canyon_axis).normalized()


## Universe position of the ground (seabed where under water) along a direction.
func surface_point(dir: DVec3, lift: float = 0.0) -> DVec3:
	return dir.scaled(radius + height(dir) + lift)


## Height of the given universe position above the ground.
func altitude(pos: DVec3) -> float:
	return pos.length() - radius - height(pos.normalized())


## "forest", "steppe", "fen" or "highlands".
func biome(dir: DVec3) -> String:
	var h := base_height(dir)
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
		return _paint("sand", Color(0.80, 0.70, 0.52))
	if slope > 0.3:
		# Banded rock on cliffs and canyon walls.
		var band := 0.06 if fposmod(h, 9.0) < 4.5 else -0.04
		var rock := _paint("rock", Color(0.46, 0.34, 0.42))
		return _toned(dir, Color(rock.r + band, rock.g + band * 0.5, rock.b))
	var p := Vector3(dir.x * radius, dir.y * radius, dir.z * radius)
	var shade := _detail.get_noise_3dv(p * 0.37) * 0.12
	var base: Color
	match biome(dir):
		"forest":
			base = _paint("forest", Color(0.20, 0.56, 0.44))
		"steppe":
			base = _paint("steppe", Color(0.68, 0.62, 0.30))
		"fen":
			base = _paint("fen", Color(0.30, 0.34, 0.46))
		_:
			base = _paint("high", Color(0.56, 0.52, 0.55)) if h < 130.0 else Color(0.90, 0.92, 0.97)
	base = _toned(dir, base)
	return base.lightened(shade) if shade > 0.0 else base.darkened(-shade)


## The ground color of this world, if it has its own.
func _paint(part: String, usual: Color) -> Color:
	var own: Array = config.get("palette", {}).get(part, [])
	return usual if own.is_empty() else Color(own[0], own[1], own[2])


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
		if biome(d) == "forest" and (near_water(d, 90.0) or near_water(d, 150.0)):
			return d
	return fallback
