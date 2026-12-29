shader_type canvas_item;
render_mode unshaded, blend_mix;
#include "res://shaders/astra/legend_melt.gdshaderinc"

uniform vec4 frame;  // card size, outer corner radius, metal thickness
uniform float divider_radius;
uniform float ledge;
uniform vec2 root;
uniform vec4 drop;     // centre, radius, time from pinch-off
uniform vec4 marks[5]; // catch point, time of impact, radius, variation
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

float weld(float a, float b, float k) {
	float h = max(0.0, k - abs(a-b));
	return min(a,b) - h * h * (0.25 / k);
}

// A rounded viscous skin. The outer meniscus is cooler, lit along one
// edge, and a hot moving filament shows through the centre of the bead.
vec4 pendant(vec2 p) {
	float r = max(0.05, drop.z);
	float flight = max(0.0, drop.w);
	vec2 z = p - drop.xy;
	float neck = 1.0 - smoothstep(-0.23, 0.022, drop.w);
	float stretch = 1.05 + 0.36 * (1.0 - neck) + min(0.23, flight * 0.76);
	float taper = smoothstep(0.0, 1.46, -z.y / r);
	vec2 ell = vec2(z.x * (1.0 + 0.53 * taper), z.y / stretch);
	float d = length(ell) - r * (0.92 - 0.11 * taper);
	float tail = 0.0;
	if (drop.w < 0.135) {
		float stem = max(drop.y - root.y, 0.1);
		float u = clamp((p.y-root.y) / stem, 0.0, 1.0);
		float strand = mix(root.x, drop.x, u) + sin(u * PI) * sin(phase * 9.0) * r * 0.11;
		vec2 link = vec2(p.x - strand, p.y - root.y - u * stem);
		float lip = 1.0 - smoothstep(0.0, 0.37, u);
		float w = 0.043 + 0.44 * neck + 0.33 * lip;
		float dist = length(link) - r * w + r * 1.75 * smoothstep(0.0, 0.12, drop.w);
		d = weld(d, dist, r * 0.24);
		tail = (1.0 - smoothstep(0.0, 0.25, u)) * (1.0 - smoothstep(0.0, 0.10, flight));
	}
	if (d > 22.0) { discard; }
	vec2 q = ell / r;
	vec3 grain = texture(basalt, q * vec2(0.096, 0.041) - vec2(0.0, phase * 0.34)).rgb;
	float inside = clamp(-d / r, 0.0, 1.0);
	float edge = 1.0 - smoothstep(0.0, 0.16, inside);
	// The underside carries the hottest core. A darker skin rolls back
	// at the meniscus and the glossy reflection follows its curvature.
	vec2 hot = (q - vec2(-0.15, 0.18)) * vec2(1.15, 0.85);
	float temp = 0.48 + 0.47 * (1.0 - smoothstep(0.01, 1.10, length(hot)));
	temp += 0.39 * (grain.r - 0.51) - 0.21 * edge + 0.11 * smoothstep(0.15, 0.65, grain.g);
	temp += 0.29 * (1.0 - smoothstep(0.0, 0.18, abs(q.x + (grain.r-0.5) * 0.27))) * smoothstep(0.18, 0.84, -q.y);
	vec3 rgb = blackbody(temp);
	vec2 glint = (q + vec2(0.49,0.07)) * vec2(1.3,0.74);
	rgb += vec3(1.0, 0.91, 0.74) * 0.78 * exp2(-23.0 * dot(glint, glint));
	rgb += vec3(0.80, 0.39, 0.10) * edge * smoothstep(0.21, 0.57, -q.x);
	float alpha = 1.0 - smoothstep(-0.62, 0.55, d);
	float halo = 0.79 * exp2(-max(d,0.0) * 0.25) * (1.0 - smoothstep(15.0, 22.0, d));
	float wet = 1.0 - tail * 0.77 * smoothstep(-r*0.36, r, root.y - p.y + (grain.r - 0.4) * 3.0);
	return vec4(mix(vec3(1.0, 0.23, 0.006), rgb, alpha), max(alpha, halo) * wet * smoothstep(0.0, 3.0, r));
}

