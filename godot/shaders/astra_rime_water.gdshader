shader_type canvas_item;
render_mode unshaded, blend_mix;

// One small region per thaw. The copy is made only when there is liquid,
// after drawing the clear patch on the mineral and before its water.
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 beads[8];  // centre, radius, fall velocity / terminal velocity
uniform float ledge;
uniform float strength;
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

vec4 meniscus(vec2 p) {
	float dist = 100.0;
	vec3 uvw = vec3(0.0);
	for (int i = 0; i < 8; ++i) {
		vec4 b = beads[i];
		float r = b.z;
		vec2 z = p - b.xy;
		if (r < 0.13 || abs(z.x) > r + 4.0) { continue; }
		float fall = b.w;
		float hit = smoothstep(ledge-r, ledge+1.0, b.y);
		float squash = 1.0 - 0.73 * hit;
		vec2 q = vec2(z.x / (1.0 + 1.4*hit), z.y / ((1.0 + 0.37 * fall) * squash));
		q.x *= 1.0 + 0.57 * fall * smoothstep(0.0, 1.5 * r, -z.y);
		float sphere = length(q) - r;
		float wake = max(0.0, -z.y / r);
		if (fall > 0.10 && wake > 0.4) {
			float line = min(5.4, 6.0 * fall);
			float w = 0.12 + 0.42 * exp2(-1.85 * wake);
			float tail = length(vec2(z.x, r * max(wake - line, 0.0))) - w * r;
			sphere = min(sphere, tail);
		}
		float k = min(3.2, 0.62 * r);
		float h = clamp(0.5 + 0.5 * (dist - sphere) / k, 0.0, 1.0);
		dist = mix(dist, sphere, h) - k * h * (1.0 - h);
		uvw = mix(uvw, vec3(q / r, r), h);
	}
	return vec4(uvw, dist);
}

void fragment() {
	vec2 step_uv = SCREEN_PIXEL_SIZE / max(fwidth(sheet), vec2(0.05));
	vec4 sample_drop = meniscus(sheet);
	float d = sample_drop.w;
	if (d > 2.3) { discard; }
	vec2 q = sample_drop.xy;
	float r = max(0.01, sample_drop.z);
	float rim = 1.0 - smoothstep(0.0, 0.30, -d / r);
	float tail = 1.0 - smoothstep(1.05, 2.1, -q.y);
	q = clamp(q, vec2(-1.0), vec2(1.0));
	vec2 shift = -q * (0.53 + 0.44 * rim) + vec2(0.12,-0.23);
	vec3 thru = textureLod(scene, SCREEN_UV + shift * r * step_uv, 0.0).rgb;
	vec3 rgb = thru * mix(vec3(0.44,0.65,0.77),vec3(0.89,1.08,1.18),0.5 + 0.5*q.y);
	rgb = mix(rgb, vec3(0.06,0.13,0.18), 0.87 * rim);
	vec2 z = (q + vec2(0.37,0.48)) * vec2(0.94,1.16);
	float spark = exp2(-28.5 * dot(z,z));
	vec2 focus = (q - vec2(0.21,0.51)) * vec2(0.66,1.72);
	float caustic = exp2(-5.4 * dot(focus,focus));
	float sky = exp2(-20.0 * abs(length(q)-0.73)) * smoothstep(-0.2,0.6,-q.y);
	rgb += vec3(0.87,0.96,1.0) * (1.8*spark + 0.70*sky + rim*0.52*max(0.0,q.y));
	rgb += vec3(0.36,0.65,0.78) * caustic + vec3(0.075,0.13,0.18);
	float solid = 1.0 - smoothstep(-0.55,0.4,d);
	float shade = 0.51 * (1.0 - smoothstep(0.0,2.1,d)) * smoothstep(-0.9,0.6,q.y + 0.3);
	COLOR = vec4(mix(vec3(0.02,0.06,0.09),rgb,solid), strength * max(solid, shade) * (0.38 + 0.62 * tail));
}
