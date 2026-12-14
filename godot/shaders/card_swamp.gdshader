shader_type canvas_item;
// (14.12) The alligator's lurker (CardLurker), second way: the info panel lies under shallow swamp water. A layer over
// the panel's words, reading the screen under it (a BackBufferCopy over the card): the slate and the words seen
// through the water — wavering with its swell and its rings, peat-tinted, dimmer with depth; the stone's window over
// the panel mirrored in its surface near its top edge (the skull and its head of light, broken by the ripples);
// rafts of duckweed drifting where there are no words; a dark shape under the water behind the head (its body).
// The head itself is a layer of its own over this (the same head of light as in the window). The panel's buttons
// stay dry: rectangles where the water is not.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec2 size = vec2(360.0, 260.0);   // the panel, points
uniform vec2 spx = vec2(0.002, 0.001);    // the screen's UV a point
uniform float now = 0.0;
uniform vec4 rings[10];                   // x, y (points), born, strength
uniform vec4 dry[4];                      // the buttons: x, y, w, h (points)
uniform vec4 flag[2];                     // the ribbons' boxes: dry where their own colour is
uniform vec2 head = vec2(-999.0);
uniform vec2 dir = vec2(1.0, 0.0);
uniform float up = 0.0;
uniform float speed = 0.0;
uniform float sink_k = 0.0;               // a word going under: the water there churned
uniform vec2 sink_at = vec2(-999.0);
uniform float corner = 22.0;              // the panel's round top corners, points

float h21(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.03 + 7.1) * 0.3 + vn(p * 4.1 - 3.7) * 0.15; }
float sw(vec2 p) { return fbm(p * vec2(0.035, 0.05) + vec2(now * 0.12, now * 0.05)) + 0.6 * fbm(p * 0.07 - vec2(now * 0.09, -now * 0.07)); }