// A hanging tongue pinned to the slate, with a thin waist, a curved
// track and a heavier toe. Its length lags the spread over the brass.
float runnel(vec2 p, float reach, float r, float k) {
	float h = clamp(p.y, 0.0, reach);
	float u = h / max(1.0, reach);
	float x = p.x - h * (0.20 * sin(k) + 0.054 * sin(k * 3.1 + h * 0.16));
	float width = r * (0.47 + 0.76 * smoothstep(0.73, 1.0, u) + 0.83 * (1.0-u) * (1.0-u));
	width *= 1.0 + 0.12 * sin(h * 0.34 + k);
	return length(vec2(x, p.y - h)) - width;
}

vec4 on_brass(vec2 p) {
	float y = p.y - ledge;
	float d = 100.0;
	float energy = 0.0;
	float age = 0.0;
	float dx = 0.0;
	for (int i = 0; i < 5; i++) {
		vec4 mark = marks[i];
		float t = phase - mark.y;
		float x = p.x - mark.x;
		float r = mark.z;
		if (r < 0.1 || t > 6.7) { continue; }
		float k = mark.w * 19.0;
		float cool = 1.0 - smoothstep(0.26, 2.45 + mark.w * 1.27, t);
		if (abs(x) > r * 5.6 + 17.0 || y > 75.0) { continue; }
		float slide = 1.0 - exp2(-5.1 * t);
		float half_w = r * (0.19 + slide * (3.20 + 1.12 * mark.w));
		float lean = half_w * 0.25 * sin(k);
		float h = clamp(x - lean, -half_w, half_w);
		float m = h / half_w;
		// The impact starts as one round mass; ridges appear as it flattens.
		float depth = (1.0 - m*m) * smoothstep(0.0, 0.52, slide);
		float wave = (sin(k + h * 0.26) + 0.36 * cos(k * 0.8 - h * 0.57)) * smoothstep(0.0, 0.39, slide);
		float height = r * (0.24 + 0.85 * exp2(-10.0 * t) + 0.28 * depth + 0.096 * wave);
		float pool = length(vec2(x - lean - h, y + 0.75 * wave + r * exp2(-10.0 * t))) - height;
		if (t > 0.14 && y > -6.0) {
			float flow = 1.0 - exp2(-2.41 * (t - 0.14));
			float reach = r * (2.4 + 2.68 * mark.w) * flow;
			float w = r * (0.43 + 0.082 * sin(k * 2.4)) * smoothstep(0.0, 0.39, flow);
			float x0 = x - lean * 1.43;
			pool = weld(pool, runnel(vec2(x0, y), reach, w, k), 3.6 * flow + 0.01);
			if (t > 0.38) {
				float f = smoothstep(0.38, 1.32, t);
				float shift = (lean > 0.0 ? 1.0 : -1.0) * 0.53 * half_w;
				float small = runnel(vec2(x+shift, y), r * (1.5 + 0.62 * cos(k)) * f, 0.71 * f * w, k+4.0);
				pool = weld(pool, small, 2.4 * f + 0.01);
			}
		}
		// When two spills meet the more recent one reheats old crust.
		float local_heat = max(0.0, cool - 0.042 * max(0.0, pool));
		energy = max(energy, local_heat);
		if (pool < d || (pool < 0.0 && t < age)) {
			age = t;
			dx = x;
		}
		d = weld(d, pool, 2.7);
	}
	if (d > 21.0) { discard; }
	float halo = energy * 0.73 * exp2(-max(d,0.0) * 0.19) * (1.0 - smoothstep(14.0, 21.0, d));
	vec3 shine = vec3(1.0, 0.29, 0.018);
	if (d > 10.0) { return vec4(shine, halo); }
	vec2 q = vec2(p.x, y) * 0.0069;
	vec2 advection = mix(vec2(tanh(dx * 0.14) * 0.084, 0.008), vec2(0.0, 0.073), smoothstep(0.0, 15.0, y));
	vec3 rock = fractures(q, q * vec2(1.76, 2.12));
	float current = texture(basalt, q * vec2(2.31, 1.57) - advection * min(age * 2.31, 4.4)).r;
	d += (rock.y - 0.49) * 1.32 + (rock.z - 0.47) * 0.89;
	float core = 1.0 - exp2(-max(0.0,-d) * 0.47);
	float lip = 1.0 - smoothstep(0.0, 2.5, -d);
	float crack = 1.0 - smoothstep(0.0, 0.105 + 0.13 * energy, rock.x);
	float crust = smoothstep(0.04, 1.59, age) * (1.0 - smoothstep(0.09, 0.65, rock.y));
	float t = energy * (0.36 + 0.61 * core + 0.37 * (current - 0.48) + 0.22 * exp2(-age*3.4));
	t = max(t - 0.38 * crust - 0.24 * (1.0 - energy) * rock.y, crack * (0.59 * energy + 0.33 * (1.0 - smoothstep(2.2, 4.32, age))));
	vec3 colour = mix(vec3(0.024,0.024,0.036) + rock.z * 0.155, blackbody(t), smoothstep(0.02, 0.22, t));
	float bevel = clamp(dot(vec2(dFdx(d),dFdy(d)), vec2(-0.7,-1.3)), 0.0, 1.0);
	colour += vec3(0.93,0.65,0.34) * bevel * lip * (0.13 + 0.61 * energy);
	float shell = (1.0 - smoothstep(-0.64, 0.64, d)) * (1.0 - smoothstep(4.12, 6.63, age + (rock.y - 0.5) * 1.8));
	float soot = (1.0 - smoothstep(0.0, 9.7, d)) * 0.72 * (1.0 - smoothstep(3.85, 6.67, age));
	soot *= smoothstep(-1.0, 5.0, y) * smoothstep(0.19, 1.93, age);
	float opacity = halo + soot * (1.0 - halo);
	vec3 outside = mix(vec3(0.039,0.012,0.004), shine, halo / max(0.0001, opacity));
	float ink = 1.0 - 0.24 * smoothstep(12.0, 26.0, y);
	return vec4(mix(outside, colour, shell) * ink, max(shell, opacity));
}

