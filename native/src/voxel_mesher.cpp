// Terrain mesher for dug and cave ground (ADR-0003).
//
// The grid follows the surface: sample (i, j, k) is at points[j * side + i]
// + ups[j * side + i] * offset(k). Without caves or edits the density is
// -offset, so the mesh is exactly the surface given by `points`. That is what
// joins it to the height field terrain without cracks.
//
// It uses marching tetrahedra: no lookup tables, and no holes between cells.

#include <godot_cpp/classes/fast_noise_lite.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/packed_vector4_array.hpp>

#include <algorithm>
#include <cmath>
#include <vector>

using namespace godot;

class VoxelMesher : public RefCounted {
	GDCLASS(VoxelMesher, RefCounted)

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("build", "points", "ups", "colors", "side", "top", "layers", "step",
								 "center", "removes", "adds", "cave_noise", "cave"),
				&VoxelMesher::build);
	}

public:
	// removes and adds: spheres as (x, y, z, radius), relative to `center`.
	// cave: [threshold, depth of the roof, depth of the floor], or empty.
	// Returns [vertices, normals, colors] of a triangle list.
	Array build(const PackedVector3Array &points, const PackedVector3Array &ups,
			const PackedColorArray &colors, int side, double top, int layers, double step,
			const Vector3 &center, const PackedVector4Array &removes, const PackedVector4Array &adds,
			const Ref<FastNoiseLite> &cave_noise, const PackedFloat32Array &cave) {
		ERR_FAIL_COND_V(side < 2 || layers < 2 || step <= 0.0, Array());
		ERR_FAIL_COND_V(points.size() != side * side || ups.size() != side * side || colors.size() != side * side, Array());
		const bool caves = cave_noise.is_valid() && cave.size() == 3;
		const int count = side * side * layers;
		std::vector<Vector3> pos(count);
		std::vector<float> density(count);
		for (int k = 0; k < layers; k++) {
			const double offset = top - (k + 0.5) * step;
			for (int j = 0; j < side; j++) {
				for (int i = 0; i < side; i++) {
					const int column = j * side + i;
					const int at = k * side * side + column;
					const Vector3 p = points[column] + ups[column] * offset;
					pos[at] = p;
					double d = -offset;
					// The outer columns stay untouched, so the hole is always closed.
					const bool border = i == 0 || j == 0 || i == side - 1 || j == side - 1;
					if (!border) {
						if (caves && -offset >= cave[1] && -offset <= cave[2]) {
							const double n = cave_noise->get_noise_3dv(center + p);
							if (n > cave[0]) {
								d = std::min(d, (cave[0] - n) * 20.0);
							}
						}
						for (int s = 0; s < removes.size(); s++) {
							const Vector4 e = removes[s];
							d = std::min(d, double(p.distance_to(Vector3(e.x, e.y, e.z))) - e.w);
						}
						for (int s = 0; s < adds.size(); s++) {
							const Vector4 e = adds[s];
							d = std::max(d, e.w - double(p.distance_to(Vector3(e.x, e.y, e.z))));
						}
					}
					// The lowest layer is solid rock.
					if (k == layers - 1) {
						d = std::max(d, 1.0);
					}
					density[at] = float(d);
				}
			}
		}

		// Six tetrahedra around the diagonal from corner 0 to corner 6.
		// The corners are mirrored in i, so that the diagonal of a flat face runs
		// like the diagonal of a terrain mesh cell.
		static const int corner[8][3] = { { 1, 0, 0 }, { 0, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 },
			{ 1, 0, 1 }, { 0, 0, 1 }, { 0, 1, 1 }, { 1, 1, 1 } };
		static const int tets[6][4] = { { 0, 5, 1, 6 }, { 0, 1, 2, 6 }, { 0, 2, 3, 6 },
			{ 0, 3, 7, 6 }, { 0, 7, 4, 6 }, { 0, 4, 5, 6 } };
		const Color rock(0.42f, 0.34f, 0.40f);
		Out out;
		for (int k = 0; k + 1 < layers; k++) {
			for (int j = 0; j + 1 < side; j++) {
				for (int i = 0; i + 1 < side; i++) {
					int index[8];
					int solid = 0;
					for (int c = 0; c < 8; c++) {
						index[c] = (k + corner[c][2]) * side * side + (j + corner[c][1]) * side + i + corner[c][0];
						solid += density[index[c]] > 0.0f;
					}
					if (solid == 0 || solid == 8) {
						continue;
					}
					Color tint[8];
					for (int c = 0; c < 8; c++) {
						const double depth = (k + corner[c][2] + 0.5) * step - top;
						const float stone = float(std::min(std::max((depth - 0.6) / 1.5, 0.0), 1.0));
						tint[c] = colors[(j + corner[c][1]) * side + i + corner[c][0]].lerp(rock, stone);
					}
					for (const auto &tet : tets) {
						Corner in[4], air[4];
						int ni = 0, na = 0;
						for (int c = 0; c < 4; c++) {
							const int v = tet[c];
							const Corner q = { pos[index[v]], tint[v], density[index[v]] };
							if (q.d > 0.0f) {
								in[ni++] = q;
							} else {
								air[na++] = q;
							}
						}
						if (ni == 0 || na == 0) {
							continue;
						}
						Vector3 toward_air;
						for (int c = 0; c < na; c++) {
							toward_air += air[c].p / float(na);
						}
						for (int c = 0; c < ni; c++) {
							toward_air -= in[c].p / float(ni);
						}
						if (ni == 1) {
							out.triangle(cross(in[0], air[0]), cross(in[0], air[1]), cross(in[0], air[2]), toward_air);
						} else if (ni == 3) {
							out.triangle(cross(in[0], air[0]), cross(in[1], air[0]), cross(in[2], air[0]), toward_air);
						} else {
							const Corner a = cross(in[0], air[0]), b = cross(in[0], air[1]);
							const Corner c2 = cross(in[1], air[1]), d2 = cross(in[1], air[0]);
							out.triangle(a, b, c2, toward_air);
							out.triangle(a, c2, d2, toward_air);
						}
					}
				}
			}
		}
		Array result;
		result.push_back(out.verts);
		result.push_back(out.normals);
		result.push_back(out.colors);
		return result;
	}

