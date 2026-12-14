// The beast's ghost (SpecBeastFx): the living head over the skull, made of cold light — a low-poly shell, each facet
// lit by how it turns from the eye (bright at the rim, faint face-on), a band of light sweeping it. It comes and goes:
// `show` (0..1) dissolves it in from the neck to the nose, a burning edge where it forms, and away again; at the neck
// it always thins out to nothing. UV.x: 0 at the neck .. 1 at the nose.
#include "res://shaders/opal.gdshaderinc"

uniform vec3 col : source_color = vec3(0.45, 0.9, 1.0);
uniform float show = 1.0;
uniform float seed = 0.0;
// (2.12, the deer: its skull hangs face-on, and a shell lit only at its rim was a faint outline) light on the facets
// that face the eye too
uniform float fill = 0.0;
// (2.12, the steed: a head of steam, not of light) the facets go: billows of noise drifting up over the shell, its
// edge of forming torn and moving
uniform float smoke = 0.0;

// (2.12, the tyrannosaur's head of heat: a shell of its own skull, whose jaw is one mesh with the rest) the lower jaw
// — the points marked in UV.y — turned about the hinge by `jaw_a` (radians, opening; below 0 it shuts)
uniform float jaw_a = 0.0;
uniform vec3 jaw_hinge = vec3(0.0);

// (14.12, the alligator's lurker on its card: a head lying in the swamp) below the water's level `cut_y` (the
// mesh's own y) it is dimmed to `cut_under` — under the water; 1 (the default): no water
uniform float cut_y = -1000000.0;
uniform float cut_under = 1.0;
uniform float cut_soft = 0.03;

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
	// flat facets: each its own normal
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float fres = 1.0 - abs(dot(n, normalize(VIEW)));
	float u = UV.x;
	// dissolving in and out: noise over the shell, the threshold running from the neck to the nose
	float nz = fbm(lp * 6.0 + seed + vec3(0.0, -TIME * 0.35, 0.0) * smoke);
	float th = show * 1.35 - 0.2;
	float d = th - (u * 0.75 + nz * 0.5);
	float on = smoothstep(0.0, 0.06, d);
	float edge = smoothstep(0.0, 0.05, d) * (1.0 - smoothstep(0.05, 0.16, d));
	float sweep = pow(0.5 + 0.5 * sin(lp.y * 18.0 - TIME * 2.5 + seed), 12.0);
	float shimmer = 0.75 + 0.25 * sin(TIME * 3.0 + h3(floor(lp * 20.0)) * 20.0);
	vec3 c = col * (pow(max(fres, 0.0), 2.2) * 1.4 + 0.05 + sweep * 0.25 + fill * (0.35 + 0.65 * fres) * (0.7 + 0.3 * nz)) * shimmer;
	c = c * on + mix(col, vec3(1.0), 0.6) * edge * 2.2;
	if (smoke > 0.0) {
		float bil = fbm(lp * 3.2 + vec3(seed, -TIME * 0.5, TIME * 0.12));
		float wisp = fbm(lp * 9.0 + vec3(0.0, -TIME * 0.9, seed));
		// (thin in places, thick in others, the thin places drifting: a first one was a white shell)
		float thick = smoothstep(0.3, 0.75, fbm(lp * 2.3 + vec3(seed * 2.0, -TIME * 0.3, TIME * 0.1)));
		vec3 sm = (col * (0.1 + 0.9 * bil * bil * (0.3 + 0.7 * thick) + 0.5 * pow(max(fres, 0.0), 2.5)) + vec3(1.0, 0.75, 0.3) * pow(max(wisp, 0.0), 3.0) * (0.3 + 0.7 * thick) * 1.4) * on
			+ mix(col, vec3(1.0), 0.4) * edge * 0.6;
		c = mix(c, sm, smoke);
	}
	c *= smoothstep(0.0, 0.3, u);
	if (cut_under < 1.0) {
		float above = smoothstep(cut_y - cut_soft, cut_y + cut_soft, wy);
		// the waterline round it: a bright thin line where it breaks the surface
		float lz = (wy - cut_y) / max(cut_soft * 0.6, 1e-4);
		float line = exp(-lz * lz);
		c = c * mix(cut_under, 1.0, above) + col * line * 0.6 * show;
	}
	ALBEDO = c;
	// (a see-through picture - the inventory's tiles: added with an alpha of 1, every pixel it covers became opaque,
	// a black shape round the light; the strength goes in ALPHA, the colour comes out the same - fungi_halo too)
	float lum_a = clamp(max(max(ALBEDO.r, ALBEDO.g), ALBEDO.b), 0.0, 1.0);
	ALPHA = lum_a;
	ALBEDO /= max(lum_a, 1e-4);
}
