shader_type canvas_item;
// The mountains under the Mines tab's sky: four ranges one before another all the way round, their outlines in one strip of
// heights (screens/mines_sky.gd makes it once), mist lying between them. Nearer is darker; the last is a wood.

uniform sampler2D land : filter_linear, repeat_enable;   // rgba: the four ranges' heights, degrees
uniform vec2 area = vec2(390.0, 844.0);
uniform vec2 mid = vec2(195.0, 380.0);
uniform float focal = 420.0;
uniform float yaw = 0.0;
uniform float pit = 0.0;

void fragment() {
	vec2 p = (UV * area - mid) / focal;
	vec3 v = normalize(vec3(p.x, -p.y, 1.0));
	float y = v.y * cos(pit) + v.z * sin(pit);
	float z = -v.y * sin(pit) + v.z * cos(pit);
	float lon = atan(v.x, z) + yaw;
	float la = asin(clamp(y, -1.0, 1.0)) * 57.29578;
	if (la > 2.0) discard;
	vec4 h = textureLod(land, vec2(lon / TAU + 0.5, 0.5), 0.0);
	float w = 0.7 * 57.29578 / focal;
	float side = smoothstep(-0.2, 1.0, cos(lon - 1.0));
	vec3 mist = mix(vec3(0.055, 0.125, 0.185), vec3(0.110, 0.125, 0.185), side);
	vec4 c = vec4(0.0);
	// far to near: each range fades into the mist at its foot
	vec4 on = smoothstep(vec4(w), vec4(-w), vec4(la) - h);
	vec4 deep = clamp((h - vec4(la)) / vec4(5.5, 4.5, 4.0, 9.0), 0.0, 1.0);
	c = mix(c, vec4(mix(vec3(0.030, 0.062, 0.110), mist, 0.10 + 0.85 * deep.x), 1.0), on.x);
	c = mix(c, vec4(mix(vec3(0.016, 0.036, 0.066), mist * 0.85, 0.02 + 0.80 * deep.y), 1.0), on.y);
	c = mix(c, vec4(mix(vec3(0.012, 0.025, 0.040), mist * 0.62, 0.70 * deep.z), 1.0), on.z);
	c = mix(c, vec4(mix(vec3(0.005, 0.011, 0.018), vec3(0.004, 0.006, 0.010), deep.w), 1.0), on.w);
	COLOR = c;
}
