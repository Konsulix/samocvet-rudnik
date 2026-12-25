shader_type canvas_item;
// The Mines tab's sky (screens/mines_sky.gd), the player inside a sphere: every pixel's way into the night is found and the
// baked glow (assets/ui/sky/night.png, prototype/tools/sky/bake_sky.py: kept as a square root) read there. The haze flows:
// two copies of it are carried along slow whirls (sky/noise.png) and take turns, each brought back while the other shows.
// Over it the dotted net of an old celestial globe, on the edge of seeing. The stars are points of their own (sky_stars),
// the mountains theirs (sky_ridge).

uniform sampler2D night : filter_linear, repeat_enable;
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec2 area = vec2(390.0, 844.0);   // the rect, points
uniform vec2 mid = vec2(195.0, 380.0);    // where the look is aimed
uniform float focal = 420.0;              // points per unit of tangent
uniform float yaw = 0.0;
uniform float pit = 0.0;
uniform float net = 1.0;
uniform float trail = 0.0;                // whirled round (SkyWhirl): the glow drawn out along the turn, radians
uniform float flash = 0.0;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// dashes along a line: `x` degrees along it, `w` a point in degrees (their ends as soft as the line's sides: no shimmer)
float dash(float x, float w) {
	float d = abs(fract(x / 2.5) - 0.5) * 2.5;
	return smoothstep(0.42 + w, 0.42 - w, d);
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
	vec2 at = vec2(lon / TAU + 0.5, (0.5 - lat / PI) * 1.5);
	vec2 whirl = textureLod(noise, at * vec2(5.0, 1.8) + TIME * vec2(0.0011, 0.0), 0.0).rg - 0.5;
	// (round the zenith the picture's columns run together: there the noise would show as rays)
	float calm = smoothstep(1.10, 0.62, lat);
	whirl = (vec2(0.018, 0.0) + whirl * vec2(0.040, 0.062)) * calm;
	float t1 = fract(TIME / 22.0);
	float t2 = fract(TIME / 22.0 + 0.5);
	vec2 a1 = at + whirl * (t1 - 0.5);
	vec2 a2 = at + whirl * (t2 - 0.5) ;
	a1.y = clamp(a1.y, 0.0, 0.999);
	a2.y = clamp(a2.y, 0.0, 0.999);
	vec3 c = mix(textureLod(night, a1, 0.0).rgb, textureLod(night, a2, 0.0).rgb, abs(t1 * 2.0 - 1.0));
	if (abs(trail) > 0.004) {
		for (int i = 1; i < 6; i++) c += textureLod(night, vec2(a1.x - trail / TAU * float(i) * 0.3, a1.y), 0.0).rgb;
		c /= 6.0;
	}
	c *= c;
	// light wandering through the clouds
	float glow = textureLod(noise, at * vec2(7.0, 2.6) + TIME * vec2(-0.0065, 0.0040), 0.0).r;
	c *= 1.0 + 0.85 * calm * (glow - 0.5) * smoothstep(0.02, 0.16, c.b);
	c = mix(vec3(dot(c, vec3(0.3, 0.5, 0.2))), c, 1.18) * (0.82 + 0.55 * smoothstep(0.02, 0.30, c.b));
	// the net: parallels every 20 degrees, meridians every 30
	float w = 57.29578 / focal;
	float la = lat * 57.29578;
	float lo = lon * 57.29578;
	float a = abs(fract(la / 20.0 + 0.5) - 0.5) * 20.0;
	float o = abs(fract(lo / 30.0 + 0.5) - 0.5) * 30.0 * cos(lat);
	float g = smoothstep(w, w * 0.2, a) * dash(lo, w / max(0.2, cos(lat))) + smoothstep(w, w * 0.2, o) * dash(la, w);
	c += vec3(0.93, 0.80, 0.58) * g * 0.046 * net * smoothstep(-0.12, 0.35, lat + 0.12);
	// the frame of the screen a little darker, so the look rests in the middle
	vec2 q = UV - vec2(0.5, 0.45);
	c *= 1.0 - 0.55 * smoothstep(0.16, 0.62, dot(q, q) * 1.55);
	c *= 1.0 + 0.45 * flash;
	c += vec3(0.09, 0.12, 0.18) * flash * (1.0 - min(1.0, c.b));
	c += (h2(FRAGCOORD.xy) - 0.5) / 160.0;
	COLOR = vec4(c, 1.0);
}
