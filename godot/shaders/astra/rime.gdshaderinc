// Time along the active growth cycle, and two independent warm footprints.
// XY is measured in card points. Z and W are the clear and wet radii.
uniform float phase;
uniform vec4 heat_a;
uniform vec4 heat_b;
uniform sampler2D crystal_map : filter_linear_mipmap, repeat_enable;

float eroded(vec2 p, vec4 warm, float rough) {
	if (warm.w < 0.1) { return 0.0; }
	// Gravity biases the liquid down the pane. The receding meniscus
	// follows the wetter arms of each crystal, with a ragged perimeter.
	vec2 q = p-warm.xy;
	q.y -= warm.w*0.058;
	q *= vec2(1.088+0.052*sin(q.y*0.12),0.957);
	float r = length(q)+1.38*rough;
	return 1.0 - smoothstep(warm.z, warm.w, r);
}

float ice_noise(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.11369, 0.13787));
	v += dot(v, v.yzx + 19.19);
	return fract((v.x + v.y) * v.z);
}

float sparkle(float u) {
	float k = max(0.0, 1.0 - abs(u));
	return k * k * k;
}


// RGB describes the ridges of the ice. Alpha holds a separate field of
// wind-warped moisture, shared by the glass, the metal and the mineral.
// Mirror the coordinates at the boundary, keeping the melt continuous.
uniform sampler2D corona : filter_linear_mipmap, repeat_disable;

float water_field(vec2 p) {
	vec2 uv = abs(fract(p * (0.5/288.0) + vec2(0.11,0.3))*2.0 - 1.0);
	return textureLod(corona,uv,0.9).a;
}

float local_thaw(vec2 p, float mist) {
	return max(eroded(p,heat_a,mist), eroded(p,heat_b,mist));
}

// Thin-film highlights separate the solid ice, its wet lip and bare glass.
float wet_lip(float wet) {
	return 1.0 - smoothstep(0.09,0.45,abs(wet-0.58));
}
