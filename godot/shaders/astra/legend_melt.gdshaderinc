// Colour in display space. Shared by the rotating rock, the viscous column
// and the sill. The only texture is a packed, tileable material field.
uniform sampler2D basalt : repeat_enable, filter_linear_mipmap;
uniform float flow_s = 0.0;
uniform float pressure = 0.0;

vec3 plates(vec2 q, vec2 drift) {
	vec3 broad = texture(basalt, q - drift).rgb;
	vec3 grain = texture(basalt, q * 2.71 - drift * 2.14 + 0.021 * broad.rg).rgb;
	float split = min(broad.g, grain.g * 0.8 + 0.09 + 0.43 * broad.r);
	return vec3(0.69 * broad.r + 0.31 * grain.r, split, 0.66 * broad.b + 0.34 * grain.b);
}

vec3 incandescent(float heat, float relief) {
	vec3 basalt_dark = mix(vec3(0.026, 0.021, 0.037), vec3(0.23, 0.235, 0.27), smoothstep(0.03, 0.98, relief));
	vec3 c = mix(basalt_dark, vec3(0.42, 0.025, 0.006), smoothstep(0.0, 0.26, heat));
	c = mix(c, vec3(0.98, 0.129, 0.009), smoothstep(0.21, 0.47, heat));
	c = mix(c, vec3(1.0, 0.49, 0.022), smoothstep(0.41, 0.68, heat));
	c = mix(c, vec3(1.0, 0.84, 0.19), smoothstep(0.66, 0.89, heat));
	return mix(c, vec3(1.0, 0.986, 0.76), smoothstep(0.9, 1.17, heat));
}

float temperature(vec3 rock, float energy) {
	float crack = 1.0 - smoothstep(0.018, 0.084 + energy * 0.15, rock.g);
	float exposed = (0.28 + energy * 0.92) * smoothstep(0.036, 0.35, energy) * crack;
	float melt = 1.26 * energy - 0.50 * rock.g + 0.68 * (rock.r - 0.54) - 0.205;
	return max(exposed, melt);
}
