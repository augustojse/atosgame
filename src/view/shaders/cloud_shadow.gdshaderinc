// Soft shadows of the clouds that move over the land. WorldLight sets the values.

// The floating origin plus the cloud drift, so a shadow stays put on a rebase.
global uniform vec3 cloud_origin;
// 0 at night and in space.
global uniform float cloud_strength;

float cloud_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float cloud_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(cloud_hash(i), cloud_hash(i + vec3(1, 0, 0)), f.x),
			mix(cloud_hash(i + vec3(0, 1, 0)), cloud_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(cloud_hash(i + vec3(0, 0, 1)), cloud_hash(i + vec3(1, 0, 1)), f.x),
			mix(cloud_hash(i + vec3(0, 1, 1)), cloud_hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

// The share of sunlight that reaches a point of the drawn world.
float cloud_shadow(vec3 world) {
	float n = cloud_noise((world + cloud_origin) / 140.0);
	return 1.0 - cloud_strength * smoothstep(0.45, 0.7, n);
}
