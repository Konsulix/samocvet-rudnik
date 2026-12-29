shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/astra/rime.gdshaderinc"

uniform sampler2D plume_map : filter_linear_mipmap, repeat_disable;
uniform vec4 frame; // size, bend radius, top of the divider
uniform vec2 focus;
uniform float metal = 5.0;
varying vec2 sheet;
varying vec4 data;

void vertex() {
	sheet = VERTEX;
	data = COLOR;
}

float bevel_distance(vec2 p) {
	vec2 d = abs(p - 0.5 * frame.xy) - 0.5 * frame.xy + frame.z;
	return frame.z - (length(max(d, vec2(0.0))) + min(0.0,max(d.x,d.y)));
}

float melt_at(vec2 p, float scatter) {
	float season = phase - 8.78 - p.y * 0.0034 + p.x * 0.0016;
	float ambient = smoothstep(-0.2, 1.22, season + scatter * 0.042);
	return max(ambient, max(eroded(p, heat_a, scatter), eroded(p, heat_b, scatter)));
}

vec4 silver(vec2 p, float d, float hash) {
	float r = frame.z + 0.6 * metal;
	vec2 delta = vec2(abs(p.x - 0.5 * frame.x) - 0.5 * frame.x + r, frame.w + r - p.y);
	float divider = p.y <= frame.w + r ? r - length(max(delta, vec2(0.0))) : r + 27.0;
	float edge = min(abs(d - 0.5 * metal), abs(divider - 0.5 * metal));
	if (edge > 29.0 || d < -7.5) { discard; }
	vec3 ice = texture(crystal_map, p * vec2(0.0061,0.0059)).rgb;
	float rough = 2.31 * (ice.r-0.44) + 1.3 * (hash - 0.5);
	float arrival = 1.42 + length((p - focus) * vec2(1.0,1.05)) * 0.0059 + 0.08 * rough;
	float t = phase - arrival;
	float held = smoothstep(-0.19, 0.24, t) * (1.0 - melt_at(p, rough * 2.0));
	float front = sparkle((t - 0.22) * 1.7);
	float groove = (abs(d-0.5*metal) < abs(divider-0.5*metal) ? d : divider) / metal;
	float plate = 1.0 - smoothstep(0.46, 0.61, edge / metal + rough * 0.035);
	float bevel = 0.88 * sparkle((groove - 0.21) * 3.1) + 0.89 * sparkle((groove-0.84) * 3.7);
	float facet = 0.44 * bevel + 0.17 * hash + 0.35 * ice.r + 0.10 * sin(p.x*0.16 - p.y*0.12);
	float gleam = sparkle(2.2 * sin(phase * 1.6 + dot(p,vec2(0.015,0.019))));
	vec3 shade = mix(vec3(0.12,0.35,0.5), vec3(0.87,0.99,1.0), clamp(facet + 0.3*front,0.0,1.0));
	shade += vec3(0.39,0.57,0.68) * (0.25 * gleam + 0.46 * front) * (0.3 + bevel + ice.b);
	float depth = 1.0 - smoothstep(2.0, 29.0, edge);
	float legible = 1.0 - 0.90 * smoothstep(10.0, 18.0, edge) * max(step(frame.w,p.y),step(p.y,59.0));
	float mist = exp2(-0.138 * edge) * (0.32 + 0.48 * front);
	float powder = depth * ice.r * (0.63 + 0.46 * hash) * smoothstep(0.0,0.45,t);
	float opacity = max(plate * 0.96, max(mist, powder))*legible;
	vec3 snow = mix(vec3(0.14,0.46,0.69),vec3(0.78,0.95,1.0),min(1.0, powder + 0.43*front));
	return vec4(mix(snow, shade, plate), held * opacity * smoothstep(-7.3,-1.7,d));
}

vec4 feather(vec2 p, float d, float hash, vec2 uv) {
	if (d < 1.0) { discard; }
	vec3 crystal = texture(plume_map, vec2(uv.x-2.0, uv.y)).rgb;
	if (crystal.r < 0.015) { discard; }
	// G stores travel along parent, leaf, then barb. This lets a fresh
	// trunk outrun the side branches without moving any of the grown ice.
	float vein = crystal.g / crystal.r;
	float face = crystal.b / crystal.r;
	float t = phase - data.r * 6.0 - vein * data.g * 3.0;
	float solid = smoothstep(-0.04,0.105,t);
	float ice = 1.0 - melt_at(p, (hash - 0.5) * 3.0 + 7.1 * (vein - 0.36));
	float a = crystal.r * data.a * solid * ice;
	float interior = smoothstep(11.0,24.0,d);
	float text = max(1.0-smoothstep(58.0,87.0,p.y), smoothstep(frame.w+6.0, frame.w+16.0,p.y));
	a *= 1.0 - 0.97 * text * interior;
	float window = smoothstep(0.0, 44.0, min(p.x,frame.x-p.x));
	float tip = sparkle((t-0.08)*3.1);
	float gleam = sparkle(2.5 * sin(phase*1.77 + dot(p,vec2(0.023,0.026)) + vein*2.7));
	float light = clamp(0.74*face + 0.22*hash + 0.23*window + 0.41*tip,0.0,1.0);
	vec3 rgb = mix(vec3(0.14,0.39,0.60),vec3(0.91,0.99,1.0),light);
	rgb += vec3(0.56,0.81,0.98) * (gleam*face*0.44 + tip*0.35);
	return vec4(rgb,clamp(a*(1.12 + 0.51*tip),0.0,1.0));
}

// Only the little quads around the travelling highlights and breath.
vec4 flare(vec2 u) {
	float m = dot(u, u);
	float halo = exp2(-4.5*m) * (1.0 - smoothstep(0.40, 1.0,m));
	float core = exp2(-92.0*m);
	float star = exp2(-74.0*abs(u.x*u.y) - 8.0*m);
	vec3 tint = mix(vec3(0.18,0.65,0.96),vec3(0.96,1.0,1.0),min(1.0,1.26*star + core));
	return vec4(tint, data.a * (0.25*halo + 0.54*star + 0.64*core));
}

void fragment() {
	vec2 p = sheet;
	if (UV.x < 3.5) {
		float d = bevel_distance(p);
		float grain = ice_noise(floor(p * 1.27));
		if (UV.x < 1.5) {
			COLOR = silver(p,d,grain);
		} else {
			COLOR = feather(p,d,grain,UV);
		}
	} else {
		COLOR = flare(vec2(fract(UV.x), UV.y) * 2.0 - 1.0);
	}
}