private:
	struct Corner {
		Vector3 p;
		Color c;
		float d;
	};

	// Where the surface cuts the edge from a solid corner to an air corner.
	static Corner cross(const Corner &solid, const Corner &air) {
		const float t = solid.d / (solid.d - air.d);
		return { solid.p.lerp(air.p, t), solid.c.lerp(air.c, t), 0.0f };
	}

	struct Out {
		PackedVector3Array verts;
		PackedVector3Array normals;
		PackedColorArray colors;

		// Godot front faces are clockwise, seen from the air side.
		void triangle(const Corner &a, const Corner &b, const Corner &c, const Vector3 &toward_air) {
			Vector3 n = (c.p - a.p).cross(b.p - a.p);
			if (n.length_squared() < 1e-12) {
				return;
			}
			n = n.normalized();
			const bool flip = n.dot(toward_air) < 0.0f;
			if (flip) {
				n = -n;
			}
			const Corner *order[3] = { &a, flip ? &c : &b, flip ? &b : &c };
			for (const Corner *v : order) {
				verts.push_back(v->p);
				normals.push_back(n);
				colors.push_back(v->c);
			}
		}
	};
};

extern "C" GDExtensionBool GDE_EXPORT atosvoxel_init(GDExtensionInterfaceGetProcAddress get_proc,
		const GDExtensionClassLibraryPtr library, GDExtensionInitialization *initialization) {
	GDExtensionBinding::InitObject init(get_proc, library, initialization);
	init.register_initializer([](ModuleInitializationLevel level) {
		if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
			GDREGISTER_CLASS(VoxelMesher);
		}
	});
	init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init.init();
}
