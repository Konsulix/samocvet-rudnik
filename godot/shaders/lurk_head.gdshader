shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;
// (14.12) The lurker's head in the swamp on its card (CardLurker): not a head of light but a dark wet mass — scaled,
// near black, the sky's glints sliding on its wet back; where it breaks the water a bright meniscus line; under the
// water only a darker shape in the peat. Drawn in a layer of its own (transparent), laid over the panel's water.
// The same jaw as the ghosts' (an open crocodile's for the lunge). UV.x: 0 at the neck .. 1 at the nose.
#include "res://shaders/opal.gdshaderinc"

uniform float show = 1.0;
uniform float jaw_a = 0.0;
uniform vec3 jaw_hinge = vec3(0.0);
uniform float cut_y = -1000000.0;    // the water's level, in the mesh's own y
uniform float cut_soft = 0.03;
uniform float wet = 0.0;             // just out of the water: streaming wet, brighter glints

varying vec3 lp;
varying float wy;

void vertex() {
	lp = VERTEX;
	if (jaw_a != 0.0 && UV.y > 0.0) {
		vec3 q = VERTEX - jaw_hinge;
		float a = jaw_a * UV.y;
		float c = cos(a);
		float s = sin(a);
		q.yz = vec2(q.y * c - q.z * s, q.y * s + q.z * c);
		VERTEX = q + jaw_hinge;
	}
	wy = VERTEX.y;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	// scutes: a bumpy, plated skin — the normal broken by cells along the head
	float sc = fbm(lp * vec3(22.0, 22.0, 9.0));
	float sc2 = fbm(lp * vec3(55.0, 55.0, 30.0) + 3.0);
	n = normalize(n + vec3(sc - 0.5, 0.0, sc2 - 0.5) * 0.9);
	float fres = 1.0 - abs(dot(n, v));
	// the light: the sky up and off the left
	vec3 l = normalize(vec3(-0.5, 0.8, 0.45));
	float dif = max(dot(n, l), 0.0);
	vec3 h = normalize(l + v);
	float spec = pow(max(dot(n, h), 0.0), 40.0) * (1.0 + 1.5 * wet);
	vec3 skin = mix(vec3(0.012, 0.016, 0.009), vec3(0.05, 0.06, 0.03), smoothstep(0.35, 0.7, sc));
	// the scutes' ridges catch the light; the sky along its outline (wet: it shines)
	vec3 c = skin * (0.25 + 0.8 * dif) + vec3(0.8, 0.88, 0.75) * spec * smoothstep(0.25, 0.65, sc2 + 0.15) + vec3(0.08, 0.1, 0.08) * pow(fres, 3.0);
	// above the water: the head itself; under it: a darker shape seen through the peat, fading with depth
	float above = smoothstep(cut_y - cut_soft, cut_y + cut_soft, wy);
	float under_d = clamp((cut_y - wy) / max(cut_soft * 8.0, 1e-4), 0.0, 1.0);
	float a = mix(0.55 * (1.0 - under_d), 0.97, above);
	c = mix(vec3(0.004, 0.008, 0.004), c, above);
	// the meniscus: a bright thin line where it breaks the surface
	float z = (wy - cut_y) / max(cut_soft * 0.5, 1e-4);
	c += vec3(0.45, 0.5, 0.42) * exp(-z * z) * 0.8;
	a = max(a, exp(-z * z) * 0.8);
	ALBEDO = c;
	ALPHA = a * clamp(show, 0.0, 1.0) * smoothstep(0.0, 0.15, UV.x);
}
