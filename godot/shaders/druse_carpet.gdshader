shader_type spatial;
// (17.12, after Astra's amethyst) the carpet: hundreds of small opaque points over the plate in one mesh, their colour
// worked out here as the big glass crystals' own colour (spec.gdshaderinc, own_k) is — one value per flat face, deep
// gem below, a flare above, a softbox glint at the rim; dark at their feet and where the big crystals shade them.
// COLOR: r its seed, g how pale (0 the gem's own, 1 a whitish lilac point), b how deep its colour (0..1), a how
// exposed (the big crystals' shade). UV.y how far up the point (0 foot .. 1 tip).
render_mode unshaded, cull_back;

uniform vec3 albedo = vec3(0.62, 0.2, 1.0);   // the find's tint, as the glass has it
uniform vec3 own_col = vec3(0.62, 0.02, 1.0);
uniform float own_exp = 0.75;

float sq(float x) { return x * x; }

float window_light(vec3 dir, vec3 center, vec3 x_axis, vec2 extent, float softness) {
	vec2 st = abs(vec2(dot(dir, x_axis), dot(dir, cross(center, x_axis))));
	vec2 f = 1.0 - smoothstep(extent, extent + vec2(softness), st);
	return f.x * f.y * smoothstep(0.0, 0.38, dot(dir, center));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 tbn = albedo / max(0.001, max(albedo.r, max(albedo.g, albedo.b)));
	float tmn = min(tbn.r, min(tbn.g, tbn.b));
	vec3 hue = clamp((tbn - tmn) / max(0.001, 1.0 - tmn), 0.0, 1.0);
	hue = mix(own_col, hue, smoothstep(0.04, 0.16, 1.0 - tmn) * 0.4);
	vec3 gem = pow(hue * 0.94 + 0.06, vec3(1.6)) * 0.76;
	vec3 low = gem * 0.035;
	vec3 flare = hue * 1.25 + vec3(0.12, 0.1, 0.2);
	float seed = COLOR.r;
	float t = UV.y;
	vec3 key = normalize(vec3(-0.49, 0.78, 0.38));
	vec3 ray = refract(-VIEW, n, 0.645);
	vec3 back = reflect(ray, -n);
	float light = clamp(0.46 + 0.61 * dot(n, key) + 0.31 * back.y, 0.0, 1.0);
	float flash = smoothstep(0.63, 0.96, back.y + 0.26 * back.x);
	float value = 0.2 + 0.7 * light + 0.5 * flash + 0.14 * (seed - 0.5) + 0.25 * dot(n, key);
	value = clamp(value, 0.045, 1.41);
	vec3 body = low + gem * (value * value * 0.91) + flare * max(0.0, value - 0.82) * 1.2;
	// pale ones and the shallow-coloured: toward a milky lilac
	float water = clamp(0.62 * sq(1.0 - COLOR.b) + 0.3 * COLOR.g, 0.0, 1.0);
	body = mix(body, vec3(0.74, 0.69, 1.0) * (0.1 + 0.72 * value) * 0.6 + gem * 0.12, water);
	// brighter toward the tip, dark at the foot and in the big crystals' shade
	body *= 0.8 + 0.45 * smoothstep(0.45, 0.95, t);
	float ao = mix(0.3, 1.0, smoothstep(0.0, 0.5, t)) * COLOR.a;
	// a glint off the softboxes at a grazing angle
	vec3 r = reflect(-VIEW, n);
	float f = sq(1.0 - abs(dot(n, VIEW)));
	float fres = 0.043 + 0.65 * f * f;
	float panel = window_light(r, vec3(-0.77, 0.49, 0.40), vec3(0.46, 0.0, 0.89), vec2(0.178, 0.43), 0.085);
	float strip = window_light(r, vec3(0.94, 0.04, 0.34), vec3(0.34, 0.0, -0.94), vec2(0.044, 0.65), 0.055);
	vec3 spec = (vec3(0.84, 0.86, 1.0) * (0.05 + 0.13 * r.y) + vec3(1.05, 0.92, 0.86) * 8.6 * panel + vec3(0.57, 0.86, 1.0) * 10.5 * strip) * fres;
	spec *= 0.43 + 0.82 * t;
	ALBEDO = (body * ao + spec * (0.28 + 0.72 * ao)) * own_exp;
}
