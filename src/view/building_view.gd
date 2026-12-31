class_name BuildingView
extends Node3D
## Draws the bases and makes them solid. Each base is one mesh and one body, so
## that hundreds of pieces cost little. Also draws the preview in build mode.

## Cells along a side of one mesh and body. A change builds only its own part.
const PART := 4

var building: Building
var _bases: Array[Node3D] = []
## For each base: {part: {"hash": int, "node": Node3D}}
var _parts: Array[Dictionary] = []
var _built := -1
var _ghost := MeshInstance3D.new()
var _ghost_kind := ""
var _ghost_material := StandardMaterial3D.new()
var _material: ShaderMaterial
## One collision shape for each box size.
var _shapes := {}


func _ready() -> void:
	_material = LowPoly.material(1.6)
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	add_child(_ghost)


## The transforms of the boxes of a piece, in the grid of its base, with sizes.
func _boxes(kind: String, key: Vector4i, rot: int) -> Array:
	var out: Array = []
	var frame := building.local_transform(key, rot)
	for box: Array in building.data.shapes[building.data.pieces[kind].shape].boxes:
		var turn := Basis(Vector3.RIGHT, deg_to_rad(box[6])) if box.size() > 6 else Basis()
		out.append([frame * Transform3D(turn, Vector3(box[0], box[1], box[2])),
				Vector3(box[3], box[4], box[5])])
	return out


func _add_piece(m: LowPoly, kind: String, key: Vector4i, rot: int) -> void:
	var info: Dictionary = building.data.pieces[kind]
	var color := Color(info.color[0], info.color[1], info.color[2], 0.05 if info.get("light", false) else 1.0)
	# A little shade from cell to cell shows where the pieces meet.
	color = color.darkened(0.06 * posmod(key.x + key.y + key.z, 2))
	color.a = 0.05 if info.get("light", false) else 1.0
	for box: Array in _boxes(kind, key, rot):
		var at: Transform3D = box[0]
		var h: Vector3 = box[1] * 0.5
		var corners: Array[Vector3] = []
		for i in 8:
			corners.append(at * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y,
					h.z if i & 4 else -h.z))
		for face: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
			m.tri(corners[face[0]], corners[face[1]], corners[face[2]], color, at.origin)
			m.tri(corners[face[0]], corners[face[2]], corners[face[3]], color, at.origin)


## The mesh and the solid body of some pieces of a base.
func _make_part(pieces: Dictionary) -> Node3D:
	var node := Node3D.new()
	var body := StaticBody3D.new()
	body.add_to_group("built")
	var m := LowPoly.new()
	for key: Vector4i in pieces:
		var piece: Array = pieces[key]
		_add_piece(m, piece[0], key, piece[1])
		for box: Array in _boxes(piece[0], key, piece[1]):
			if not _shapes.has(box[1]):
				var shape := BoxShape3D.new()
				shape.size = box[1]
				_shapes[box[1]] = shape
			var collision := CollisionShape3D.new()
			collision.shape = _shapes[box[1]]
			collision.transform = box[0]
			body.add_child(collision)
		if building.data.pieces[piece[0]].get("light", false):
			var light := OmniLight3D.new()
			light.light_color = Color(0.5, 0.95, 0.9)
			light.omni_range = 9.0
			light.position = building.local_transform(key, piece[1]).origin + Vector3(0, 1.75, 0)
			node.add_child(light)
	m.instance(_material, node)
	node.add_child(body)
	return node


## Build the parts of a base that changed, and remove the parts that are gone.
func _sync_base(index: int) -> void:
	var split := {}
	for key: Vector4i in building.bases[index].pieces:
		var part := Vector2i(floori(key.x / float(PART)), floori(key.z / float(PART)))
		if not split.has(part):
			split[part] = {}
		split[part][key] = building.bases[index].pieces[key]
	var shown: Dictionary = _parts[index]
	for part: Vector2i in shown.keys():
		if not split.has(part) or shown[part].hash != split[part].hash():
			shown[part].node.free()
			shown.erase(part)
	for part: Vector2i in split:
		if not shown.has(part):
			var node := _make_part(split[part])
			_bases[index].add_child(node)
			shown[part] = {"hash": split[part].hash(), "node": node}
	# A few lamps light the ground. More would slow the game.
	var lamps := _bases[index].find_children("*", "OmniLight3D", true, false)
	for i in lamps.size():
		lamps[i].visible = i < 6


func _base_transform(origin: DVec3, yaw: float, view_origin: DVec3) -> Transform3D:
	return Transform3D(building.basis(origin, yaw), origin.sub(view_origin).to_v3())


func update(view_origin: DVec3) -> void:
	if _built != building.revision:
		_built = building.revision
		# A base that went away moves the others up, so match them by place.
		var old_bases := _bases.duplicate()
		var old_parts := _parts.duplicate()
		_bases.clear()
		_parts.clear()
		for base: Dictionary in building.bases:
			var found := -1
			for i in old_bases.size():
				if old_bases[i] != null and old_bases[i].get_meta("origin") == base.origin.to_array():
					found = i
					break
			if found >= 0:
				_bases.append(old_bases[found])
				_parts.append(old_parts[found])
				old_bases[found] = null
			else:
				var node := Node3D.new()
				node.set_meta("origin", base.origin.to_array())
				# Place it first. A new solid body would start on top of the player.
				node.transform = _base_transform(base.origin, base.yaw, view_origin)
				add_child(node)
				_bases.append(node)
				_parts.append({})
		for node: Node3D in old_bases:
			if node != null:
				node.free()
		for i in _bases.size():
			_sync_base(i)
	for i in _bases.size():
		var want := _base_transform(building.bases[i].origin, building.bases[i].yaw, view_origin)
		if not _bases[i].transform.is_equal_approx(want):
			_bases[i].transform = want
			for body: StaticBody3D in _bases[i].find_children("*", "StaticBody3D", true, false):
				body.force_update_transform()


func show_ghost(kind: String, spot: Dictionary, good: bool, view_origin: DVec3) -> void:
	var tag := "%s %s %d" % [kind, spot.key, spot.rot]
	if tag != _ghost_kind:
		_ghost_kind = tag
		var m := LowPoly.new()
		_add_piece(m, kind, spot.key, spot.rot)
		_ghost.mesh = m.mesh(_ghost_material)
	_ghost_material.albedo_color = Color(0.4, 1.0, 0.6, 0.45) if good else Color(1.0, 0.35, 0.3, 0.45)
	_ghost.transform = _base_transform(DVec3.from_array(spot.origin), spot.yaw, view_origin)
	_ghost.visible = true


func hide_ghost() -> void:
	_ghost.visible = false
