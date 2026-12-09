shader_type canvas_item;
// The tutorial's dark (Coach): the screen dims but for a few rounded holes, soft at their edge; round each hole a warm
// short rays glide off the edge of the thing shown there (the thing lights itself: coach_lit.gdshader).
uniform vec2 size = vec2(390.0, 844.0);
uniform int n = 0;
uniform vec4 holes[8];          // x, y, w, h (points, screen)
uniform float radii[8];         // a corner's round; below 0, its bevel instead (a chamfered plate: -size)
uniform vec4 dim = vec4(0.02, 0.02, 0.03, 0.66);
uniform vec3 warm = vec3(1.0, 0.78, 0.42);
uniform float glow_k = 0.5;     // the light round the holes, breathing
uniform float feather = 12.0;   // the dark's soft edge (points)
uniform float time = 0.0;

float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
float fbm(vec2 q) {
	return vnoise(q) * 0.7 + vnoise(q * 2.03 + 7.1) * 0.3;
}

float sd_round(vec2 p, vec4 h, float r) {
	vec2 c = h.xy + h.zw * 0.5;
	if (r < 0.0) {
		// corners cut at 45 degrees, -r along each side (the kit's plates and buttons)
		vec2 a = abs(p - c);
		vec2 hb = h.zw * 0.5;
		vec2 qb = a - hb;
		float box = length(max(qb, vec2(0.0))) + min(max(qb.x, qb.y), 0.0);
		float cut = (a.x + a.y - (hb.x + hb.y + r)) * 0.70710678;
		return max(box, cut);
	}
	vec2 q = abs(p - c) - (h.zw * 0.5 - vec2(r));
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * size;
	float d = 1e6;
	vec4 hn = vec4(0.0);
	float rn = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= n) break;
		float di = sd_round(p, holes[i], radii[i]);
		if (di < d) { d = di; hn = holes[i]; rn = abs(radii[i]); }   // (a bevel walked round as an arc of its size: near enough for the tongues)
	}
	// the edge's own frame: the way out of it and the way along it
	vec2 c = hn.xy + hn.zw * 0.5;
	vec2 inner = clamp(p, c - hn.zw * 0.5 + vec2(rn), c + hn.zw * 0.5 - vec2(rn));
	// the light starts a little inside the thing's box: its drawn edge sits there (a frame picture's edge is a pixel or
	// two in from its rect), and from the box itself a thin dark line showed between them (9.12)
	float dl = d + 1.6;
	float away = max(dl, 0.0);
	// where along the edge, continuous all round it (sides straight, corners by their arc): the rays keep an even
	// step round the corners too
	vec2 lo = c - hn.zw * 0.5 + vec2(rn);
	vec2 hi = c + hn.zw * 0.5 - vec2(rn);
	float W = hi.x - lo.x;
	float H = hi.y - lo.y;
	float qa = rn * 1.5707963;
	float per = 2.0 * (W + H) + 4.0 * qa;
	float s;
	vec2 rel = p - inner;
	if (p.y < lo.y && p.x >= lo.x && p.x <= hi.x) s = p.x - lo.x;
	else if (p.x > hi.x && p.y < lo.y) s = W + (atan(rel.y, rel.x) + 1.5707963) * rn;
	else if (p.x > hi.x && p.y <= hi.y) s = W + qa + (p.y - lo.y);
	else if (p.x > hi.x) s = W + qa + H + atan(rel.y, rel.x) * rn;
	else if (p.y > hi.y && p.x >= lo.x) s = W + 2.0 * qa + H + (hi.x - p.x);
	else if (p.y > hi.y) s = 2.0 * W + 2.0 * qa + H + (atan(rel.y, rel.x) - 1.5707963) * rn;
	else if (p.y >= lo.y) s = 2.0 * W + 3.0 * qa + H + (hi.y - p.y);
	else s = 2.0 * W + 3.0 * qa + 2.0 * H + (atan(rel.y, rel.x) + 3.1415927) * rn;
	// soft tongues of light off the edge: one plain layer of noise (no fine grain — 9.12, the detailed corona read as a
	// photo of the sun), taken round the edge as round a circle (no seam), flowing outwards and slowly along
	float ang = s / per * 6.2831853;
	vec2 dir = vec2(cos(ang), sin(ang));
	float R0 = per * 0.03;
	// the flow outwards: two layers sliding out, each faded in and out in turn (a radius that kept shrinking with time
	// met the noise's middle after a minute or so and every tongue turned into one fan of stripes — 9.12)
	float t1 = fract(time * 0.12);
	float t2 = fract(time * 0.12 + 0.5);
	float n1 = vnoise(dir * (R0 + away * 0.06 - t1 * 2.5) + vec2(time * 0.05, 3.7));
	float n2 = vnoise(dir * (R0 + away * 0.06 - t2 * 2.5) + vec2(-time * 0.04, 11.3));
	float f = mix(n1, n2, abs(1.0 - 2.0 * t1));
	float tongue = smoothstep(0.35, 0.75, f);
	float ray = tongue * exp(-away / (3.0 + 6.0 * f));
	float dark = dim.a * smoothstep(0.0, feather, d);
	// a bright skin right at the edge, and the rays off it (none past ~9 pt)
	float skin = exp(-away / 2.0);
	float glow = n > 0 ? glow_k * (0.6 * skin + 0.8 * ray) * smoothstep(-0.6, 0.6, dl) : 0.0;
	float a = clamp(dark + glow, 0.0, 1.0);
	vec3 col = dim.rgb * dark + warm * glow;
	COLOR = vec4(col / max(a, 0.001), a);
}
