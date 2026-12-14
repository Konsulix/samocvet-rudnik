shader_type canvas_item;
render_mode blend_premul_alpha;
// (14.12) The awakened trilobite's card: its brass frame at the bottom of the Cambrian sea («the frame needs an effect
// of its own»). Only on the brass band of the card (inside its rounded outline, outside the stone's window):
//  - sea patina: blue-green verdigris in patches, crusted darker at their edges, silt dusted over the upper bars;
//  - the sun's caustics through the water crawling over the brass, brighter up top, dimmer down the sides;
//  - the hunter's shadow: when the anomalocaris glides over the silt, its shadow — bigger and softer, it swims
//    higher than the floor — sweeps over the frame too and puts the caustics out under it;
//  - and the window: the same water's light faint over the stone.
// Premultiplied: the patina laid over the brass, the light added on top. Lengths in the card's points.

uniform vec2 size = vec2(360.0, 600.0);
uniform float r = 19.5;              // the card's corner (the frame picture's own)
uniform float frame_in = 7.0;        // the brass band's width
uniform float win_r = 15.0;
uniform float now = 0.0;
uniform vec4 hunt = vec4(-999.0);    // the hunter's shadow in the card's points: x, y, heading
uniform float hunt_k = 0.0;
uniform float hunt_len = 150.0;
uniform sampler2D hunt_tex : filter_linear;
uniform float panel_y = 400.0;       // the info panel's top: the water's light over the window stops there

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
// the classic interference of warped waves (as the jellyfish's water, card_water): thin bright lines in a net
float caustic(vec2 q, float t) {
	vec2 p = mod(q, 6.28318) - 250.0;
	vec2 i = p;
	float c = 1.0;
	float inten = 0.005;
	for (int n = 0; n < 4; n++) {
		float tt = t * (1.0 - (3.5 / float(n + 1)));
		i = p + vec2(cos(tt - i.x) + sin(tt + i.y), sin(tt - i.y) + cos(tt + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + tt) / inten), p.y / (cos(i.y + tt) / inten)));
	}
	c /= 4.0;
	c = 1.17 - pow(max(c, 0.0), 1.4);
	return clamp(pow(abs(c), 8.0), 0.0, 1.0);
}
float hunt_sil(vec2 p) {
	vec2 hd = normalize(hunt.zw + vec2(0.0001));
	vec2 q = p - hunt.xy;
	float al2 = dot(q, hd) / hunt_len;
	float ac = dot(q, vec2(hd.y, -hd.x)) / hunt_len;
	vec2 uv = vec2(0.5 + ac, 0.5 - al2);
	if (uv.x < -0.1 || uv.x > 1.1 || uv.y < -0.1 || uv.y > 1.1) return 0.0;
	// (soft: high over the floor, its shadow blurred)
	float sil = 0.0;
	for (int k = 0; k < 9; k++) {
		vec2 o = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0) * 0.035;
		sil += texture(hunt_tex, clamp(uv + o, 0.0, 1.0)).a;
	}
	return sil / 9.0;
}
void fragment() {
	vec2 p = UV * size;
	vec2 c = size * 0.5;
	float sd = -sd_box(p - c, c, r);
	float win = sd_box(p - c, c - vec2(frame_in), win_r);
	if (sd < -0.5) discard;
	float yk = p.y / size.y;
	// the hunter's shadow sweeping over
	float sh = hunt_k > 0.0 ? hunt_sil(p) * hunt_k : 0.0;
	// the stone's window: the same water — its light faint over the stone, the shadow passing over it too
	if (win < -0.8) {
		if (p.y > panel_y - 2.0) discard;
		vec2 qw = p / 46.0 + vec2(0.0, now * 0.04);
		float cw = caustic(qw, now * 0.3);
		float fade = smoothstep(panel_y, panel_y - 60.0, p.y) * smoothstep(-0.8, -14.0, win);
		vec3 lw = vec3(0.45, 0.9, 1.0) * cw * 0.2 * (0.5 + 0.5 * (1.0 - yk)) * (1.0 - sh) * fade;
		COLOR = vec4(lw, sh * 0.35 * fade);
	} else {
		float m = smoothstep(-0.5, 1.0, sd) * smoothstep(-0.8, 0.6, win);
		// patina: verdigris in patches, crusted darker round their edges
		float pn = fbm(p * 0.07 + 11.0);
		float pat = smoothstep(0.56, 0.66, pn);
		float crust = smoothstep(0.5, 0.56, pn) * (1.0 - pat);
		vec3 verd = mix(vec3(0.1, 0.38, 0.33), vec3(0.28, 0.6, 0.5), vn(p * 0.6));
		// silt dusted on the bars, most on the top one
		float silt = smoothstep(0.58, 0.78, fbm(p * 0.22 + 3.0)) * (0.3 + 0.7 * (1.0 - smoothstep(0.0, 0.12, yk)));
		float a = pat * 0.55 + crust * 0.35 + silt * 0.3;
		vec3 col = verd * pat * 0.55 + vec3(0.05, 0.09, 0.08) * crust * 0.35 + vec3(0.42, 0.38, 0.3) * silt * 0.3;
		// caustics: the sun through the water, crawling over the brass — a clear net of light
		vec2 q = p / 24.0 + vec2(0.0, now * 0.06);
		float cs = caustic(q, now * 0.35) * 0.9 + caustic(q * 0.66 + 2.0, now * 0.27 + 1.0) * 0.55;
		float depth = 0.5 + 0.5 * (1.0 - smoothstep(0.0, 0.9, yk));
		vec3 light = vec3(0.55, 0.95, 1.0) * cs * depth * (1.0 - sh * 0.95) * 1.6;
		col = col * (1.0 - sh * 0.5);
		a = a + (1.0 - a) * sh * 0.5;
		COLOR = vec4((col + light) * m, a * m);
	}
}
