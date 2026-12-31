extends TestCase
## Rules from design/art-guide.md that code can check.

const Main := preload("res://src/main.gd")


func _glows(mesh: ArrayMesh) -> bool:
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for c in colors:
		if c.a < 0.9:
			return true
	return false


func test_every_region_has_a_common_small_thing_that_glows() -> void:
	var meshes := FloraMeshes.build_all()
	for biome: String in Scatter.SMALL_MIX:
		var mix: Dictionary = Scatter.SMALL_MIX[biome]
		var total := 0.0
		var glowing := 0.0
		for kind: String in mix:
			total += mix[kind]
			if _glows(meshes[kind]):
				glowing += mix[kind]
		check(glowing / total >= 0.1, "%s: %d%% of small things glow" % [biome, 100.0 * glowing / total])


func test_plant_meshes_stay_in_the_triangle_budget() -> void:
	var meshes := FloraMeshes.build_all()
	for name: String in meshes:
		var verts: PackedVector3Array = meshes[name].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var budget := 1500 if FloraMeshes.TRUNKS.has(name) else 200
		check(verts.size() / 3 <= budget, "%s has %d triangles, budget %d" % [name, verts.size() / 3, budget])


func test_fog_thins_with_height_and_ends_in_space() -> void:
	var ground := Main.fog_density(0.0, 0.0)
	check_near(Main.fog_density(175.0, 0.0) / ground, 0.5, 0.02, "half at 175 m")
	check(Main.fog_density(300.0, 0.25) < ground * 0.25, "clear from 300 m")
	check_eq(Main.fog_density(1500.0, 1.0), 0.0, "no fog in space")
