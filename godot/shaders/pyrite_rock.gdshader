shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// (17.12) the plate under a pyrite (scripts/specimen/pyrite.gd), after the fluorite's (fluorite_rock.gdshader): grey
// and cool against the brass — 0 a grey marl (Navajún), 1 a blue-grey slate, 2 a white quartz crust (glittering), 3 a
// buff limestone, 4 a black shale (the pyrite sun's). Bedded: on the broken side the layers run across (COLOR.g how far down from the top). The scan is only
// its grain (her lesson: a scan as colour reads as bark). COLOR.r a facet's shade, COLOR.b how much light the crystals
// above leave it (contact shading), a stain of the stone's own fluorite colour under them.

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;
uniform float rust = 0.0;
varying vec3 rock;
varying vec3 face;

void vertex() {
	rock = VERTEX;
	face = NORMAL;
}

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float band(float x, float c, float w) { return 1.0 - smoothstep(w * 0.7, w + 0.01, abs(x - c)); }

void fragment() {
	vec3 w = abs(face * face);
	vec3 g = texture(stone, rock.xy * 0.9).rgb * w.z + texture(stone, rock.yz * 0.9).rgb * w.x + texture(stone, rock.xz * 0.9).rgb * w.y;
	float grain = clamp(dot(g, vec3(0.3, 0.55, 0.15)) * 2.0, 0.55, 1.45);
	vec3 v = texture(veils, vec2(rock.x + rock.z * 0.4, rock.y - rock.z * 0.6) * 0.5).rgb;
	vec3 base; vec3 alt; vec3 seam;
	if (kind == 0) { base = vec3(0.19, 0.18, 0.16); alt = vec3(0.27, 0.255, 0.225); seam = vec3(0.11, 0.105, 0.095); }
	else if (kind == 1) { base = vec3(0.09, 0.10, 0.11); alt = vec3(0.15, 0.16, 0.17); seam = vec3(0.05, 0.05, 0.06); }
	else if (kind == 2) { base = vec3(0.34, 0.34, 0.35); alt = vec3(0.5, 0.5, 0.52); seam = vec3(0.2, 0.2, 0.2); }
	else if (kind == 3) { base = vec3(0.42, 0.37, 0.29); alt = vec3(0.58, 0.53, 0.44); seam = vec3(0.25, 0.21, 0.15); }
	else { base = vec3(0.045, 0.045, 0.05); alt = vec3(0.09, 0.09, 0.095); seam = vec3(0.02, 0.02, 0.022); }
	vec3 albedo = mix(base, alt, smoothstep(0.3, 0.8, v.g));
	// the beds: across the break, wavy, of their own widths and tones
	float t = COLOR.g * 3.2 + 0.08 * sin(rock.x * 5.0 + v.r * 3.0) + 0.06 * (v.r - 0.5);
	float layers = band(fract(t * 2.3), 0.5, 0.05) * 0.45 + band(fract(t * 5.1 + 0.3), 0.5, 0.02) * 0.3;
	float side = smoothstep(0.25, 0.5, COLOR.g * 3.0);   // only below the top
	albedo = mix(albedo, seam, layers * side * 0.7);
	albedo = mix(albedo, alt * 1.05, band(fract(t * 1.3 + 0.17), 0.5, 0.09) * side * 0.2);
	albedo *= grain * (0.8 + 0.45 * COLOR.r);
	// rust: limonite climbing up from below
	float rusty = rust * smoothstep(0.4, 0.75, v.b + COLOR.g * 0.8);
	albedo = mix(albedo, vec3(0.24, 0.08, 0.02) * grain, rusty * 0.75);
	// under the crystals: darker, a rusty wash where the pyrite weathered into it
	float lit = COLOR.b;
	albedo = mix(albedo, albedo * 0.5 + vec3(0.09, 0.04, 0.015), (1.0 - lit) * 0.7);
	albedo *= 0.4 + 0.6 * lit;
	ALBEDO = albedo;
	ROUGHNESS = kind == 2 ? 0.5 : kind == 1 || kind == 4 ? 0.7 : 0.88;
	SPECULAR = 0.12;
	// a quartz crust glitters: its points catch the light
	if (kind == 2) {
		float spark = step(0.982, hash(floor(rock * 170.0)));
		EMISSION = vec3(0.8, 0.82, 0.9) * spark * 0.45 * lit;
	}
	AO = 0.45 + 0.55 * lit;
}
