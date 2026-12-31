#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/fast_noise_lite.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
using namespace godot;

// Same work as chunk_gd.gd: one cube-sphere terrain chunk.
class ChunkBuilder : public RefCounted {
	GDCLASS(ChunkBuilder, RefCounted)
protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("build", "noise", "u0", "v0", "size", "n", "radius", "amp"), &ChunkBuilder::build);
	}
public:
	Array build(const Ref<FastNoiseLite> &noise, double u0, double v0, double size, int n, double radius, double amp) {
		PackedVector3Array verts, normals;
		PackedInt32Array idx;
		verts.resize(n * n); normals.resize(n * n); idx.resize((n - 1) * (n - 1) * 6);
		Vector3 *v = verts.ptrw(); Vector3 *nm = normals.ptrw(); int32_t *ix = idx.ptrw();
		for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) {
			Vector3 d = Vector3(u0 + size * x / (n - 1), v0 + size * y / (n - 1), 1.0).normalized();
			double h = noise->get_noise_3dv(d * radius) * amp;
			v[y * n + x] = d * (radius + h);
		}
		for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) {
			Vector3 dx = v[y * n + MIN(x + 1, n - 1)] - v[y * n + MAX(x - 1, 0)];
			Vector3 dy = v[MIN(y + 1, n - 1) * n + x] - v[MAX(y - 1, 0) * n + x];
			nm[y * n + x] = dx.cross(dy).normalized();
		}
		int k = 0;
		for (int y = 0; y < n - 1; y++) for (int x = 0; x < n - 1; x++) {
			int a = y * n + x, b = a + 1, c = a + n, e = c + 1;
			ix[k++] = a; ix[k++] = b; ix[k++] = c; ix[k++] = b; ix[k++] = e; ix[k++] = c;
		}
		Array out; out.resize(Mesh::ARRAY_MAX);
		out[Mesh::ARRAY_VERTEX] = verts; out[Mesh::ARRAY_NORMAL] = normals; out[Mesh::ARRAY_INDEX] = idx;
		return out;
	}
};

static void init(ModuleInitializationLevel l) { if (l == MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(ChunkBuilder); }
static void term(ModuleInitializationLevel l) {}
extern "C" GDExtensionBool GDE_EXPORT bench_init(GDExtensionInterfaceGetProcAddress a, const GDExtensionClassLibraryPtr b, GDExtensionInitialization *c) {
	GDExtensionBinding::InitObject o(a, b, c);
	o.register_initializer(init); o.register_terminator(term);
	o.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return o.init();
}
