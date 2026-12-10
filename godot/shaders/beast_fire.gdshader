// The steed's fire (SpecBeastFx.Steed): flame blown from its nostrils — the same mesh of puffs as the breath's steam
// (beast_steam.gdshader: each quad at the nose, its corner in UV2, its own phase in COLOR), but one blast at a time,
// driven from outside: `t` runs 0..1 over the blast (below 0: nothing). White-hot at the nose, yellow, orange, red as
// it flies and swells, gone to nothing; added light.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/opal.gdshaderinc"

uniform vec3 dir = vec3(0.0, 0.1, 1.0);
uniform float reach = 0.6;
uniform float size = 0.06;
uniform float t = -1.0;

varying float age;
varying vec2 cor;
varying float seed;

void vertex() {
	float born = COLOR.r * 0.55;
	age = t < 0.0 ? -1.0 : (t - born) / 0.45;
	vec3 c = VERTEX;
	float a = clamp(age, 0.0, 1.0);
	vec3 side = normalize(cross(dir, vec3(0.0, 1.0, 0.0)) + vec3(1e-4));
	c += dir * reach * (1.0 - pow(max(1.0 - a, 0.0), 2.4)) + vec3(0.0, a * a * reach * 0.28, 0.0)
		+ side * (COLOR.g - 0.5) * reach * 0.42 * a + vec3(0.0, (COLOR.b - 0.5) * reach * 0.3 * a, 0.0);
	float sc = length(MODEL_MATRIX[0].xyz);
	vec4 vc = MODELVIEW_MATRIX * vec4(c, 1.0);
	vc.xy += UV2 * size * sc * (0.5 + 3.4 * a);
	POSITION = PROJECTION_MATRIX * vc;
	cor = UV2;
	seed = COLOR.r * 40.0 + COLOR.g * 13.0;
}

void fragment() {
	float d = length(cor);
	// tongues: the puff's edge torn by noise running the way it flies
	float n = fbm(vec3(cor * 2.2 + seed, TIME * 2.5));
	float a = smoothstep(1.0, 0.15, d + (n - 0.5) * 1.1);
	float life = step(0.0, age) * (1.0 - smoothstep(0.35, 1.0, age)) * smoothstep(0.0, 0.05, age);
	float heat = clamp(1.0 - age * 1.15, 0.0, 1.0) * (0.55 + 0.45 * (1.0 - d));
	vec3 c = mix(vec3(0.75, 0.1, 0.02), vec3(1.0, 0.5, 0.08), smoothstep(0.1, 0.5, heat));
	c = mix(c, vec3(1.0, 0.92, 0.6), smoothstep(0.55, 0.95, heat));
	float k = clamp(a * life * 0.85, 0.0, 1.0);
	// (a see-through picture: the strength goes in ALPHA, the colour comes out the same — as the other added lights)
	ALBEDO = c;
	ALPHA = k;
}
