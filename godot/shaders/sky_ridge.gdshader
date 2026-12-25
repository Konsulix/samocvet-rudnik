shader_type canvas_item;
// The land under the Mines tab's sky: three ranges drawn by GPT (art/mines_sky, cut by bake_sky.py land), each a strip laid
// round the horizon in quarters, every other one mirrored, so it closes without a seam. The far ones lag a little behind
// the turn of the sky; mist creeps between them; the firs of the nearest stir.

uniform sampler2D far : filter_linear_mipmap, repeat_disable;
uniform sampler2D middle : filter_linear_mipmap, repeat_disable;
uniform sampler2D near : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec2 area = vec2(390.0, 844.0);
uniform vec2 mid = vec2(195.0, 380.0);
uniform float focal = 420.0;
uniform float yaw = 0.0;
uniform float pit = 0.0;
uniform float lod = 0.0;
uniform vec4 lamp = vec4(0.0, -14.0, 0.0, 10.0);   // a light on the slopes (the fallen star): longitude, latitude, strength, reach - degrees
uniform float smear = 0.0;   // flying past (SkyWhirl)

// a strip's place: `top`: the latitude of its upper edge, `tall`, `wide`: its size, degrees
vec4 strip(sampler2D s, float lo, float la, float top, float tall, float wide) {
	float v = (top - la) / tall;
	if (v < 0.0) return vec4(0.0);
	float u = abs(fract(lo / wide * 0.5) * 2.0 - 1.0);
	return textureLod(s, vec2(u, min(v, 0.995)), lod + smear);
}

void fragment() {
	vec2 p = (UV * area - mid) / focal;
	vec3 v = normalize(vec3(p.x, -p.y, 1.0));
	float y = v.y * cos(pit) + v.z * sin(pit);
	float z = -v.y * sin(pit) + v.z * cos(pit);
	float la = asin(clamp(y, -1.0, 1.0)) * 57.29578;
	if (la > 0.0) discard;
	float lo = (atan(v.x, z) + yaw) * 57.29578;
	float turn = yaw * 57.29578;
	// (turned so that under each low constellation there is a saddle, not the great peak)
	vec4 c = strip(far, lo - turn * 0.10 + 81.0, la, -3.0, 30.4, 90.0);
	c.rgb *= 0.95;
	// mist between the ranges: long low banks sliding at their own pace
	float n1 = textureLod(noise, vec2(lo / 90.0 + TIME * 0.0060, la / 26.0 + TIME * 0.0012), 0.0).r;
	float n2 = textureLod(noise, vec2(lo / 60.0 - TIME * 0.0085, la / 20.0 + 0.4), 0.0).g;
	float m1 = smoothstep(-9.5, -15.5, la) * smoothstep(0.30, 0.74, n1);
	c.rgb = mix(c.rgb, vec3(0.200, 0.310, 0.440), m1 * 0.80 * c.a);
	vec4 b = strip(middle, lo - turn * 0.05 + 70.0, la, -10.8, 24.0, 90.0);
	c = vec4(mix(c.rgb, b.rgb * 0.85, b.a), max(c.a, b.a));
	float m2 = smoothstep(-14.5, -20.5, la) * smoothstep(0.32, 0.72, n2);
	c.rgb = mix(c.rgb, vec3(0.120, 0.200, 0.300), m2 * 0.75 * c.a);
	// the firs' tops lean with the wind, the ground does not
	float up = smoothstep(-22.0, -16.5, la);
	float wind = sin(TIME * 0.9 + lo * 0.30) + 0.6 * sin(TIME * 1.7 + lo * 1.1);
	vec4 f = strip(near, lo + up * up * wind * 0.10, la, -15.6, 11.75, 45.0);
	c = vec4(mix(c.rgb, f.rgb, f.a), max(c.a, f.a));
	// (the strip ends there: plain dark ground, not its last row drawn out)
	c.rgb = mix(c.rgb, vec3(0.010, 0.013, 0.021), smoothstep(-22.5, -26.8, la));
	if (lamp.z > 0.0) {
		// it shows the hills themselves, warm, not a fog over them; what stands nearer is lit from behind and less
		float dx = (fract((lo - lamp.x) / 360.0 + 0.5) - 0.5) * 360.0;
		float dy = (la - lamp.y) * 1.5;
		float l = lamp.z * exp(-(dx * dx + dy * dy) / (lamp.w * lamp.w));
		float lum = dot(c.rgb, vec3(0.3, 0.5, 0.2));
		c.rgb += vec3(1.0, 0.70, 0.36) * l * (lum * 2.6 + 0.012) * mix(1.0, 0.55, f.a);
	}
	COLOR = c;
}
