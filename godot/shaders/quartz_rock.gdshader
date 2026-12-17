shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// (17.12) the stone under a rock crystal (scripts/specimen/quartz_body.gd): her broken plate's facets, our palette on
// it — 0 a pale quartzite glittering with points, 1 a banded limestone (cream, grey and ochre in layers), 2 a pale
// stone stained by iron, 3 a grey basalt, 4 a blue-grey slate (the genome's rock). The scan is only its grain (her lesson: a scan as colour reads as bark). COLOR.r a facet's shade,
// COLOR.b how much light the crystals above leave it (contact shading).

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;
uniform float rust = 0.0;
uniform float silver = 0.0;   // native silver: bright wires along the stone's cracks
uniform float seed = 0.0;
varying vec3 rock;
varying vec3 face;

void vertex() {
	rock = VERTEX;
	face = NORMAL;
}

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

void fragment() {
	vec3 w = abs(face * face);
	vec3 g = texture(stone, rock.xy * 1.1).rgb * w.z + texture(stone, rock.yz * 1.1).rgb * w.x + texture(stone, rock.xz * 1.1).rgb * w.y;
	float grain = clamp(dot(g, vec3(0.3, 0.55, 0.15)) * 2.0, 0.45, 1.55);
	vec3 v = texture(veils, vec2(rock.x + rock.z * 0.4, rock.y - rock.z * 0.6) * 0.5 + seed).rgb;
	vec3 v2 = texture(veils, vec2(rock.z - rock.x * 0.3, rock.y * 0.8 + rock.x * 0.2) * 1.3 - seed).rgb;
	vec3 base;
	vec3 alt;
	if (kind == 0) { base = vec3(0.34, 0.32, 0.29); alt = vec3(0.46, 0.44, 0.41); }
	else if (kind == 1) { base = vec3(0.3, 0.27, 0.22); alt = vec3(0.44, 0.4, 0.34); }
	else if (kind == 2) { base = vec3(0.36, 0.3, 0.23); alt = vec3(0.48, 0.42, 0.34); }
	else if (kind == 3) { base = vec3(0.12, 0.12, 0.115); alt = vec3(0.2, 0.2, 0.19); }
	else { base = vec3(0.1, 0.11, 0.13); alt = vec3(0.17, 0.18, 0.21); }
	vec3 albedo = mix(base, alt, smoothstep(0.3, 0.75, v.g));
	if (kind == 1) {
		// layers across the break: cream, grey, a thin ochre line, each wavering
		float y = rock.y * 9.0 + v.r * 2.4 + rock.x * 0.6;
		float b = fract(y);
		vec3 layer = mix(vec3(0.42, 0.39, 0.33), vec3(0.24, 0.24, 0.24), step(0.55, fract(floor(y) * 0.618 + seed)));
		layer = mix(layer, vec3(0.38, 0.2, 0.08), smoothstep(0.9, 0.96, b) * 0.8);
		albedo = mix(albedo, layer, 0.75);
	} else {
		// thin bedding streaks and darker grains
		float bed = smoothstep(0.86, 0.97, sin(rock.y * 34.0 + v.r * 4.0) * 0.5 + 0.5);
		albedo = mix(albedo, alt * 1.15, bed * 0.3);
		albedo *= 0.85 + 0.3 * smoothstep(0.3, 0.7, v2.b);
	}
	if (kind == 2) {
		// iron stains: ochre blooms and rusty seams
		float st = smoothstep(0.55, 0.75, v2.r);
		albedo = mix(albedo, vec3(0.42, 0.22, 0.08), st * 0.7);
	}
	albedo *= grain * (0.82 + 0.36 * COLOR.r);
	float rusty = rust * smoothstep(0.4, 0.75, v.b + (-rock.y) * 0.6);
	albedo = mix(albedo, vec3(0.26, 0.09, 0.02) * grain, rusty * 0.8);
	float lit = COLOR.b;
	albedo *= 0.4 + 0.6 * lit;
	// native silver: thin bright wires along one contour of the stone's mottling, broken here and there
	float wire = silver * (1.0 - smoothstep(0.0, 0.018, abs(v.g - 0.55))) * smoothstep(0.35, 0.55, v2.g);
	albedo = mix(albedo, vec3(0.75, 0.76, 0.8), wire);
	ALBEDO = albedo;
	ROUGHNESS = mix(0.6, 0.18, wire);
	METALLIC = wire;
	SPECULAR = 0.35;
	// its own quartz grains catch the light
	float spark = step(0.982, hash(floor(rock * 150.0) + seed));
	EMISSION = vec3(0.7, 0.72, 0.78) * spark * 0.3 * lit * (kind == 1 ? 0.4 : 1.0);
	AO = 0.45 + 0.55 * lit;
}
