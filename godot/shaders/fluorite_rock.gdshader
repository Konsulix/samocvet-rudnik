shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// (17.12) the plate under a fluorite (scripts/specimen/fluorite.gd): her broken plate's facets, our palette on it —
// 0 a cream limestone, 1 a buff dolomite, 2 a white crust of small quartz (glittering), 3 a dark limestone, 4 a rusty
// ironstone. Bedded: on the broken side the layers run across (COLOR.g how far down from the top). The scan is only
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
float band(float x, float c, float w) { return 1.0 - smoothstep(w * 0.7, w + 0.01, abs(x - c)); }

void fragment() {
	vec3 w = abs(face * face);
	vec3 g = texture(stone, rock.xy * 0.9).rgb * w.z + texture(stone, rock.yz * 0.9).rgb * w.x + texture(stone, rock.xz * 0.9).rgb * w.y;
	float grain = clamp(dot(g, vec3(0.3, 0.55, 0.15)) * 2.0, 0.55, 1.45);
	vec3 v = texture(veils, vec2(rock.x + rock.z * 0.4, rock.y - rock.z * 0.6) * 0.5).rgb;
	vec3 base; vec3 alt; vec3 seam;
	if (kind == 0) { base = vec3(0.42, 0.38, 0.30); alt = vec3(0.60, 0.56, 0.47); seam = vec3(0.25, 0.21, 0.15); }
	else if (kind == 1) { base = vec3(0.45, 0.33, 0.24); alt = vec3(0.62, 0.50, 0.40); seam = vec3(0.30, 0.18, 0.11); }
	else if (kind == 2) { base = vec3(0.55, 0.55, 0.56); alt = vec3(0.78, 0.78, 0.80); seam = vec3(0.34, 0.33, 0.33); }
	else if (kind == 3) { base = vec3(0.06, 0.06, 0.065); alt = vec3(0.13, 0.12, 0.11); seam = vec3(0.03, 0.03, 0.03); }
	else { base = vec3(0.10, 0.05, 0.025); alt = vec3(0.22, 0.10, 0.04); seam = vec3(0.05, 0.025, 0.01); }
	vec3 albedo = mix(base, alt, smoothstep(0.3, 0.8, v.g));
	// the beds: across the break, wavy, of their own widths and tones
	float t = COLOR.g * 3.2 + 0.08 * sin(rock.x * 5.0 + v.r * 3.0) + 0.06 * (v.r - 0.5);
	float layers = band(fract(t * 2.3), 0.5, 0.06) * 0.9 + band(fract(t * 5.1 + 0.3), 0.5, 0.025) * 0.6;
	float side = smoothstep(0.25, 0.5, COLOR.g * 3.0);   // only below the top
	albedo = mix(albedo, seam, layers * side * 0.7);
	albedo = mix(albedo, alt * 1.1, band(fract(t * 1.3 + 0.17), 0.5, 0.09) * side * 0.4);
	albedo *= grain * (0.8 + 0.45 * COLOR.r);
	// rust: limonite climbing up from below
	float rusty = rust * smoothstep(0.4, 0.75, v.b + COLOR.g * 0.8);
	albedo = mix(albedo, vec3(0.24, 0.08, 0.02) * grain, rusty * 0.75);
	// under the crystals: darker, and a wash of fluorite's colour where they grew from it
	float lit = COLOR.b;
	albedo = mix(albedo, albedo * 0.55 + tint * 0.12, (1.0 - lit) * 0.7);
	albedo *= 0.4 + 0.6 * lit;
	ALBEDO = albedo;
	ROUGHNESS = kind == 2 ? 0.5 : 0.85;
	SPECULAR = 0.3;
	// a quartz crust glitters: its points catch the light
	if (kind == 2) {
		float spark = step(0.982, hash(floor(rock * 170.0)));
		EMISSION = vec3(0.8, 0.82, 0.9) * spark * 0.45 * lit;
	}
	AO = 0.45 + 0.55 * lit;
}
