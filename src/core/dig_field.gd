class_name DigField
extends RefCounted
## Blocks of ground that are built from a density field, for digging and caves
## (ADR-0003). Pure data: no scene nodes. A block is a square of terrain mesh
## cells. The height field terrain leaves it out, and the mesher fills it.

## Terrain mesh cells along one side of a block. 24 must be a multiple of it.
const BLOCK_CELLS := 8
## Samples along one side of a terrain cell. 2 gives cells of about 1 m.
const SUB := 2


## The block under a direction, as (face, x, y). `cells` is the number of
## terrain cells along one cube face edge.
static func block_at(dir: DVec3, cells: int) -> Vector3i:
	var face := 0
	var best := -INF
	for f in 6:
		var n: Vector3 = Planet.FACES[f][0]
		var toward := dir.x * n.x + dir.y * n.y + dir.z * n.z
		if toward > best:
			best = toward
			face = f
	var u: Vector3 = Planet.FACES[face][1]
	var v: Vector3 = Planet.FACES[face][2]
	var a := atan((dir.x * u.x + dir.y * u.y + dir.z * u.z) / best) * 4.0 / PI
	var b := atan((dir.x * v.x + dir.y * v.y + dir.z * v.z) / best) * 4.0 / PI
	var last := cells / BLOCK_CELLS - 1
	return Vector3i(face, clampi(int((a + 1.0) * cells * 0.5) / BLOCK_CELLS, 0, last),
			clampi(int((b + 1.0) * cells * 0.5) / BLOCK_CELLS, 0, last))


## The sample columns of a block. "points" lie on the drawn terrain triangles,
## relative to "center", so the block joins the terrain without a gap.
static func layout(planet: Planet, block: Vector3i, cells: int) -> Dictionary:
	var step := 2.0 / cells
	var corners: Array[DVec3] = []
	var colors: Array[Color] = []
	for j in BLOCK_CELLS + 1:
		for i in BLOCK_CELLS + 1:
			var d := Planet.face_direction(block.x, -1.0 + (block.y * BLOCK_CELLS + i) * step,
					-1.0 + (block.z * BLOCK_CELLS + j) * step)
			var h := planet.height(d)
			corners.append(d.scaled(planet.radius + h))
			colors.append(planet.color(d, h, 0.0))
	var row := BLOCK_CELLS + 1
	var center: DVec3 = corners[row * (BLOCK_CELLS / 2) + BLOCK_CELLS / 2]
	var side := BLOCK_CELLS * SUB + 1
	var points := PackedVector3Array()
	var ups := PackedVector3Array()
	var tints := PackedColorArray()
	for j in side:
		for i in side:
			var ci := mini(i / SUB, BLOCK_CELLS - 1)
			var cj := mini(j / SUB, BLOCK_CELLS - 1)
			var fx := float(i) / SUB - ci
			var fy := float(j) / SUB - cj
			var a := cj * row + ci
			var p00 := corners[a].sub(center).to_v3()
			var p10 := corners[a + 1].sub(center).to_v3()
			var p01 := corners[a + row].sub(center).to_v3()
			var p11 := corners[a + row + 1].sub(center).to_v3()
			# The same two triangles per cell as ChunkBuilder.
			var p: Vector3
			if fx + fy <= 1.0:
				p = p00 + (p10 - p00) * fx + (p01 - p00) * fy
			else:
				p = p11 + (p01 - p11) * (1.0 - fx) + (p10 - p11) * (1.0 - fy)
			points.append(p)
			ups.append(center.add_v3(p).normalized().to_v3())
			tints.append(colors[a].lerp(colors[a + 1], fx).lerp(
					colors[a + row].lerp(colors[a + row + 1], fx), fy))
	return {"center": center, "points": points, "ups": ups, "colors": tints, "side": side}
