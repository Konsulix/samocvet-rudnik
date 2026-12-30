shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

#include "res://shaders/astra/legend_melt.gdshaderinc"

uniform mat4 from_world;
uniform vec3 centre;
uniform vec3 span = vec3(1.0);
uniform vec3 vent;
uniform float charge;
uniform float feed;
uniform float rupture;
uniform float beat;
uniform vec4 strike;
uniform float since_hit = 2.0;
instance uniform float host = 0.0;
instance uniform float bone = 0.0;
varying vec3 specimen;
varying vec3 face;

void vertex() {
	mat4 basis = from_world * MODEL_MATRIX;
	specimen = (basis * vec4(VERTEX, 1.0)).xyz;
	face = mat3(from_world) * MODEL_NORMAL_MATRIX * NORMAL;
	// Keep the shell close enough that a broken edge cannot change the silhouette.
	VERTEX += NORMAL * (0.00055 * length(span) / max(length(basis[0].xyz), 0.01));
}

void fragment() {
	vec3 p = (specimen - centre) / span;
	float live = max(charge, rupture);
	if (heat <= 0.001 || (host < 0.5 && p.y > 0.08 + 0.32 * live)) { discard; }
	vec3 n = face * inversesqrt(max(dot(face, face), 0.0001));
	vec3 delta = (specimen - vent) / max(max(span.x, span.y), span.z);
	// The cracks and their banks are fixed in the rock, down to the finest grain.
	vec2 q = vec2(p.x + p.z * 0.54, -p.y + 0.53 * p.z);
	vec2 v = vec2(p.z - p.x * 0.61, p.x * 0.43 - p.y);
	vec3 skin = fractures(q * vec2(0.76, 0.98), v * 0.89);
	float rise = phase * 0.086;
	float current = texture(basalt, v * vec2(1.3, 0.9) - vec2(0.023, rise) + skin.y * 0.13).r;
	float low = max(host, 1.0 - smoothstep(-0.41, 0.12 + (0.13 - 0.08 * bone) * live, p.y));
	float front = 1.0 - smoothstep(-0.29, -0.07 + 0.46 * live, p.y + (skin.y - 0.5) * 0.19);
	float mouth = feed * exp2(-69.0 * dot(delta, delta));
	// A deeper, very local channel eats through the skin just before the pour.
	vec2 conduit = delta.xz + vec2(skin.y - 0.5, current - 0.5) * vec2(0.118, 0.071);
	float path = exp2(-83.0 * dot(conduit, conduit)) * front * rupture;
	// A returning pressure front lights the very fissures the drop left.
	// Its irregular travel is measured in the stone, never in the screen.
	float echo = 0.0;
	if (since_hit < 1.24) {
		vec3 to_hit = (specimen-strike.xyz) / max(max(span.x,span.y),span.z);
		float travelled = length(to_hit) + 0.18*(skin.y-0.44) + 0.064*(skin.z-0.33);
		float arrival = abs(travelled - 0.49*since_hit);
		echo = (1.0-smoothstep(0.0,0.154,arrival)) * (1.0-smoothstep(0.19,1.24,since_hit));
		echo *= strike.w * (0.93-0.42*bone);
	}
	float pressure = (0.044 + 0.128 * skin.y * skin.y + 0.072 * mouth) * (0.51 + heat);
	float band = pressure * low + 0.067 * path + (0.024 * front * beat + 0.074 * echo) * low;
	float slit = 1.0 - smoothstep(0.0, 0.017 + band, skin.x);
	float aura = 1.0 - smoothstep(0.0, 0.068 + band * 1.94, skin.x);
	float power = 0.39 + heat * 0.40 + echo*0.25 + 0.081*beat + (current - 0.48) * 0.67 + mouth * 0.18;
	float core = max(slit, smoothstep(0.65, 0.98, current + mouth * 0.17) * aura);
	float t = (0.121 * aura + 1.02 * core) * power;
	// Narrow tongues of liquid run through the outlet. Even at the crest
	// cold plates separate the channels, with a bright edge on the hot side.
	if (path > 0.012) {
		vec2 trail = q * vec2(2.94,1.28) - vec2(0.02,phase*0.39);
		vec3 rock = texture(basalt,trail+vec2(0.17*skin.z,0.07*current)).rgb;
		float artery = 1.0-smoothstep(0.0,0.23,abs(rock.r-0.51)+0.08*rock.g);
		t = max(t, path*(0.14+0.94*artery));
		t += path*(0.09+0.14*core);
	}
	float facing = clamp(dot(VIEW, NORMAL), -1.0, 1.0);
	float edge = 1.0 - abs(facing);
	edge = edge * edge * edge;
	float shade = 0.43 + 0.35 * n.y - 0.24 * n.x;
	float glass = 0.036 + 0.24 * skin.z * (0.24 + shade) + 0.102 * edge;
	vec3 charred = vec3(0.89, 0.94, 1.07) * glass + vec3(0.26, 0.045, 0.01) * aura * power;
	vec3 rgb = mix(charred, blackbody(t), smoothstep(0.025, 0.24, t));
	float wall = low * (0.45 + 0.55 * low);
	float cover = clamp(max(wall * (0.16 + 0.55 * host), aura * wall * (1.7 + 1.4 * host)), 0.0, 0.99);
	// Grazing facets above the bed catch the fire first. Transparent quartz keeps
	// its own refraction in the gaps. Even at full pressure its tip stays cool.
	float facets = max(-n.y, 0.0) + 0.66 * edge;
	float bounce = (0.31 + 0.73 * facets) * (1.0 - host) * heat;
	rgb += vec3(0.44, 0.13, 0.033) * bounce * low * (0.73-0.37*bone);
	float flicker = front * live * max(0.0, 1.0 - wall) * (1.0 - host);
	float glint = flicker * (0.072 + 0.31 * facets + 0.36 * slit) * (0.72 + 0.48 * rupture);
	rgb = mix(rgb, vec3(0.99, 0.30 + core * 0.37, 0.067) + 0.18 * edge, clamp(glint * 2.3, 0.0, 1.0));
	ALBEDO = rgb * rgb;
	EMISSION = rgb * rgb * (0.24 * t + 0.13 * echo + 0.11 * bounce + 0.31 * glint);
	ALPHA = clamp(max(cover, glint * 0.61), 0.0, 0.99) * smoothstep(0.0, 0.34, heat);
}
