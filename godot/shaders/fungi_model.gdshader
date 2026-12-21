// Mushrooms from scans and models (SpecFungi, assets/specimen/fungi): each mesh wears the colour and the relief baked
// from the full scan (prototype/tools/mushrooms/shroom_prep.py). The instance colour tints one mushroom of a cluster a
// little apart from the next. `glow`: the glowing mycena — a pale mushroom whose cap gives the light (the gills under
// it brightest, the stem only a trace), breathing, brighter still when the room goes dark (the ultraviolet flash of a
// fluorescent find). The soft light round the cap is its own square (fungi_halo.gdshader).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D tex_d : source_color, filter_linear_mipmap;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float gain = 1.0;
uniform float sat = 1.0;
uniform float rough = 0.55;
uniform float glow = 0.0;
uniform float sway = 0.0;   // (the flowers, SpecFlora: the top leans to and fro, each plant to its own beat — the instance's alpha)
uniform float perch_time = -1.0; // share the clock with a butterfly's feet on a moving flower
uniform float back_k = 1.0;   // (how much light comes through from behind: a petal's full, a crab's shell or a sea shell little)
// (the sea's weed, SpecReef: the small fish swimming through it push it aside — where each fish is (world) and how wide:
// w 0 for none)
uniform vec4 push0 = vec4(0.0, -1000.0, 0.0, 0.0);
uniform vec4 push1 = vec4(0.0, -1000.0, 0.0, 0.0);
uniform vec4 push2 = vec4(0.0, -1000.0, 0.0, 0.0);
uniform vec3 glow_col = vec3(0.03, 0.6, 0.17);
uniform float cap_from = 0.62;
// (19.11) a sea star alive: now and then one arm curls its tip up and lays it down again, an arm at a time round it,
// slowly; arms: how many (sunflower star: many), arm_r: its reach in the model, phase: its own beat
uniform float arm_lift = 0.0;
uniform float arms = 5.0;
uniform float arm_r = 0.5;
uniform float arm_ph = 0.0;   // (the cap: this far up the mushroom, of its height)
// (26.11) wings beating (the chameleon's prey, an insect scan with its wings spread flat, CardChameleon): what lies out
// beyond the hinge line (x along the body, at height y, z off the middle) turns about it; flap — the swing (0 none),
// flap_ph — the beat; the fore pair (ahead of hinge.x) a little behind the hind
uniform float flap = 0.0;
uniform float flap_ph = 0.0;
uniform vec3 flap_hinge = vec3(0.0, 0.1, 0.035);
// (26.11) what lies past this line stays (x beyond flap_tail.x + flap_tail.y·|z|): the abdomen, bent a little aside in
// the scan, flapped with a wing
uniform vec2 flap_tail = vec2(-0.06, 1.5);
global uniform float fluor_uv;
varying vec3 v_op;
varying vec3 v_on;
#include "res://shaders/astra/life_sway.gdshaderinc"

