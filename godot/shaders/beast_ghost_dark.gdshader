shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
// (12.12) the cave bear's head out of the dark (CardDen): not a head of light but a mass of darkness over the skull,
// seen only where the torches catch it — its brow, the ridge of its muzzle, an ear's edge — warm and flickering from
// the left, fainter from the right; through its middle the skull shows dimly. The same uniforms as beast_ghost
// (`show` comes and goes from the neck to the nose), so the Ghost drives it as it is. UV.x: 0 at the neck .. 1 at the nose.
#include "res://shaders/opal.gdshaderinc"

uniform vec3 col : source_color = vec3(1.0, 0.55, 0.25);
uniform float show = 1.0;
uniform float seed = 0.0;
uniform float fill = 0.0;
uniform float smoke = 0.0;
uniform float jaw_a = 0.0;
uniform vec3 jaw_hinge = vec3(0.0);

varying vec3 lp;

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
}

void fragment() {
	// smooth, not faceted: a low-poly shell lit facet by facet read as a cardboard mask
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float fres = 1.0 - abs(dot(n, v));
	float u = UV.x;
	// fur: a soft grain running back along the head, breaking the light up
	float fur = fbm(lp * vec3(14.0, 14.0, 5.0) + seed);
	float nz = fbm(lp * 5.0 + seed + vec3(0.0, -TIME * 0.2, 0.0));
	float th = show * 1.35 - 0.2;
	float d = th - (u * 0.75 + nz * 0.5);
	float on = smoothstep(0.0, 0.12, d);
	// the torches: up and off the card's left and right, each flickering on its own
	float f1 = 0.75 + 0.25 * sin(TIME * 7.3 + 1.0) * sin(TIME * 3.1);
	float f2 = 0.7 + 0.3 * sin(TIME * 6.1 + 4.0) * sin(TIME * 2.3 + 1.0);
	vec3 l1 = normalize(vec3(-0.75, 0.75, 0.35));
	vec3 l2 = normalize(vec3(0.8, 0.6, 0.25));
	float d1 = max(dot(n, l1), 0.0);
	float d2 = max(dot(n, l2), 0.0);
	// lit only where it grazes: its outline caught by the firelight — strongest on the side the torch is, a faint line
	// on the other (a ridge, a brow, an ear), not the faces turned to us
	float rim = pow(smoothstep(0.25, 1.0, fres), 2.0);
	float lit = rim * (0.22 + d1 * f1 + 0.45 * d2 * f2) * (0.5 + 1.0 * fur * fur);
	vec3 c = col * lit * 1.5 + vec3(0.006, 0.004, 0.003);
	// the muzzle is nearer the light: a little more of it
	c *= 0.75 + 0.5 * smoothstep(0.55, 0.95, u);
	// darkness, thick at the silhouette and thinner in the middle — the skull a shape inside it
	float body = 0.42 + 0.5 * smoothstep(0.05, 0.75, fres);
	c *= smoothstep(0.0, 0.3, u);
	ALBEDO = c;
	ALPHA = clamp((body + lit * 0.4) * on * smoothstep(0.0, 0.35, u), 0.0, 0.95);
}
