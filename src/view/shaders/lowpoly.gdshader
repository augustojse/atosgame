shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Vertex alpha below 1 marks bioluminescent parts.
uniform float glow = 1.0;
uniform float sway = 0.0;

void vertex() {
	float bend = sway * max(VERTEX.y, 0.0);
	// Neighbour plants sway out of step.
	float phase = MODEL_MATRIX[3].x + MODEL_MATRIX[3].z + float(INSTANCE_ID) * 0.7;
	VERTEX.x += sin(TIME * 1.3 + phase + VERTEX.y * 0.3) * bend;
}

void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = c;
	ROUGHNESS = 0.9;
	EMISSION = c * (1.0 - COLOR.a) * glow;
}
