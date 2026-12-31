class_name FloraMeshes
extends RefCounted
## One shared mesh per plant or resource kind. Local +Y is up, base at 0.

## Trunk radius of the megaflora kinds, used for collision.
const TRUNKS := {"bell": 3.0, "spire": 4.0, "frond": 1.6}


## Simple copies of the giant kinds, drawn for cells that are far away.
static func build_far() -> Dictionary:
	return {
		"bell": _bell_far().mesh(LowPoly.material(1.6)),
		"spire": _spire_far().mesh(LowPoly.material(1.6)),
		"frond": _frond_far().mesh(LowPoly.material(1.6)),
	}


static func _bell_far() -> LowPoly:
	var m := LowPoly.new()
	m.fine = false
	var bark := Color(0.34, 0.24, 0.40)
	m.tube(Vector3(0, -2, 0), Vector3(0, 72, 0), 3.2, 1.2, 4, bark)
	for i in 5:
		var a := TAU * i / 5.0
		var hang := Vector3(cos(a) * 17.0, 43.0 + 6.0 * i, sin(a) * 17.0)
		m.tube(hang + Vector3(0, 3, 0), hang + Vector3(0, -2, 0), 1.2, 5.5, 4, Color(0.15, 0.68, 0.66, 0.8))
		var root := Vector3(0, hang.y - 3.0, 0)
		m.tri(root, root + Vector3(0, 2, 0), hang + Vector3(0, 8, 0), bark, hang)
	m.blob(Vector3(0, 75, 0), Vector3(12, 5, 12), Color(0.12, 0.55, 0.55), 6, 3)
	return m


static func _spire_far() -> LowPoly:
	var m := LowPoly.new()
	m.fine = false
	m.tube(Vector3(0, -3, 0), Vector3(2, 26, 1), 5.5, 2.2, 4, Color(0.52, 0.40, 0.55))
	m.tube(Vector3(2, 26, 1), Vector3(1, 48, 0), 2.2, 0.1, 4, Color(0.82, 0.58, 0.72))
	return m


static func _frond_far() -> LowPoly:
	var m := LowPoly.new()
	m.fine = false
	var top := Vector3(2.5, 26, 0)
	m.tube(Vector3(0, -1, 0), top, 1.8, 0.8, 4, Color(0.28, 0.20, 0.34))
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP) * 2.4
		var color := Color(0.50, 0.25, 0.72) if i % 2 == 0 else Color(0.66, 0.34, 0.74)
		m.tri(top + out * 8.0 + Vector3(0, 3, 0) + side, top + out * 16.0 + Vector3(0, -5, 0),
				top, color, top + Vector3(0, -5, 0))
	return m


static func build_all() -> Dictionary:
	var still := LowPoly.material(1.6)
	var soft := LowPoly.material(1.6, 0.004)
	var grass := LowPoly.material(1.0, 0.12)
	return {
		"bell": _bell().mesh(soft), "spire": _spire().mesh(still), "frond": _frond().mesh(soft),
		"grass": _grass().mesh(grass), "fiber": _fiber().mesh(grass), "stone": _stone().mesh(still),
		"reedwood": _reedwood().mesh(still), "ferrite": _ferrite().mesh(still),
		"glowsap": _glowsap().mesh(soft), "bulbfruit": _bulbfruit().mesh(still),
		"kelp": _kelp().mesh(grass), "reefbulb": _reefbulb().mesh(soft),
	}


## 80 m trunk with hanging bell-shaped crowns.
static func _bell() -> LowPoly:
	var m := LowPoly.new()
	var bark := Color(0.34, 0.24, 0.40)
	m.tube(Vector3(0, -2, 0), Vector3(1.5, 35, 0.5), 3.4, 2.2, 7, bark)
	m.tube(Vector3(1.5, 35, 0.5), Vector3(0, 72, 0), 2.2, 1.2, 7, bark)
	# Root buttresses.
	for i in 3:
		var r := TAU * i / 3.0 + 0.6
		m.tube(Vector3(cos(r) * 6.5, -2, sin(r) * 6.5), Vector3(cos(r) * 1.8, 11, sin(r) * 1.8), 0.5, 1.4, 4, bark)
	for i in 5:
		var a := TAU * i / 5.0
		var y := 46.0 + 6.0 * i
		var root := Vector3(0.8, y, 0.3)
		var tip := Vector3(cos(a) * 17.0, y + 5.0, sin(a) * 17.0)
		m.tube(root, tip, 0.8, 0.4, 5, bark)
		var hang := tip + Vector3(0, -8, 0)
		m.tube(tip, hang + Vector3(0, 3, 0), 0.25, 0.2, 4, bark)
		m.tube(hang + Vector3(0, 3, 0), hang + Vector3(0, -2, 0), 1.2, 5.5, 8, Color(0.15, 0.68, 0.66))
		m.blob(hang + Vector3(0, -2.5, 0), Vector3(2.0, 1.4, 2.0), Color(0.55, 1.0, 0.85, 0.35), 6, 3)
	m.blob(Vector3(0, 75, 0), Vector3(12, 5, 12), Color(0.12, 0.55, 0.55), 9, 4)
	return m


