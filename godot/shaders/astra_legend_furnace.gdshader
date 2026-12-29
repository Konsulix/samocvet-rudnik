shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

#include "res://shaders/astra/legend_melt.gdshaderinc"

uniform mat4 from_world;
uniform vec3 centre;
uniform vec3 span = vec3(1.0);
uniform vec3 source;
uniform float supply;
instance uniform float host = 0.0;
varying vec3 specimen;
varying vec3 face;

void vertex() {
	specimen = (from_world * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = mat3(from_world) * MODEL_NORMAL_MATRIX * NORMAL;
	VERTEX += NORMAL * (0.00055 * length(span) / max(length((from_world * MODEL_MATRIX)[0].xyz), 0.01));
}

void fragment() {
	vec3 p = (specimen - centre) / span;
	if (heat <= 0.001 || (host < 0.5 && p.y > 0.20)) { discard; }
	vec3 n = face * inversesqrt(max(dot(face, face), 0.0001));
	vec3 delta = (specimen - source) / max(max(span.x, span.y), span.z);
	float vent = supply * exp2(-56.0 * dot(delta, delta));
	float low = max(host, 1.0 - smoothstep(-0.41, 0.17, p.y));
	// Stone-space mapping locks the crust to the mesh even on a fast spin.
	// Only the heat carried through the open seams moves.
	vec2 q = vec2(p.x + p.z * 0.54, -p.y + 0.53 * p.z);
	vec2 v = vec2(p.z - p.x * 0.61, p.x * 0.43 - p.y);
	vec3 rock = fractures(q * vec2(0.76, 0.98), v * 0.89);
	float rise = 0.085 * phase;
	float current = texture(basalt, v * vec2(1.3, 0.9) - vec2(0.023, rise) + rock.y * 0.13).r;
	float power = 0.38 + heat * 0.39 + 0.44 * (current - 0.50) + vent * 0.34;
	float band = (0.042 + 0.114 * rock.y * rock.y + 0.125 * vent) * (0.56 + heat) * low;
	float slit = 1.0 - smoothstep(0.0, 0.025 + band, rock.x);
	float aura = 1.0 - smoothstep(0.0, 0.11 + band * 2.17, rock.x);
	float molten = max(slit, smoothstep(0.61, 0.98, current + vent * 0.39) * aura);
	float t = (0.18 * aura + 0.92 * molten) * power;
	float shade = 0.48 + 0.41 * n.y - 0.21 * n.x;
	float rim = pow(max(0.0, 1.0 - abs(dot(VIEW, NORMAL))), 3.0);
	float glass = 0.051 + 0.23 * rock.z * (0.19 + shade) + 0.092 * rim;
	vec3 charred = vec3(0.89, 0.94, 1.04) * glass + vec3(0.39, 0.075, 0.012) * aura * power;
	vec3 rgb = mix(charred, blackbody(t), smoothstep(0.025, 0.25, t));
	float wall = low * (0.41 + 0.59 * low);
	float cover = clamp(max(wall * (0.27 + 0.51 * host), aura * wall * (1.6 + 1.4 * host)), 0.0, 0.99);
	// A little reflected light climbs the crystal faces above the host.
	float bounce = low * (0.32 + 0.60 * max(-n.y, 0.0) + 0.42 * rim) * (1.0 - host) * heat;
	rgb += vec3(0.72, 0.29, 0.048) * bounce;
	ALBEDO = rgb * rgb;
	EMISSION = rgb * rgb * (0.48 * t + 0.22 * bounce);
	ALPHA = cover * smoothstep(0.0, 0.34, heat);
}
