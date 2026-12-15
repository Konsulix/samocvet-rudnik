shader_type canvas_item;
render_mode blend_premul_alpha;
// (15.12) The fern's spring (CardSpring): its card's brass frame, stone and moss. Only on the brass band of the card
// (inside its rounded outline, outside the stone's window) and on the ribbon over the panel:
//  - while it is stone, a crust of shale lies over the brass in patches (a scan of rock, rock_surface), darker at its
//    broken edges;
//  - spring cracks it away from the roots of the clumps outward (`crack_r`), and moss (a scan, concrete_moss) creeps
//    over the bare brass from the same roots (`moss_r`), damp, with a dew glint;
//  - as the spring goes the moss browns (`dry`), draws back, and the crust closes over again.
// Premultiplied. Lengths in the card's points.

uniform vec2 size = vec2(360.0, 600.0);
uniform float r = 19.5;
uniform float frame_in = 7.0;
uniform float win_r = 15.0;
uniform float now = 0.0;
uniform vec4 panel = vec4(0.0);    // the info panel in the card's points: x, y, width
uniform float panel_r = 22.0;
uniform vec2 rim_x = vec2(9.0, 351.0);
uniform float rim_w = 5.6;
uniform float rim_up = 46.0;
uniform vec4 flags[2];             // the ribbons' boxes: nothing over them
uniform vec2 roots[10];            // where the clumps come from (card points)
uniform int n_roots = 0;
uniform float crack_r = 0.0;       // the crust gone this far round each root
uniform float moss_r = 0.0;        // the moss this far round each root
uniform float dry = 0.0;           // the moss browning, 0..1
uniform sampler2D crust_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_nrm : filter_linear_mipmap, repeat_enable;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.1 + 7.3) * 0.3 + vn(p * 4.3 + 3.1) * 0.15;
}
float sd_box(vec2 p, vec2 b, float rr) {
	vec2 q = abs(p) - b + rr;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rr;
}