void fragment() {
	vec2 p = UV * size;
	// the buttons stay dry
	float dryk = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 b = dry[i];
		// (14.12, a grey frame round the buttons: cut 3 pt wide of them, a square cut round their bevelled corners —
		// the bare slate showed) exactly the button's own shape: a little inside it, its corners cut at 45°
		if (b.z > 0.0) {
			vec2 c = b.xy + b.zw * 0.5;
			vec2 hd = b.zw * 0.5 - 1.5;
			vec2 d = abs(p - c);
			float cham = 8.0;
			if (d.x < hd.x && d.y < hd.y && (d.x - (hd.x - cham)) + (d.y - (hd.y - cham)) < cham) dryk = 1.0;
		}
	}
	// the swell: a slope from a slow noise; the rings add their own
	float h0 = sw(p);
	vec2 g = vec2(sw(p + vec2(1.5, 0.0)) - h0, sw(p + vec2(0.0, 1.5)) - h0) / 1.5;
	float rip = 0.0;
	for (int i = 0; i < 10; i++) {
		vec4 r = rings[i];
		float age = now - r.z;
		if (r.w <= 0.0 || age < 0.0 || age > 2.6) continue;
		vec2 dv = p - r.xy;
		float d = length(dv);
		float R = age * (30.0 + 24.0 * r.w);
		float k = r.w * exp(-age * 1.3);
		float z = (d - R) / 3.0;
		float wv = exp(-z * z) * sin(z * 3.0);
		rip += k * wv;
		g += normalize(dv + vec2(0.001)) * wv * k * 0.12;
	}
	// behind the head, a V of ripples as it drifts
	vec2 D = normalize(dir);
	vec2 S = vec2(-D.y, D.x);
	vec2 q = p - head;
	float along = dot(q, D);
	float lat = dot(q, S);
	if (speed > 0.01 && along < -10.0 && along > -160.0) {
		float arm = abs(lat) - (-along) * 0.42;
		float z = arm / 2.5;
		float wv = exp(-z * z) * sin(along * 0.4 - now * 6.0);
		g += S * sign(lat) * wv * speed * 0.15;
		rip += wv * speed * 0.6;
	}
	g *= 1.0 + sink_k * 1.2 * smoothstep(70.0, 20.0, distance(p, sink_at));
	// what is under the water: the slate and the words, bent by its slope
	vec2 bend = g * 14.0;
	vec3 under = textureLod(screen, SCREEN_UV + bend * spx, 0.0).rgb;
	float lum = dot(under, vec3(0.3, 0.55, 0.15));
	// the ribbons: dry by their pixels — coloured silk and brass, where the slate is grey
	for (int i = 0; i < 2; i++) {
		vec4 f = flag[i];
		if (f.z > 0.0 && p.x > f.x && p.x < f.x + f.z && p.y > f.y && p.y < f.y + f.w) {
			vec3 u0 = textureLod(screen, SCREEN_UV, 0.0).rgb;
			float chroma = max(u0.r, max(u0.g, u0.b)) - min(u0.r, min(u0.g, u0.b));
			dryk = max(dryk, smoothstep(0.06, 0.14, chroma));
		}
	}
	// peat: it tints and dims what is under it, the words a little less (they are just under the surface)
	vec3 col = under * mix(vec3(0.42, 0.52, 0.36), vec3(0.78, 0.86, 0.7), smoothstep(0.25, 0.6, lum)) + vec3(0.008, 0.016, 0.008);
	// its body under the water, behind the head: a long dark shape
	if (up > 0.0) {
		float ca = clamp(along, -150.0, 10.0);
		float hd = length(vec2(along - ca, lat));
		float w = mix(22.0, 8.0, smoothstep(-40.0, -150.0, along));
		col *= 1.0 - 0.55 * up * smoothstep(w + 6.0, w - 4.0, hd) * smoothstep(-150.0, -60.0, along);
	}
	// the window mirrored near the top: the screen above the panel's top edge, turned over, broken by the swell
	float depth = p.y;
	// (squeezed: the skull stands well above the panel — mirrored true, only the dark under it came into the water)
	vec2 ru = vec2(SCREEN_UV.x + bend.x * spx.x * 2.0, SCREEN_UV.y - (1.0 + 3.6) * depth * spx.y - bend.y * spx.y * 6.0);
	vec3 refl = textureLod(screen, ru, 0.0).rgb;
	float rk = 0.7 * (1.0 - smoothstep(10.0, 80.0, depth)) * (1.0 - smoothstep(0.3, 0.65, lum));
	col = mix(col, refl * vec3(0.85, 0.95, 0.85) * 1.3, rk);
	// the duckweed, in rafts drifting, where there are no words; parted round the head
	vec2 dp = p + vec2(now * 1.3, sin(now * 0.21) * 3.0);
	float raft = smoothstep(0.5, 0.64, fbm(dp * 0.015 + 4.0));
	raft *= 1.0 - smoothstep(0.18, 0.4, lum);
	raft *= 1.0 - up * smoothstep(60.0, 30.0, length(q));
	vec2 cq = dp / 2.6 + bend * 0.05;
	vec2 cf = fract(cq) - 0.5;
	float frond = smoothstep(0.42, 0.22, length(cf + (vec2(h21(floor(cq)), h21(floor(cq) + 7.0)) - 0.5) * 0.3)) * step(0.3, h21(floor(cq) + 3.0)) * smoothstep(0.35, 0.7, fbm(dp * 0.09 + 11.0));
	vec3 dw = mix(vec3(0.09, 0.17, 0.035), vec3(0.2, 0.3, 0.07), h21(floor(cq) + 9.0)) * (0.8 + 0.5 * (0.5 - cf.y));
	col = mix(col, dw, raft * frond);
	// the surface: a lamp's glint on the swell's slopes, the rings bright
	float sp = pow(clamp(0.5 + dot(g, normalize(vec2(-0.6, -0.8))) * 6.0, 0.0, 1.0), 6.0);
	col += vec3(0.16, 0.18, 0.15) * sp * (1.0 - raft * frond);
	col += vec3(0.12, 0.14, 0.12) * max(rip, 0.0);
	// the panel's own shape: its top corners round
	vec2 cq2 = vec2(min(p.x, size.x - p.x), p.y);
	float outside = (cq2.x < corner && cq2.y < corner) ? smoothstep(corner - 0.8, corner + 0.8, length(vec2(corner) - cq2)) : 0.0;
	COLOR = vec4(col, 1.0) * (1.0 - dryk) * (1.0 - outside);
}
