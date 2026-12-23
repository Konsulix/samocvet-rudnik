shader_type spatial;
// The interface's calm gold on real things (the lantern, the chains: KitMetal). Unlit on purpose: the light is read off
// the same six tones as the frames' (art/astra/find_frame.py, "calm"), so a thing and the frame it hangs on are one metal.
// The flame inside a lantern warms what faces it.
render_mode unshaded, shadows_disabled;
uniform vec3 flame_at = vec3(0.0);      // in the world, points
uniform float flame_k = 0.0;            // 0: no flame near
uniform float flame_r = 40.0;           // how far its light goes
uniform float unit = 1.0;               // the thing's own size, points: its scratches keep to it
varying vec3 v_w;
varying vec3 v_o;
const vec3 TONE[6] = { vec3(0.0080, 0.0048, 0.0044),
	vec3(0.0612, 0.0296, 0.0144),
	vec3(0.2307, 0.1221, 0.0423),
	vec3(0.4678, 0.2961, 0.1170),
	vec3(0.7305, 0.5520, 0.2874),
	vec3(0.9216, 0.8070, 0.6038) };
const float STOP[6] = { 0.0, 0.25, 0.48, 0.68, 0.92, 1.17 };

vec3 tone(float l) {
	vec3 c = TONE[0];
	for (int i = 1; i < 6; i++) c = mix(c, TONE[i], clamp((l - STOP[i - 1]) / (STOP[i] - STOP[i - 1]), 0.0, 1.0));
	return c;
}
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_o = VERTEX;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float face = clamp(n.z, 0.0, 1.0);
	// a lamp up on the left, a narrow window beside it, the dark of the room below, a thin cold edge on the right
	float key = dot(n, normalize(vec3(-0.50, 0.62, 0.60)));
	float l = 0.13 + 0.46 * smoothstep(-0.30, 1.0, key);
	l += 0.42 * smoothstep(0.86, 0.985, key);
	l += 0.16 * exp(-pow((n.x + 0.72) / 0.10, 2.0)) + 0.20 * exp(-pow((n.x - 0.80) / 0.09, 2.0));
	l -= 0.16 * smoothstep(0.1, -0.9, n.y);
	l *= mix(0.42, 1.0, smoothstep(0.0, 0.34, face));     // its outline goes dark, as a drawn thing's
	// old brass: dull in patches, fine scratches round it
	float px = length(fwidth(v_o)) * 60.0;
	float dull = vn(v_o * 7.0 / unit) * 0.6 + vn(v_o * 19.0 / unit) * 0.4;
	float fine = vn(v_o * vec3(24.0, 90.0, 24.0) / unit);
	l *= 0.86 + 0.26 * dull;
	l += (fine - 0.5) * 0.10 * clamp(1.4 - px, 0.0, 1.0);
	vec3 c = tone(clamp(l, 0.0, 1.17));
	if (flame_k > 0.0) {
		vec3 to = flame_at - v_w;
		float d = length(to) / flame_r;
		vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		float w = clamp(dot(nw, normalize(to)) * 0.75 + 0.25, 0.0, 1.0) / (1.0 + 7.0 * d * d);
		c += (c * 2.2 + vec3(0.05, 0.02, 0.003)) * vec3(1.0, 0.50, 0.16) * w * flame_k;
	}
	ALBEDO = c;
}
