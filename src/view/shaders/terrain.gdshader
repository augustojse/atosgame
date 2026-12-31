shader_type spatial;
render_mode cull_disabled, specular_disabled;

void fragment() {
	// Interpolation at triangle edges can leave the 0..1 range with MSAA, and
	// pow() of a negative number is not a number.
	// Sunlit ground reads too pale at full strength.
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * 0.65;
	ROUGHNESS = 0.95;
}