vec4 steam(vec2 uv, vec3 data) {
	float t = data.r;
	float y = 1.0 - uv.y;
	vec2 p = vec2((uv.x - 0.5) * 2.0, y);
	float x = p.x - 0.29 * y * sin(3.0 * t + 5.0 * y + 6.28 * data.g);
	float width = 0.17 + y * 0.67;
	float plume = (1.0 - smoothstep(0.0, width, abs(x))) * (1.0 - smoothstep(0.0, 0.58, abs(y - t * 0.79)));
	if (plume < 0.01) { discard; }
	vec2 q = vec2(x, y - 1.36 * t) * 0.56 + data.g;
	float swirl = texture(basalt, q).r;
	float cloud = texture(basalt, q * 1.73 + vec2(0.25,0.22) * swirl + t * 0.16).r;
	float body = smoothstep(0.21, 0.70, 0.62 * cloud + 0.38 * swirl);
	vec3 col = mix(vec3(1.0,0.48,0.16), vec3(0.91,0.89,0.83), smoothstep(0.0, 0.32, y));
	float alpha = 1.08 * body * plume * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.22, 0.92, t));
	return vec4(col, data.b * alpha * (1.0 - smoothstep(0.8, 1.0, y)));
}

// Signed depth in the metal. q is the vector from the nearest
// rounded corner's centre, folded into the top-left quadrant.
float case_depth(vec2 q, float radius) {
	return radius - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
}