## A crystal-stone pinnacle of the steppe.
static func _spire() -> LowPoly:
	var m := LowPoly.new()
	m.tube(Vector3(0, -3, 0), Vector3(2, 26, 1), 5.5, 2.2, 6, Color(0.52, 0.40, 0.55))
	m.tube(Vector3(2, 26, 1), Vector3(1, 48, 0), 2.2, 0.1, 6, Color(0.82, 0.58, 0.72))
	m.tube(Vector3(3, -2, 2), Vector3(9, 18, 6), 2.5, 0.1, 5, Color(0.64, 0.48, 0.66))
	return m


## A tall fern tree of the fen.
static func _frond() -> LowPoly:
	var m := LowPoly.new()
	m.tube(Vector3(0, -1, 0), Vector3(2.5, 26, 0), 1.8, 0.8, 6, Color(0.28, 0.20, 0.34))
	var top := Vector3(2.5, 26, 0)
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP) * 2.4
		var mid := top + out * 8.0 + Vector3(0, 3, 0)
		var tip := top + out * 16.0 + Vector3(0, -5, 0)
		var color := Color(0.50, 0.25, 0.72) if i % 2 == 0 else Color(0.66, 0.34, 0.74)
		m.tri(top, mid + side, mid - side, color, top + Vector3(0, -5, 0))
		m.tri(mid + side, tip, mid - side, color, mid + Vector3(0, -5, 0))
		m.blob(tip, Vector3(0.7, 0.9, 0.7), Color(1.0, 0.65, 0.95, 0.3), 5, 3)
		# A short inner leaf between two long ones.
		var turn := a + PI / 7.0
		var inner := top + Vector3(cos(turn) * 7.0, 4.5, sin(turn) * 7.0)
		var half := Vector3(-sin(turn), 0, cos(turn)) * 1.3
		m.tri(top, inner, (top + inner) * 0.5 + half, color, top + Vector3(0, -5, 0))
		m.tri(top, (top + inner) * 0.5 - half, inner, color, top + Vector3(0, -5, 0))
	return m


## The Elder Belltree, 250 m tall. It is visible from most of the region.
static func elder() -> ArrayMesh:
	var m := LowPoly.new()
	var bark := Color(0.40, 0.28, 0.46)
	m.tube(Vector3(0, -8, 0), Vector3(4, 90, 2), 14.0, 9.0, 11, bark)
	m.tube(Vector3(4, 90, 2), Vector3(-2, 180, -1), 9.0, 6.0, 11, bark)
	m.tube(Vector3(-2, 180, -1), Vector3(0, 232, 0), 6.0, 2.5, 9, bark)
	for i in 7:
		var a := TAU * i / 7.0
		m.tube(Vector3(cos(a) * 34.0, -6, sin(a) * 34.0), Vector3(cos(a) * 9.0, 22, sin(a) * 9.0), 2.0, 5.0, 6, bark)
	for i in 14:
		var a := i * 2.4
		var y := 120.0 + 7.5 * i
		var reach := 62.0 - 2.2 * i
		var root := Vector3(0, y, 0)
		var tip := Vector3(cos(a) * reach, y + 14.0, sin(a) * reach)
		m.tube(root, tip, 2.6, 1.0, 6, bark)
		var hang := tip + Vector3(0, -20, 0)
		m.tube(tip, hang + Vector3(0, 8, 0), 0.6, 0.5, 4, bark)
		m.tube(hang + Vector3(0, 8, 0), hang + Vector3(0, -5, 0), 3.0, 12.0, 10, Color(0.20, 0.72, 0.68))
		m.blob(hang + Vector3(0, -6, 0), Vector3(4.5, 3.0, 4.5), Color(1.0, 0.85, 0.45, 0.2), 7, 4)
	m.blob(Vector3(0, 240, 0), Vector3(38, 14, 38), Color(0.14, 0.58, 0.56), 12, 5)
	return m.mesh(LowPoly.material(1.8))


static func _blades(m: LowPoly, count: int, height: float, width: float, color: Color) -> void:
	for i in count:
		var a := TAU * i / count + i * 0.7
		var base := Vector3(cos(a), 0, sin(a)) * (0.12 + 0.05 * (i % 3))
		var side := Vector3(-sin(a), 0, cos(a)) * width
		var tip := base * 2.6 + Vector3(0, height * (0.7 + 0.15 * (i % 3)), 0)
		m.tri(base - side, base + side, tip, color, base * 0.2)


