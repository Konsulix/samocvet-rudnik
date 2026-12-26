// Colour swatches and both atlases are data in display space. Mobile
// spatial shaders write linear values. One shared hearth rhythm drives
// the coal bed, the light on the masonry and its broken floor reflection.
vec3 cabinet_linear(vec3 c) {
	vec3 v = clamp(c, vec3(0.0), vec3(1.0));
	return v * (v * (v * 0.305306 + 0.682171) + 0.012523);
}

float hearth_pulse(float t) {
	return 1.0 + 0.059 * sin(7.7*t + 1.6*sin(t*4.8)) + 0.036 * sin(18.5*t) + 0.028 * sin(t*31.7);
}

float wick_pulse(float t, float phase) {
	return 1.0 + 0.018 * sin(t*4.2 + phase) + 0.012 * sin(t*11.7 + 1.3*sin(phase + t*7.9));
}

vec3 cabinet_dir(vec3 v) {
	return v * inversesqrt(max(0.000001, dot(v,v)));
}

// A soft shoulder for candlelight. Keep colour in the timber near a wick.
vec3 cabinet_rolloff(vec3 c) {
	vec3 excess = max(c - 0.677, vec3(0.0));
	return min(c, vec3(0.677)) + excess / (1.0 + 3.09 * excess);
}