// Measure both routes from the ends of the divider. The two halves of
// the case meet at the centres of the top and bottom rails. Measuring on
// the bends as well as the straights keeps the hot front continuous.
vec2 paths(vec2 p, vec2 q) {
	float r = frame.z;
	float turn = r - 0.5 * frame.w;
	float quarter = turn * PI * 0.5;
	float half_run = frame.x + frame.y - 4.0 * r + 2.0 * quarter;
	float corner = 0.0;
	if (q.y > 0.0) { corner = q.x > 0.0 ? atan(q.y, q.x) * turn : quarter; }
	float straight = frame.x * 0.5 - r + quarter;
	float along = straight + min(0.0, q.x) - min(0.0, q.y) - corner;
	if (p.y > 0.5 * frame.y) { along = half_run - along; }
	float at = p.x < 0.5 * frame.x ? -along : along;
	float junction = straight + ledge - r;
	vec2 routes = abs(at + vec2(junction, -junction));
	return min(routes, 2.0 * half_run - routes);
}

// Two travelling fronts cross the divider from the impact site, then
// split upwards and downwards. A cooler, broader tail follows each crest.
float fire_front(vec2 p, vec2 routes, float divider, float delay) {
	float pulse = 0.0;
	for (int i = 0; i < 5; i++) {
		vec4 mark = marks[i];
		float t = phase - mark.y;
		if (mark.z < 0.1 || t > 4.25) { continue; }
		vec2 time_to = vec2(mark.x, frame.x - mark.x) / 216.0 + routes / 468.0;
		float distance_t = mix(min(time_to.x, time_to.y), abs(p.x - mark.x) / 216.0, divider);
		float meet = (1.0 - divider) * (1.0 - smoothstep(0.0, 0.23, abs(time_to.x - time_to.y)));
		float u = t - distance_t - delay;
		float crest = 1.0 - smoothstep(0.0, 0.21, abs(u - 0.07));
		float tail = smoothstep(-0.15, 0.05, u) * (1.0 - smoothstep(0.13, 1.44, u));
		pulse += ((0.50 + 0.22 * meet) * crest + 0.50 * tail) * (0.66 + 0.036 * mark.z);
	}
	return min(1.15, pulse);
}

