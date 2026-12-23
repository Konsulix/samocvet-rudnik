shader_type spatial;
// The interface's calm gold on real things (the lantern, the chains: KitMetal). Unlit on purpose: the light is read off
// the same six tones as the frames' (art/astra/find_frame.py, "calm"), so a thing and the frame it hangs on are one metal.
// The flame inside a lantern warms what faces it.
render_mode unshaded, shadows_disabled;
uniform vec3 flame_at = vec3(0.0);      // in the world, points
uniform float flame_k = 0.0;            // 0: no flame near
uniform float flame_r = 40.0;           // how far its light goes
uniform sampler2D scan : filter_linear_mipmap, repeat_enable;      // a pitted rock: here the grime and the pits
uniform float lift = 0.0;               // a little more light, for thin wire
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
// the scan's light and dark on all sides of the thing
float grime(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 k = vec3(0.35, 0.55, 0.10);
	return dot(texture(scan, p.zy).rgb, k) * w.x + dot(texture(scan, p.xz).rgb, k) * w.y + dot(texture(scan, p.xy).rgb, k) * w.z;
}
varying vec3 v_n;
// the workshop as the brass sees it, by the way it looks (view space, y up): a barred window up on the left, a long
// cold strip on the right, a dim ceiling, a line of the bench, the dark under it
float room(vec3 r) {
	float up = r.y * 0.5 + 0.5;
	float l = mix(0.15, 0.40, smoothstep(0.42, 0.95, up)) + 0.16 * exp(-pow((r.y + 0.10) / 0.16, 2.0));
	vec2 w = vec2(atan(r.x, max(r.z, -0.2) + 0.45), r.y);
	vec2 a = abs(w - vec2(-0.82, 0.50)) - vec2(0.40, 0.30);
	float win = smoothstep(0.10, -0.06, max(a.x, a.y));
	win *= 1.0 - 0.45 * smoothstep(0.05, 0.02, abs(w.x + 0.82));
	float strip = smoothstep(0.10, 0.02, abs(w.x - 1.12)) * smoothstep(-0.7, -0.1, r.y) * smoothstep(0.95, 0.5, r.y);
	return l + 0.78 * win + 0.34 * strip;
}
void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_o = VERTEX;
	v_n = NORMAL;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float turned = COLOR.b;
	float px = length(fwidth(v_o)) / unit;
	// old brass: turning marks round a turned part, dents, dull patches
	float mark = vn(vec3(v_o.y * 150.0 / unit, 0.5, 2.0)) * 0.6 + vn(vec3(v_o.y * 420.0 / unit, 1.5, 7.0)) * 0.4 - 0.5;
	n.y += mark * 0.20 * turned * clamp(1.3 - px * 90.0, 0.0, 1.0);
	// worked bands: slots cut for the air, knurling
	float ang = atan(v_o.z, v_o.x);
	float slot = 0.0;
	if (COLOR.a < 0.75 && COLOR.a > 0.5) {
		slot = smoothstep(0.10, 0.02, abs(fract(ang * 18.0 / 6.2832) - 0.5) - 0.16);
	} else if (COLOR.a <= 0.5 && COLOR.a > 0.2) {
		n.x += sin(ang * 60.0) * 0.45 * clamp(1.4 - px * 60.0, 0.0, 1.0);
	}
	vec3 dent = vec3(vn(v_o * 9.0 / unit), vn(v_o * 9.0 / unit + 31.0), 0.5) - 0.5;
	// pits and dirt out of a scan, two sizes; how they tilt the surface
	float g1 = grime(v_o * 1.1 / unit, v_n), g2 = grime(v_o * 2.9 / unit + 0.37, v_n);
	float dirt = smoothstep(0.567, 0.723, g1 * 0.5 + g2 * 0.5);          // 0 dark pit .. 1 clean
	n = normalize(n + dent * 0.16 - vec3(dFdxCoarse(g1 + g2 * 0.7), -dFdyCoarse(g1 + g2 * 0.7), 0.0) * 0.7);
	float dull = vn(v_o * 6.0 / unit + 3.0) * 0.55 + vn(v_o * 21.0 / unit) * 0.45;
	float face = clamp(n.z, 0.0, 1.0);
	vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
	// what it mirrors, softened where it is dull; plain light from the window's side under it
	float sharp = room(r);
	float soft = 0.20 + 0.34 * smoothstep(-0.4, 1.0, dot(n, normalize(vec3(-0.50, 0.62, 0.60))));
	float l = mix(sharp, soft, (UV.x < 0.5 ? 0.36 : 0.56) + 0.40 * smoothstep(0.42, 0.72, dull));
	l *= mix(0.40, 1.0, smoothstep(0.0, 0.30, face));      // its outline goes dark, as a drawn thing's
	float open = mix(0.30, 1.0, smoothstep(0.1, 0.95, COLOR.r));
	l *= open * (0.90 + 0.18 * dull) * (UV.x < 0.5 ? 0.46 + 0.56 * dirt : 0.62 + 0.52 * dirt);
	l = l * (1.0 - 0.86 * slot) + lift;
	l += COLOR.g * 0.20 * smoothstep(-0.5, 0.6, n.y + n.z * 0.4) * open;
	vec3 c = tone(clamp(l, 0.0, 1.17));
	float shine = 1.0;
	if (UV.x > 2.5) {
		// the grip: old beech, dark with hands
		float grain = vn(v_o * vec3(9.0, 160.0, 160.0) / unit);
		c = mix(vec3(0.075, 0.030, 0.012), vec3(0.30, 0.135, 0.050), clamp(soft * 1.2 + (grain - 0.5) * 0.5, 0.0, 1.0)) * mix(0.45, 1.0, smoothstep(0.0, 0.35, face));
		c *= 0.42 + 0.66 * dirt;
		c += vec3(0.16, 0.13, 0.10) * smoothstep(0.55, 1.0, sharp) * 0.35 * dirt;
		shine = 0.25;
	} else if (UV.x > 1.5) {
		// iron wire: the brass's light without its colour, a little rust
		float g = dot(c, vec3(0.3, 0.6, 0.1));
		c = mix(vec3(g * 0.62, g * 0.64, g * 0.70), vec3(0.16, 0.055, 0.018), 0.5 * smoothstep(0.60, 0.85, dull));
		shine = 0.6;
	} else if (UV.x > 0.5) {
		// enamel, bottle green, decades old: gone matt, faded where the light falls, streaked with rust and soot from under
		// the brims, dusty on top; chipped to black iron on the edges, each chip with a rusty lip
		float up = normalize(v_n).y;
		float chips = vn(v_o * 26.0 / unit + 9.0) * 0.42 + vn(v_o * 75.0 / unit) * 0.28 + (1.0 - dirt) * 0.20 + COLOR.g * 0.26 + (1.0 - COLOR.r) * 0.10;
		float chip = smoothstep(0.64, 0.67, chips);
		float lip = smoothstep(0.585, 0.64, chips) * (1.0 - chip);
		float a = atan(v_o.z, v_o.x);
		float run = vn(vec3(a * 9.0, v_o.y * 13.0 / unit, 4.0)) * 0.5 + vn(vec3(a * 34.0, v_o.y * 8.0 / unit, 8.0)) * 0.3 + (1.0 - dirt) * 0.2;
		run = smoothstep(0.50, 0.85, run) * (1.0 - smoothstep(0.55, 0.95, up));
		float d1 = clamp((soft - 0.16) * 2.3, 0.0, 1.0);
		vec3 coat = mix(vec3(0.004, 0.010, 0.008), vec3(0.020, 0.062, 0.042), d1);
		coat = mix(coat, vec3(0.050, 0.092, 0.066) * d1, 0.55 * smoothstep(0.35, 0.8, dull) * d1);
		coat *= (0.55 + 0.62 * dirt) * mix(0.45, 1.0, smoothstep(0.0, 0.30, face)) * open;
		coat = mix(coat, vec3(0.075, 0.034, 0.014) * (0.35 + d1), run * 0.55);
		coat = mix(coat, vec3(0.115, 0.098, 0.074) * (0.25 + d1), 0.34 * smoothstep(0.45, 0.95, up) * (0.5 + 0.5 * dull));
		coat *= 1.0 - 0.45 * smoothstep(-0.44, -0.30, v_o.y / unit) * smoothstep(-0.16, -0.30, v_o.y / unit) * (0.4 + 0.6 * vn(v_o * 13.0 / unit));
		// the window is left as a wide pale sheen, broken by the dirt
		coat += vec3(0.50, 0.54, 0.48) * smoothstep(0.35, 1.15, sharp) * 0.13 * (0.25 + 0.9 * dirt) * open;
		vec3 iron = mix(vec3(0.030, 0.026, 0.024), vec3(0.085, 0.036, 0.016), 0.6 * dull) * (0.4 + 2.0 * soft);
		coat = mix(coat, vec3(0.120, 0.044, 0.015) * (0.5 + d1), lip * 0.75);
		c = mix(coat, iron, chip);
		shine = 0.25;
	}
	// tarnish: brown-green in the corners and the dull patches
	if (UV.x < 0.5) c = mix(c, c * vec3(0.52, 0.56, 0.48), (0.55 * smoothstep(0.50, 0.80, dull) + 0.45 * (1.0 - dirt)) * (1.0 - COLOR.g * 0.8) + 0.35 * (1.0 - open));
	if (flame_k > 0.0) {
		// (through the slots the hot air shows)
		c += vec3(0.75, 0.24, 0.05) * step(0.6, slot) * slot * (0.10 + 0.22 * smoothstep(0.0, -1.0, (v_o.y / unit + 0.236) / 0.04)) * flame_k;
		vec3 to = flame_at - v_w;
		float d = length(to) / flame_r;
		vec3 tn = normalize(to);
		vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		vec3 rw = normalize((INV_VIEW_MATRIX * vec4(r, 0.0)).xyz);
		float fall = 1.0 / (1.0 + 7.0 * d * d);
		float w = clamp(dot(nw, tn) * 0.8 + 0.2, 0.0, 1.0) * fall * open;
		float spec = pow(clamp(dot(rw, tn), 0.0, 1.0), 14.0) * (1.0 - dull * 0.6) * dirt * fall;
		c += (c * 2.4 + vec3(0.05, 0.02, 0.003)) * vec3(1.0, 0.50, 0.16) * w * flame_k;
		c += vec3(1.0, 0.52, 0.16) * spec * 0.9 * shine * flame_k;
	}
	ALBEDO = c;
}
