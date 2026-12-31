class_name FishView
extends Node3D
## Schools of small fish in the sea near the player. They are only scenery, so
## each computer draws its own.

const SCHOOLS := 3
const FISH := 14
## A school swims in water at least this deep.
const MIN_DEPTH_M := 4.0
const NEAR_M := 40.0
const LOST_M := 70.0

var planet: Planet
## Universe position of the middle of each school, or null.
var homes: Array = []

var _fish: Array[MultiMeshInstance3D] = []
var _rng := RandomNumberGenerator.new()
var _wait := 0


func setup(on: Planet) -> void:
	planet = on
	_rng.seed = on.seed_value
	var colors := [Color(1.0, 0.62, 0.25, 0.6), Color(0.35, 0.85, 1.0, 0.6), Color(0.85, 0.45, 1.0, 0.6)]
	for s in SCHOOLS:
		var body := LowPoly.new()
		var color: Color = colors[s]
		var nose := Vector3(0, 0, -0.28)
		var tail := Vector3(0, 0, 0.18)
		var top := Vector3(0, 0.09, -0.03)
		var side := Vector3(0.05, 0, -0.03)
		for x: float in [1.0, -1.0]:
			body.tri(nose, top, side * x, color, Vector3.ZERO)
			body.tri(nose, side * x, -top, color, Vector3.ZERO)
			body.tri(tail, side * x, top, color, Vector3.ZERO)
			body.tri(tail, -top, side * x, color, Vector3.ZERO)
		body.tri(tail, Vector3(0, 0.1, 0.34), Vector3(0, -0.1, 0.34), color, Vector3(1, 0, 0))
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = body.mesh(LowPoly.material(1.6))
		multi.instance_count = FISH
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.visible = false
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_fish.append(node)
		homes.append(null)


## `origin` is the universe position of the scene origin.
func update(origin: DVec3, player: DVec3, clock: float) -> void:
	# Look for new water a few times each second, and only near the sea.
	_wait = (_wait + 1) % 20
	for s in SCHOOLS:
		if homes[s] != null and player.distance_to(homes[s]) > LOST_M:
			homes[s] = null
		if homes[s] == null and _wait == s and player.length() - planet.radius < 30.0:
			homes[s] = _find_water(player)
		var node := _fish[s]
		node.visible = homes[s] != null
		if not node.visible:
			continue
		var home: DVec3 = homes[s]
		var up := home.normalized().to_v3()
		var east := home.normalized().tangent().to_v3()
		var north := up.cross(east)
		node.position = home.sub(origin).to_v3()
		for i in FISH:
			var ring := 2.5 + 0.23 * (i % 7)
			var turn := clock * (0.55 + 0.02 * (i % 3)) + i * 0.45 + s * 2.0
			var out := east * cos(turn) + north * sin(turn)
			var ahead := north * cos(turn) - east * sin(turn)
			var at := out * ring + up * (sin(clock * 1.3 + i) * 0.25 + 0.3 * (i % 4) - 0.45)
			node.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(ahead, up), at))


## A point in deep water near the player, or null.
func _find_water(player: DVec3) -> Variant:
	var dir := player.normalized()
	var east := dir.tangent()
	var north := dir.cross(east)
	for attempt in 3:
		var angle := _rng.randf() * TAU
		var reach := _rng.randf_range(6.0, NEAR_M) / planet.radius
		var d := dir.add(east.scaled(cos(angle) * reach)).add(north.scaled(sin(angle) * reach)).normalized()
		var h := planet.height(d)
		if h < -MIN_DEPTH_M:
			return d.scaled(planet.radius + _rng.randf_range(h + 1.5, -2.0))
	return null
