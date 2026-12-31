shader_type spatial;
render_mode cull_disabled, specular_disabled;

void fragment() {
	// Flat low-poly shading from screen derivatives, so meshes can stay indexed.
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.95;
}
