shader_type spatial;
render_mode cull_disabled, specular_disabled;

void fragment() {
	// Flat low-poly shading from screen derivatives, so meshes can stay indexed.
	vec3 n = cross(dFdx(VERTEX), dFdy(VERTEX));
	// Edge-on triangles give a zero cross product. normalize() of it is NaN,
	// and glow spreads one NaN pixel into a large white disc.
	NORMAL = dot(n, n) > 1e-24 ? normalize(n) : VIEW;
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.95;
}