vec4 temper(vec2 p) {
	vec2 edge = min(p, frame.xy - p);
	vec2 q = frame.z - edge;
	float d = case_depth(q, frame.z);
	float divider = 0.0;
	// Follow the flared junctions of the baked divider and the case.
	float bridge_y = p.y - ledge + 0.35 * frame.w;
	if (bridge_y > -14.0 && bridge_y < divider_radius) {
		float lip = case_depth(divider_radius - vec2(edge.x, bridge_y), divider_radius);
		float mid = 0.46 * frame.w;
		float blend = abs(d - mid) - abs(lip - mid);
		if (blend > 0.0) { d = lip; }
		divider = smoothstep(-1.6, 1.6, blend) * (1.0 - smoothstep(divider_radius - 7.0, divider_radius, bridge_y));
	}
	if (d < -12.0 || d > 19.0) { discard; }
	vec2 route = paths(p, q);
	// Keep the grain fixed in the die. Only the heat moves. The first
	// wash of heat starts at the joins while the first drop is forming.
	vec2 v = vec2(p.x + 0.58*p.y, p.y - 0.58*p.x);
	vec3 grain = texture(basalt, v * 0.0065).rgb;
	vec3 ash = texture(basalt, p * 0.0203 + grain.rb * 0.057).rgb;
	float cloud = texture(basalt, p * 0.00197 + vec2(0.031, -0.019) * phase).r;
	float depth = clamp(d / frame.w, 0.0, 1.0);
	float first = phase - 0.31 - (1.0 - divider) * min(route.x, route.y) / 593.0;
	float live = smoothstep(0.025, 0.34, heat) * smoothstep(-0.25, 0.13, first + 0.15 * (grain.r - 0.5));
	float hot = fire_front(p, route, divider, 0.14 * (1.0 - depth) + 0.09 * (grain.r - 0.5));
	hot += 0.31 * (1.0 - smoothstep(0.0, 0.36, abs(first - 0.13)));
	float breath = 0.5 + 0.5 * sin(dot(p, vec2(0.034, 0.039)) + 1.7 * phase + 2.8 * grain.r);
	float fire = live * (0.127 + 0.255 * heat + 0.126 * breath + 0.43 * hot + 0.22 * (cloud - 0.47));
	float gap = max(0.0, max(-d, d - frame.w));
	float flare = (0.049 + 0.66 * fire * fire + 0.085 * hot) * live * exp2(-gap * (0.39 - 0.13 * hot));
	flare *= 1.0 - smoothstep(8.0, 12.0, gap);
	vec3 halo = vec3(1.0, 0.13 + 0.17 * hot, 0.012);
	if (d < 0.0 || d > frame.w) { return vec4(halo, flare); }

	// The die has a raised outside bevel, a burnished ridge, then a
	// recessed groove and a narrow inner lip. Keep the stamped relief.
	float rim = 1.0 - smoothstep(0.0, 0.15, abs(depth - 0.16));
	float ridge = 1.0 - smoothstep(0.0, 0.12, abs(depth - 0.56));
	float inner = 1.0 - smoothstep(0.0, 0.103, abs(depth - 0.82));
	float groove = 1.0 - smoothstep(0.0, 0.136, abs(depth - 0.70));
	float profile = 0.87 + 0.13 * rim + 0.135 * ridge + 0.057 * inner - 0.43 * groove;
	// Thin hot seams wander along the length of the band. Scale stays
	// welded in place while the changed temperature opens different seams.
	vec3 scale = texture(basalt, v * 0.013 + depth * vec2(0.094, -0.112) + 0.035 * ash.bg).rgb;
	float grain_d = abs(0.39 * grain.r + 0.46 * scale.r + 0.15 * cloud - 0.49);
	float split = 1.0 - smoothstep(0.010, 0.053, grain_d);
	float seam = 0.115 + 0.61 * grain.r + 0.12 * (ash.r - 0.5);
	float thread = 1.0 - smoothstep(0.016, 0.166, abs(depth - seam));
	float vein = max(split * (0.62 + 0.41 * ash.r), thread * (0.43 + 0.43 * cloud));
	float grain_heat = 0.19 * (grain.r - 0.47) + 0.11 * (ash.r - 0.49) - 0.11 * (scale.b - 0.49);
	float temp = (max(0.236, fire + grain_heat) + 0.37 * vein * smoothstep(0.11, 0.47, fire)) * profile;
	vec3 metal = blackbody(temp);
	metal += vec3(1.0, 0.78, 0.57) * (0.19 * rim + 0.13 * ridge + 0.14 * inner) * (0.26 + grain.b + 0.43 * ash.r);
	float cover = smoothstep(0.16, 0.62, d) * (1.0 - smoothstep(4.38, 4.93, d));
	float opacity = live * cover * (0.66 + 0.29 * smoothstep(0.12, 0.82, temp));
	return vec4(mix(halo, metal, cover), max(opacity, flare));
}

void fragment() {
	vec2 uv = vec2(fract(UV.x), UV.y);
	if (UV.x < 1.5) {
		COLOR = on_brass(sheet);
	} else if (UV.x < 3.5) {
		COLOR = pendant(sheet);
	} else if (UV.x < 5.5) {
		float r = length(uv * 2.0 - 1.0);
		COLOR = vec4(blackbody(COLOR.r * 0.63 + 0.42 - r * 0.49), COLOR.a * (1.0 - smoothstep(0.11, 0.94, r)));
	} else if (UV.x < 7.5) {
		COLOR = steam(uv, COLOR.rgb);
	} else if (UV.x < 9.5) {
		COLOR = temper(sheet);
	} else {
		float r = length(uv * 2.0 - 1.0);
		float core = 1.0 - smoothstep(0.10, 0.55, r);
		COLOR = vec4(blackbody(0.45 + 0.60 * core), COLOR.a * (1.0 - smoothstep(0.13, 0.89, r)));
	}
}
