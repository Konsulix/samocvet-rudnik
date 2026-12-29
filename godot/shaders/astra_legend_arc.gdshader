shader_type canvas_item;
render_mode blend_add, unshaded;

// Only thin strips and small quads reach the fragment stage. UV.x selects
// conductor [0,1], corona [2,3], or diffraction spike [4,5].
uniform float clock_s;
uniform vec4 field_bounds;
// The colour of the lightning (CardLightning.TONES); the defaults are the blue one.
uniform vec3 tone_ion_a = vec3(0.045, 0.75, 1.0);
uniform vec3 tone_ion_b = vec3(0.51, 0.085, 1.0);
uniform vec3 tone_edge = vec3(0.32, 0.013, 1.0);
uniform vec3 tone_wire = vec3(0.83, 0.99, 1.0);
// The alpha image contains 15 filaments at x = 32, 64, ... 480.
// Sampling halfway between these positions mostly reads transparent space.
uniform sampler2D strands : filter_linear, repeat_disable;
varying vec3 ink;
varying float fork;
varying float arrival;

void vertex() {
	ink = COLOR.rgb;
	fork = 0.0;
	arrival = COLOR.b;
	if (UV.x < 1.5) {
		float lane = round(abs(UV.y));
		fork = step(16.0, lane);
		float angle = (abs(UV.y) - lane) * (TAU / 0.9);
		ink.b = (lane - 16.0 * fork) / 16.0;
		UV.y = sign(UV.y);
		VERTEX += vec2(cos(angle), sin(angle)) * (0.3 * COLOR.r * UV.y);
		// Keep the title clear. The main conductors can reach
		// the price and the brass, but loose twigs fade before them.
		vec2 p = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
		float room = p.y - field_bounds.y;
		if (fork > 0.5) {
			room = min(room, min(field_bounds.w - p.y, min(p.x - field_bounds.x, field_bounds.z - p.x)));
		}
		COLOR.a *= smoothstep(-1.0, 14.0, room);
		// Freeze the path of a stroke. Only the fine structure jumps.
		ink.r = fract(floor(clock_s * 11.0 + ink.b) * 0.618 + ink.b * 17.0);
	}
}

void fragment() {
	float power = COLOR.a;
	vec3 rgb;
	if (UV.x < 1.5) {
		float r = abs(UV.y);
		// The two leaders converge along the trunk. Twigs can only
		// start at a parent that has already been reached.
		if (r > 0.99 || arrival > ink.g + 0.03) { discard; }
		float fil = texture(strands, vec2(ink.b + UV.y * (0.47 / 16.0), UV.x * 0.80 + 0.17 * ink.r)).a;
		float halo = exp2(-4.1 * r);
		float edge = 1.0 - smoothstep(0.76, 1.0, r);
		edge *= max(fork, smoothstep(0.0, 0.037, min(UV.x, 1.0 - UV.x)));
		vec3 ion = mix(tone_ion_a, tone_ion_b, 0.085 + 0.22 * ink.b + 0.32 * fork);
		rgb = tone_wire * (1.56 * smoothstep(0.49, 0.96, fil))
			+ ion * (1.32 * fil + 0.22 * halo)
			+ tone_edge * (0.28 * halo + 0.44 * sqrt(max(fil, 0.0)));
		float leader = 1.0 - smoothstep(0.0, 0.12, abs(arrival - ink.g));
		power *= edge * (1.0 - smoothstep(ink.g, ink.g + 0.03, arrival));
		power *= 1.0 + 0.31 * fork + 1.3 * leader * (1.0 - step(0.99, ink.g));
	} else {
		vec3 ion = mix(tone_ion_a, tone_ion_b, ink.g);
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
