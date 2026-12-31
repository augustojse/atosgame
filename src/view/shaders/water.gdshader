shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;

void fragment() {
	float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.02, 0.16, 0.24), vec3(0.25, 0.55, 0.65), fresnel);
	ALPHA = 0.78 + 0.2 * fresnel;
	ROUGHNESS = 0.35;
}