void fragment() {
	vec2 p = UV * size;
	vec2 c = size * 0.5;
	float sd = -sd_box(p - c, c, r);
	float win = sd_box(p - c, c - vec2(frame_in), win_r);
	// the ribbon over the panel (as the lurker's frame: Reveal.rim_path, an ellipse round each of the panel's corners)
	vec2 pq = p - vec2(panel.x, panel.y);
	float pr = panel_r;
	float rw = rim_w;
	float rd;
	float yc = pr;
	if (pq.y < yc && (pq.x < pr || pq.x > panel.z - pr)) {
		bool left = pq.x < pr;
		vec2 cc2 = left ? vec2(pr, yc) : vec2(panel.z - pr, yc);
		float ax = left ? cc2.x - (rim_x.x - panel.x) : (rim_x.y - panel.x) - cc2.x;
		float ay = pr + rw * 0.5;
		vec2 q = (pq - cc2) / vec2(ax, ay);
		float e = length(q);
		vec2 dir = q / max(e, 0.0001);
		rd = (e - 1.0) * length(dir * vec2(ax, ay));
	} else if (pq.x < pr || pq.x > panel.z - pr) {
		rd = min(abs(p.x - rim_x.x), abs(p.x - rim_x.y));
	} else {
		rd = -pq.y - rw * 0.5;
	}
	float rib = smoothstep(rw * 0.5 + 2.0, rw * 0.5, abs(rd)) * step(-0.5, sd);
	if (pq.y > yc) rib *= smoothstep(yc + rim_up, yc, pq.y);
	for (int i = 0; i < 2; i++) {
		vec4 f = flags[i];
		if (f.z > 0.0 && p.x > f.x && p.x < f.x + f.z && p.y > f.y && p.y < f.y + f.w) rib = 0.0;
	}
	float band = smoothstep(-0.5, 1.0, sd) * smoothstep(-0.8, 0.6, win);
	// (the moss is no paint on the band: in clumps, and spilling over the brass's inner edge, ragged, up to ~8 pt)
	float spill = smoothstep(-0.5, 1.0, sd) * smoothstep(-9.0, -1.0, win + (fbm(p * 0.11 + 51.0) - 0.5) * 12.0);
	float m = max(band, rib);
	if (max(m, spill) <= 0.001 || moss_r <= 0.0 && m <= 0.001) { COLOR = vec4(0.0); }
	else {
		// how far from the nearest root, a little ragged
		float dr = 1e6;
		for (int i = 0; i < 10; i++) {
			if (i >= n_roots) break;
			dr = min(dr, distance(p, roots[i]));
		}
		float rag = (fbm(p * 0.045 + 3.0) - 0.5) * 70.0;
		// the crust of stone: patches over the brass, gone near the roots as the spring cracks it
		float patchy = fbm(p * 0.035 + 11.0);
		float gone = smoothstep(crack_r - 12.0, crack_r + 12.0, dr + rag);
		float ac = smoothstep(0.42, 0.5, patchy) * gone * m;
		vec3 cc = vec3(0.0);
		if (ac > 0.0) {
			cc = texture(crust_tex, p / 210.0).rgb * vec3(0.62, 0.6, 0.58);
			// darker where it broke: along the crust's own edge, and flakes of it at the crack's front
			float edge = smoothstep(0.5, 0.43, patchy) + (1.0 - smoothstep(0.0, 0.5, gone)) * 0.8;
			cc *= 1.0 - 0.45 * clamp(edge, 0.0, 1.0);
		}
		// the moss in clumps over the bare brass and over its inner edge, out from the roots; browning as it goes
		// (crisp clumps with a downy fringe: the edge set by the fine noise of the moss itself)
		float grow_k = 1.0 - smoothstep(moss_r - 18.0, moss_r + 6.0, dr + rag * 0.8);
		float fringe = (vn(p * 0.9 + 5.0) - 0.5) * 0.09 + (vn(p * 2.3 + 9.0) - 0.5) * 0.05;
		float cl = fbm(p * 0.07 + 29.0) + fringe;
		float clumps = smoothstep(0.5, 0.52, cl);
		float am = grow_k * clumps * max(m, spill) * (1.0 - ac * 0.7);
		// its shadow on the brass, a little down and to the right
		float sh_c = smoothstep(0.5, 0.56, fbm((p - vec2(1.2, 1.8)) * 0.07 + 29.0) + fringe) * grow_k * max(m, spill) * (1.0 - am);
		vec3 mc = vec3(0.0);
		if (am > 0.0) {
			vec2 tq = p / 70.0;
			mc = texture(moss_tex, tq).rgb;
			mc = pow(mc, vec3(1.25)) * 1.25;
			vec3 nrm = texture(moss_nrm, tq).rgb * 2.0 - 1.0;
			float sh = clamp(0.5 + 0.75 * dot(normalize(nrm), normalize(vec3(-0.5, 0.6, 0.6))), 0.3, 1.4);
			// lighter on the clump's crown, darker down its sides
			float crown = smoothstep(0.52, 0.62, cl);
			mc *= sh * mix(0.6, 1.05, crown);
			mc = mix(mc, vec3(dot(mc, vec3(0.5, 0.4, 0.1))) * vec3(1.1, 0.8, 0.45), dry);
			// a dew glint here and there, while it is fresh
			float dew = step(0.985, h2(floor(p / 2.5))) * (0.5 + 0.5 * sin(now * 2.0 + h2(floor(p / 2.5) + 3.0) * 6.28)) * (1.0 - dry) * crown;
			mc += vec3(0.7, 0.8, 0.7) * dew * 0.6;
		}
		// premultiplied: the moss over the crust over the brass
		float ash = sh_c * 0.45 * (1.0 - ac);
		float A = am + ac * (1.0 - am);
		A = A + ash * (1.0 - A);
		COLOR = vec4(mc * am + cc * ac * (1.0 - am), A);
	}
}