void vertex() {
	if (arm_lift > 0.0) {
		vec2 cxz = VERTEX.xz;
		float rr = length(cxz) / arm_r;
		float an = atan(cxz.y, cxz.x);
		// which arm moves now: it steps round the star every few seconds, rests in between
		float cyc = TIME * 0.22 + arm_ph;
		float which = floor(cyc) * 2.39996;
		float u = fract(cyc);
		float up = smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.55, 0.95, u));
		// (one arm: the angle off the moving one, wrapped round; an arm's width is a share of the circle)
		float da = abs(mod(an - which + 3.14159, 6.28318) - 3.14159);
		float near = exp(-((da * arms / 2.6) * (da * arms / 2.6)));
		float lift = up * near * smoothstep(0.25, 1.0, rr);
		VERTEX.y += lift * lift * arm_lift * arm_r;
		VERTEX.xz *= 1.0 - lift * 0.08;
	}
	if (flap > 0.0) {
		float az = abs(VERTEX.z);
		float w = smoothstep(flap_hinge.z, flap_hinge.z + 0.03, az) * smoothstep(flap_hinge.y - 0.04, flap_hinge.y - 0.015, VERTEX.y);
		w *= 1.0 - smoothstep(flap_tail.x + flap_tail.y * az - 0.02, flap_tail.x + flap_tail.y * az + 0.02, VERTEX.x);
		if (w > 0.0) {
			float sz = sign(VERTEX.z);
			// (26.11: a torn fan by the right wing) both pairs in step: the scan has long thin faces bridging fore and hind
			// wings near their roots, flat while they lie together, a sheet torn across once they part
			float a = (0.2 + flap * sin(flap_ph)) * w;
			float dy = VERTEX.y - flap_hinge.y;
			float dz = az - flap_hinge.z;
			float ca = cos(a), sa = sin(a);
			VERTEX.y = flap_hinge.y + dz * sa + dy * ca;
			VERTEX.z = sz * (flap_hinge.z + dz * ca - dy * sa);
			float ny = NORMAL.y, nz = NORMAL.z * sz;
			NORMAL.y = nz * sa + ny * ca;
			NORMAL.z = sz * (nz * ca - ny * sa);
		}
	}
	v_op = VERTEX;
	v_on = NORMAL;
	if (sway > 0.0) {
		float ph = COLOR.a * 40.0;
		float h = VERTEX.y * VERTEX.y;
		float tip = smoothstep(0.10, 1.0, VERTEX.y);
		VERTEX += hand_bend(MODEL_MATRIX, VERTEX, vec3(0.0, 1.0, 0.0), tip * (0.16 + sway));
		float t = perch_time < 0.0 ? TIME : perch_time;
		VERTEX.x += (sin(t * 1.15 + ph) + 0.4 * sin(t * 2.7 + ph * 1.7)) * sway * h;
		VERTEX.z += cos(t * 0.9 + ph * 1.3) * sway * 0.7 * h;
		// (a fish passing: the stalk bends away from it, the more the higher up it — its foot stays in the rock)
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 shove = vec3(0.0);
		for (int i = 0; i < 3; i++) {
			vec4 q = i == 0 ? push0 : i == 1 ? push1 : push2;
			if (q.w <= 0.0) continue;
			vec3 d = wp - q.xyz;
			float dl = length(d);
			// (19.11) a soft nudge aside, not a hollow: pushed out to a fixed distance, the stalks inside the fish's
			// reach piled up on a sphere round it — "a huge ball" in the weed. Now each moves a share of its own way out,
			// most at a middle distance, little right at the fish and little far off
			float k = smoothstep(0.0, q.w * 0.7, dl) * (1.0 - smoothstep(q.w * 0.7, q.w * 1.8, dl));
			shove += normalize(d + vec3(0.0001)) * k * q.w * 0.3;
		}
		mat3 inv = inverse(mat3(MODEL_MATRIX));
		VERTEX += inv * shove * smoothstep(0.05, 0.6, VERTEX.y);
	}
}

void fragment() {
	vec3 c = texture(tex_d, UV).rgb;
	float l = dot(c, vec3(0.3, 0.5, 0.2));
	c = mix(vec3(l), c, sat) * gain * tint * COLOR.rgb;
	ALBEDO = c;
	// (the relief only on the side it was baked for: on a petal's far side it turned the normal into the petal, and
	// where a petal curls over — a rose's heart — that side went black)
	NORMAL_MAP = FRONT_FACING ? texture(tex_n, UV).rgb : vec3(0.5, 0.5, 1.0);
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	// (thin flesh: a little of the light behind comes through)
	BACKLIGHT = c * 0.2 * back_k;
	// the far side of a petal or a leaf (a scan is one thin sheet): lit through from the side the light falls on, as a
	// thin petal is — left at the flesh's 0.2 it went black where a petal curls over (the roses' hearts)
	if (!FRONT_FACING) BACKLIGHT = c * 0.6 * back_k;
	float under = smoothstep(0.15, -0.45, normalize(v_on).y);
	float cap = smoothstep(cap_from, cap_from + 0.26, v_op.y);
	float br = (0.8 + 0.2 * sin(TIME * 1.3 + v_op.y * 4.0)) * (1.0 + fluor_uv * 1.5);
	// (the hottest of it goes a little white, as a light does)
	vec3 gc = glow_col + vec3(0.1, 0.12, 0.1) * under * cap;
	EMISSION = glow * gc * mix(0.05, 0.5 + 0.5 * under, cap) * br * (0.45 + 0.55 * l);
}