static func _grass() -> LowPoly:
	var m := LowPoly.new()
	_blades(m, 9, 0.55, 0.05, Color(0.34, 0.66, 0.42))
	return m


static func _fiber() -> LowPoly:
	var m := LowPoly.new()
	_blades(m, 9, 1.7, 0.07, Color(0.86, 0.80, 0.40))
	# Seed heads that glow amber (design/art-guide.md, "Glow").
	for i in 4:
		var a := TAU * i / 4.0
		m.blob(Vector3(cos(a) * 0.22, 1.35 + 0.12 * i, sin(a) * 0.22), Vector3(0.035, 0.09, 0.035),
				Color(1.0, 0.78, 0.40, 0.55), 4, 3)
	return m


static func _stone() -> LowPoly:
	var m := LowPoly.new()
	m.blob(Vector3(0, 0.15, 0), Vector3(0.55, 0.38, 0.45), Color(0.60, 0.58, 0.62), 6, 3)
	m.blob(Vector3(0.5, 0.08, 0.25), Vector3(0.28, 0.2, 0.25), Color(0.52, 0.50, 0.56), 5, 3)
	return m


static func _reedwood() -> LowPoly:
	var m := LowPoly.new()
	var wood := Color(0.62, 0.40, 0.26)
	for i in 4:
		var a := i * 1.7
		var base := Vector3(cos(a) * 0.25, -0.1, sin(a) * 0.25)
		m.tube(base, base + Vector3(cos(a) * 0.35, 2.2 + 0.25 * i, sin(a) * 0.35), 0.13, 0.07, 5, wood)
	return m


static func _ferrite() -> LowPoly:
	var m := LowPoly.new()
	m.blob(Vector3(0, 0.2, 0), Vector3(0.8, 0.45, 0.7), Color(0.42, 0.30, 0.30), 6, 3)
	m.tube(Vector3(0, 0.2, 0), Vector3(0.25, 1.3, 0.1), 0.35, 0.02, 5, Color(0.86, 0.38, 0.20))
	m.tube(Vector3(-0.3, 0.2, 0.2), Vector3(-0.65, 0.95, 0.35), 0.25, 0.02, 5, Color(0.74, 0.30, 0.18))
	# Ember tips, so ore is easy to find at night.
	m.blob(Vector3(0.25, 1.3, 0.1), Vector3(0.09, 0.13, 0.09), Color(1.0, 0.55, 0.30, 0.3), 4, 3)
	m.blob(Vector3(-0.65, 0.95, 0.35), Vector3(0.07, 0.1, 0.07), Color(1.0, 0.55, 0.30, 0.3), 4, 3)
	return m


static func _glowsap() -> LowPoly:
	var m := LowPoly.new()
	_blades(m, 8, 1.0, 0.12, Color(0.22, 0.42, 0.48))
	for i in 3:
		var a := TAU * i / 3.0
		m.blob(Vector3(cos(a) * 0.25, 0.9 + 0.15 * i, sin(a) * 0.25), Vector3(0.16, 0.22, 0.16),
				Color(0.40, 1.0, 0.75, 0.15), 5, 3)
	return m


static func _bulbfruit() -> LowPoly:
	var m := LowPoly.new()
	_blades(m, 6, 0.5, 0.14, Color(0.20, 0.50, 0.30))
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		m.blob(Vector3(cos(a) * 0.3, 0.28, sin(a) * 0.3), Vector3(0.2, 0.24, 0.2),
				Color(1.0, 0.45, 0.55, 0.65), 6, 4)
	return m


## Sea floor: long leaves that move with the water.
static func _kelp() -> LowPoly:
	var m := LowPoly.new()
	_blades(m, 7, 2.6, 0.16, Color(0.14, 0.46, 0.28))
	_blades(m, 5, 1.5, 0.22, Color(0.30, 0.55, 0.22))
	return m


## Sea floor: a cluster of bulbs that give light.
static func _reefbulb() -> LowPoly:
	var m := LowPoly.new()
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var foot := Vector3(cos(a) * 0.35, 0, sin(a) * 0.35)
		var top := foot * 1.3 + Vector3(0, 0.45 + 0.18 * i, 0)
		m.tube(foot * 0.5, top, 0.09, 0.05, 4, Color(0.55, 0.32, 0.55))
		m.blob(top, Vector3(0.2, 0.18, 0.2), Color(1.0, 0.60, 0.30, 0.55), 5, 3)
	return m
