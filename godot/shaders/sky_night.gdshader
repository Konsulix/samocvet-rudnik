shader_type canvas_item;
// The Mines tab's sky (screens/mines_sky.gd), the player inside a sphere: every pixel's way into the night is found and the
// baked glow (assets/ui/sky/night.png, prototype/tools/sky/bake_sky.py: kept as a square root) read there, once. Over it the
// thin gold net of an old celestial globe. The stars are points of their own (sky_stars), the mountains theirs (sky_ridge).

uniform sampler2D night : filter_linear, repeat_enable;
uniform vec2 area = vec2(390.0, 844.0);   // the rect, points
uniform vec2 mid = vec2(195.0, 380.0);    // where the look is aimed
uniform float focal = 420.0;              // points per unit of tangent
uniform float yaw = 0.0;
uniform float pit = 0.0;
uniform float net = 1.0;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 p = (UV * area - mid) / focal;
	vec3 v = normalize(vec3(p.x, -p.y, 1.0));
	float cp = cos(pit);
	float sp = sin(pit);
	float y = v.y * cp + v.z * sp;
	float z = -v.y * sp + v.z * cp;
	float lon = atan(v.x, z) + yaw;
	float lat = asin(clamp(y, -1.0, 1.0));
	vec3 c = textureLod(night, vec2(lon / TAU + 0.5, clamp((0.5 - lat / PI) * 1.5, 0.0, 0.999)), 0.0).rgb;
	c *= c;
	c = mix(vec3(dot(c, vec3(0.3, 0.5, 0.2))), c, 1.18) * (0.82 + 0.55 * smoothstep(0.02, 0.30, c.b));
	// the net: parallels every 20 degrees, meridians every 30
	float px = 0.55 / focal;
	float la = lat * 57.29578;
	float lo = lon * 57.29578;
	float a = abs(fract(la / 20.0 + 0.5) - 0.5) * 20.0;
	float o = abs(fract(lo / 30.0 + 0.5) - 0.5) * 30.0 * cos(lat);
	float w = px * 57.29578;
	float g = smoothstep(w * 1.7, w * 0.5, a) + smoothstep(w * 1.7, w * 0.5, o);
	c += vec3(0.93, 0.73, 0.42) * g * 0.060 * net * smoothstep(-0.12, 0.35, lat + 0.12);
	// the frame of the screen a little darker, so the look rests in the middle
	vec2 q = UV - vec2(0.5, 0.45);
	c *= 1.0 - 0.55 * smoothstep(0.16, 0.62, dot(q, q) * 1.55);
	c += (h2(FRAGCOORD.xy) - 0.5) / 160.0;
	COLOR = vec4(c, 1.0);
}
