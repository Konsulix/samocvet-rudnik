shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// (17.12, after Astra's amethyst agate.gdshader) the druse's plate as a broken lip of agate: bands by the depth under
// its top surface, the same fold on the fracture and the rim — cool chalcedony and blue lace at the top, grading to a
// dark slate or warm jasper below; rock grit from a scan; dark round the feet of the crystals (contacts).
// Object space of the rock mesh: top_y its top, thick the depth over which the bands run.

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform float top_y = 0.3;
uniform float thick = 0.6;
uniform float tilt = 0.0;
uniform float phase = 0.0;
uniform float gain = 1.0;
uniform int contact_count = 0;
uniform vec4 contacts[8];
varying float contact;
varying vec3 rock;
varying vec3 face;

void vertex() {
	rock = VERTEX;
	face = NORMAL;
	contact = 1.0;
	for (int i = 0; i < 8; ++i) {
		if (i >= contact_count) break;
		vec4 anchor = contacts[i];
		vec3 delta = VERTEX - anchor.xyz;
		float d = dot(delta, delta) / (anchor.w * anchor.w);
		contact = min(contact, 0.3 + 0.7 * smoothstep(0.0, 1.0, d));
	}
}

float band(float x, float center, float width) {
	return 1.0 - smoothstep(width * 0.8, width + 0.008, abs(x - center));
}

void fragment() {
	vec3 p = rock / max(0.05, thick) + vec3(0.7, 0.21, 0.3) * phase;
	vec3 w = abs(face * face);
	vec3 grit = texture(stone, p.xy * 0.48).rgb * w.z + texture(stone, p.yz * 0.48).rgb * w.x + texture(stone, p.xz * 0.48).rgb * w.y;
	vec2 uv = vec2(p.x + p.z * 0.47, p.y - p.z * 0.68);
	vec3 stain = texture(veils, uv * 0.32).rgb;
	float value = clamp(dot(grit, vec3(1.6, 2.8, 1.2)), 0.09, 2.2);
	float t = (top_y - rock.y + tilt * rock.x) / max(0.05, thick);
	t += 0.075 * sin(p.x * 4.2 + p.z) + 0.14 * (stain.r - 0.5) + 0.005 * (value - 1.0);
	float rust = smoothstep(-0.87, 0.87, sin(phase * 1.83 + 0.23));
	float chalcedony = 1.0 - smoothstep(0.32, 0.42, t);
	float lace = band(t, 0.19, 0.031) + band(t, 0.275, 0.011) + 0.38 * band(t, 0.386, 0.015);
	float layer = band(t, 0.322, 0.022) * (0.66 + 0.33 * stain.g);
	vec3 slate = mix(vec3(0.007, 0.017, 0.061), vec3(0.045, 0.025, 0.039), rust);
	vec3 base = mix(slate, mix(vec3(0.013, 0.101, 0.14), vec3(0.123, 0.055, 0.027), rust), stain.g * stain.g);
	vec3 rind = mix(vec3(0.063, 0.019, 0.10), vec3(0.095, 0.068, 0.162), smoothstep(-0.15, 0.19, t));
	vec3 col = mix(base, rind, chalcedony);
	col = mix(col, mix(vec3(0.118, 0.32, 0.43), vec3(0.46, 0.21, 0.079), rust), layer);
	col = mix(col, mix(vec3(0.19, 0.31, 0.41), vec3(0.41, 0.25, 0.16), rust), lace);
	col += smoothstep(0.63, 0.82, stain.r) * mix(vec3(0.012, 0.051, 0.08), vec3(0.077, 0.038, 0.009), rust);
	col *= (0.12 + 0.53 * value) * 1.02;
	ALBEDO = col * contact * gain;
	ROUGHNESS = clamp(0.93 - 0.43 * chalcedony - 0.22 * stain.g, 0.3, 0.94);
	SPECULAR = 0.23;
}
