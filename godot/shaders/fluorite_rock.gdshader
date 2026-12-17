shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// (17.12) the stone under a fluorite (scripts/specimen/fluorite.gd): her broken plate's facets, our palette on it —
// 0 a dark grey limestone, 1 a rusty brown ironstone, 2 a pale quartz matrix glittering with points. The scan is only
// its grain (her lesson: a scan as colour reads as bark). COLOR.r a facet's shade, COLOR.b how much light the crystals
// above leave it (contact shading), a stain of the stone's own fluorite colour under them.

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;
uniform float rust = 0.0;
uniform vec3 tint = vec3(0.3, 0.1, 0.5);
varying vec3 rock;
varying vec3 face;

void vertex() {
	rock = VERTEX;
	face = NORMAL;
}

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

void fragment() {
	vec3 w = abs(face * face);
	vec3 g = texture(stone, rock.xy * 0.9).rgb * w.z + texture(stone, rock.yz * 0.9).rgb * w.x + texture(stone, rock.xz * 0.9).rgb * w.y;
	float grain = clamp(dot(g, vec3(0.3, 0.55, 0.15)) * 2.2, 0.3, 1.8);
	vec3 v = texture(veils, vec2(rock.x + rock.z * 0.4, rock.y - rock.z * 0.6) * 0.5).rgb;
	vec3 base;
	vec3 alt;
	if (kind == 0) { base = vec3(0.045, 0.045, 0.05); alt = vec3(0.09, 0.085, 0.08); }
	else if (kind == 1) { base = vec3(0.07, 0.035, 0.018); alt = vec3(0.16, 0.075, 0.03); }
	else { base = vec3(0.32, 0.31, 0.3); alt = vec3(0.5, 0.48, 0.46); }
	vec3 albedo = mix(base, alt, smoothstep(0.35, 0.75, v.g));
	// thin bedding streaks across the break
	float bed = smoothstep(0.86, 0.97, sin(rock.y * 38.0 + v.r * 4.0) * 0.5 + 0.5);
	albedo = mix(albedo, alt * 1.3, bed * 0.35);
	albedo *= grain * (0.75 + 0.5 * COLOR.r);
	// rust: limonite climbing up from below
	float rusty = rust * smoothstep(0.4, 0.75, v.b + (-rock.y) * 0.6);
	albedo = mix(albedo, vec3(0.22, 0.07, 0.015) * grain, rusty * 0.8);
	// under the crystals: darker, and a wash of fluorite's colour where they grew from it
	float lit = COLOR.b;
	albedo = mix(albedo, albedo * 0.6 + tint * 0.08, (1.0 - lit) * 0.6);
	albedo *= 0.35 + 0.65 * lit;
	ALBEDO = albedo;
	ROUGHNESS = kind == 2 ? 0.55 : 0.82;
	SPECULAR = 0.3;
	// a pale matrix glitters: its quartz points catch the light
	if (kind == 2) {
		float spark = step(0.985, hash(floor(rock * 160.0)));
		EMISSION = vec3(0.6, 0.62, 0.7) * spark * 0.25 * lit;
	}
	AO = 0.4 + 0.6 * lit;
}
