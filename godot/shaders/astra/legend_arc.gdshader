shader_type canvas_item;
render_mode blend_add, unshaded;

// Only thin strips and small quads reach the fragment stage. UV.x selects
// conductor [0,1], corona [2,3], or diffraction spike [4,5].
uniform float clock_s;
// The colour of the lightning (CardLightning.TONES); the defaults are the blue one.
uniform vec3 tone_ion_a = vec3(0.045, 0.75, 1.0);
uniform vec3 tone_ion_b = vec3(0.51, 0.085, 1.0);
uniform vec3 tone_edge = vec3(0.32, 0.013, 1.0);
uniform vec3 tone_wire = vec3(0.83, 0.99, 1.0);
varying vec3 ink;

void vertex() {
	ink = COLOR.rgb;
	if (UV.x < 1.5) {
		float id = 13.0 * COLOR.b;
		float t = clock_s * 13.0;
		float w = COLOR.r * 0.3;
		float f = sin(UV.x * PI);
		float shake = sin(UV.x * 23.0 + id + t) + 0.5 * cos(UV.x * 79.0 + floor(1.54 * t) + id);
		shake += sin(15.0 * UV.x + floor(0.43 * t + id) * 4.1);
		VERTEX.y += w * (UV.y + 0.16 * shake * f);
	}
}

void fragment() {
	float power = COLOR.a;
	vec3 ion = mix(tone_ion_a, tone_ion_b, ink.g);
	vec3 rgb;
	if (UV.x < 1.5) {
		float r = abs(UV.y);
		float wire = 1.0 - smoothstep(0.023, 0.114, r);
		float haze = exp2(-5.6 * r);
		float tip = smoothstep(0.0, 0.055, UV.x) * (1.0 - smoothstep(0.915, 1.0, UV.x));
		float rise = fract(clock_s * 1.55 + ink.b);
		float surge = 1.0 - smoothstep(0.0, 0.21, abs(UV.x - rise * 1.32 + 0.16));
		vec3 fringe = mix(tone_edge, ion, smoothstep(0.02, 0.51, haze));
		rgb = (tone_wire * wire + fringe * (haze + 0.38 * haze * haze)) * (0.73 + 0.41 * surge);
		power *= tip;
	} else {
		vec2 q = vec2(UV.x - (UV.x < 3.5 ? 2.5 : 4.5), UV.y - 0.5) * 2.0;
		float d = dot(q, q);
		if (d > 1.0) { discard; }
		float r = sqrt(d);
		if (UV.x < 3.5) {
			rgb = ion * (1.0 - smoothstep(0.0, 1.0, r)) * exp2(-3.8 * r);
		} else {
			float spike = max(0.0, 1.0 - r);
			vec3 hot = mix(ion, vec3(1.0, 0.28, 0.035), ink.r);
			rgb = mix(hot, mix(tone_wire, vec3(1.0), 0.65), spike * (1.0 - 0.61 * ink.r)) * spike * spike;
		}
	}
	COLOR = vec4(rgb, power);
}
