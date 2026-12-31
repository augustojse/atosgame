shader_type sky;

uniform vec3 up_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
// 0 on the ground, 1 above the atmosphere.
uniform float space = 0.0;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	float elevation = dot(EYEDIR, up_dir);
	float sun_height = dot(sun_dir, up_dir);
	float day = smoothstep(-0.15, 0.2, sun_height);
	vec3 zenith = mix(vec3(0.004, 0.006, 0.02), vec3(0.10, 0.28, 0.62), day);
	vec3 horizon = mix(vec3(0.02, 0.03, 0.08), vec3(0.50, 0.70, 0.80), day);
	float dusk = (1.0 - smoothstep(0.0, 0.35, abs(sun_height)));
	horizon = mix(horizon, vec3(0.85, 0.40, 0.35), dusk * max(dot(EYEDIR, sun_dir), 0.0));
	vec3 air = mix(horizon, zenith, pow(clamp(elevation, 0.0, 1.0), 0.55));

	float star = step(0.9975, hash(floor(EYEDIR * 280.0)));
	vec3 void_color = vec3(0.001, 0.002, 0.006) + vec3(star);
	float thin = max(space, (1.0 - day) * 0.85);
	vec3 color = mix(air, void_color, thin);
	// A thin atmosphere rim seen from orbit.
	float rim = exp(-abs(elevation + 0.72 * space) * 26.0) * space;
	color += vec3(0.10, 0.30, 0.55) * rim;

	float sun = dot(EYEDIR, sun_dir);
	color += vec3(1.0, 0.9, 0.7) * (smoothstep(0.9994, 0.9997, sun) * 8.0 + pow(max(sun, 0.0), 200.0) * 0.4);
	// A ringed neighbour world, the next destination.
	vec3 other = normalize(vec3(-0.45, 0.35, -0.82));
	float disc = smoothstep(0.9965, 0.9968, dot(EYEDIR, other));
	float lit = clamp(dot(normalize(EYEDIR - other * 0.9966), sun_dir) * 0.6 + 0.6, 0.1, 1.0);
	color = mix(color, vec3(0.55, 0.35, 0.60) * lit, disc * (0.55 + 0.45 * thin));
	COLOR = color;
}
