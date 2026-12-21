shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// The wheel and the card share the same clipped triangles. Only internal
// reflection uses a reduced hull (two traversals of at most 16 planes).
uniform vec3 body : source_color;
uniform vec3 body2 : source_color;
uniform float zone_k = 0.0;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform float seed = 0.0;
uniform int count;
uniform vec4 shell[16];
uniform int n_target = 0;
uniform vec4 target[24];
uniform float pulse = 0.0;
uniform float flash = 0.0;
uniform float fresh = 10000.0;
uniform float polish = 0.0;

varying vec3 point;
varying flat vec3 normal;
varying flat float face;

void vertex() {
	point = VERTEX;
	normal = NORMAL;
	face = UV2.x;
}

// Tall strips of warm and cool light separated by the dark tent seams.
vec3 lightbox(vec3 r) {
	vec3 a = abs(r);
	float rib = abs(a.x - a.z);
	float sky = smoothstep(0.12, 0.18, r.y);
	float window = smoothstep(0.29, 0.32, rib) * (1.0 - smoothstep(0.89, 0.93, a.y));
	float strip = 1.0 - smoothstep(0.055, 0.088, abs(r.y + 0.28));
	float lamp = 1.0 - smoothstep(0.025, 0.06, abs(r.x + 0.46));
	return vec3(0.005,0.01,0.022) + (0.065 + 0.87 * sky) * (0.065 + window)
		+ vec3(1.35,1.8,2.4) * strip + vec3(3.0,2.65,2.22) * lamp * sky
		+ vec3(1.3,1.65,2.2) * smoothstep(0.88, 0.92, r.y);
}

vec3 interior(vec3 p, vec3 ray, mat3 world, vec3 dye) {
	float path = 0.0;
	vec3 split = vec3(0.0);
	for (int b = 0; b < 2; b++) {
		float near_t = 100.0;
		vec3 n = vec3(0.0);
		for (int i = 0; i < count; i++) {
			vec4 plane = shell[i];
			float den = dot(plane.xyz, ray);
			float dist = plane.w - dot(plane.xyz, p);
			if (den > 0.0001 && dist > 0.0001 && dist < near_t * den) {
				near_t = dist / den;
				n = plane.xyz;
			}
		}
		if (near_t > 10.0) break;
		p += ray * near_t;
		path += near_t;
		float cos_a = dot(ray, n);
		split = ray - n * cos_a;
		if (cos_a > 0.786) {
			ray = refract(ray, -n, 1.61);
			break;
		}
		ray = reflect(ray, n);
	}
	// Reflected bands from the sides of the light tent. Parallax
	// across the exit point breaks up the table as the stone turns.
	vec3 r = normalize(world * (ray + p * 0.19));
	vec3 offset = world * split * 0.052;
	vec3 light = lightbox(r);
	vec3 fire = vec3(lightbox(r - offset).r, light.g, lightbox(r + offset).b);
	vec3 tint = pow(max(dye, vec3(0.004)), vec3(0.62 + 0.46 * path));
	float seam = abs(fract(2.2 * (r.z + r.y) + r.x) - 0.5);
	float beam = (1.0 - smoothstep(0.018, 0.06, seam)) * smoothstep(0.13,0.3,abs(r.y));
	return fire * (tint * 1.75 + 0.014) + dye * 0.024 + beam * (0.16 + 0.76 * dye);
}

void fragment() {
	vec3 n = normalize(normal);
	mat3 world = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	vec3 view = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
	vec3 wn = world * n;
	vec3 refl = reflect(-view, wn);
	float rim = 1.0 - clamp(dot(view, wn), 0.0, 1.0);
	vec3 dye = mix(body, body2, zone_k * smoothstep(-0.25, 0.25, point.x + point.y * 0.3));
	float edge = 1.0 - smoothstep(0.0, 0.007, UV.x);
	vec3 c;
	if (UV.y < 0.5 || UV.y > 1.5) {
		// Local orientation keeps the growth lines across the prism. The
		// two inclusion layers shift under the skin as the view changes.
		vec3 t = normalize(cross(abs(n.y) < 0.96 ? vec3(0,1,0) : vec3(1,0,0), n));
		vec3 b = cross(n,t);
		vec2 uv = vec2(dot(point,t), dot(point,b)) * 0.47 + fract(seed * vec2(0.13,0.27) + face * vec2(0.61,0.31));
		vec4 etch = texture(skin, uv);
		vec3 inside = refract(transpose(world) * -view,n,0.64);
		vec2 parallax = vec2(dot(inside,t),dot(inside,b));
		vec4 veil = texture(skin, uv * 0.67 + 0.09 * parallax);
		vec4 heart = texture(skin, uv * 0.83 + 0.29 * parallax + 0.37);
		float depth = 4.0;
		for (int i = 0; i < count; i++) {
			vec4 q = shell[i];
			float den = dot(q.xyz,inside);
			if (den > 0.001) depth = min(depth,max(q.w-dot(q.xyz,point),0.0)/den);
		}
		float rind = 1.0 - smoothstep(0.0,0.034 + 0.058*etch.b,UV.x);
		float wear = rind * rind * (0.17 + etch.b*0.52);
		float frost = clamp(0.06 + etch.b * 0.79 + rind * 0.22,0.0,1.0);
		vec2 slope = (etch.rg - 0.5) * (0.37 + frost * 0.62);
		vec3 rough = normalize(mix(wn,world * normalize(point + vec3(0,0.27,0)),wear) - world * (t*slope.x + b*slope.y));
		vec3 key = normalize(vec3(-0.67,0.82,0.49));
		vec3 back = normalize(vec3(0.85,0.57,-0.41));
		float lit = max(dot(rough,key),0.0);
		float cool = max(dot(rough,back),0.0);
		vec3 r = reflect(-view,rough);
		float glint = pow(max(dot(key,r),0.0),51.0) + pow(max(dot(back,r),0.0),25.0);
		float window = smoothstep(0.88,0.99,abs(r.x - 0.28*r.y));
		vec3 tint = pow(max(vec3(0.003),dye),vec3(0.59 + depth * 0.48));
		float thin = exp2(-depth * 1.56);
		float smoke = (0.28 + 0.84 * heart.b) * (0.35 + veil.b);
		tint = mix(tint, dye, 0.36);
		c = tint * (0.013 + smoke * (0.12 + thin * 1.48) + 0.085 * lit + 0.16 * cool);
		c += (0.008 + 0.135 * frost*frost) * (0.16 + 0.83 * lit + cool * 0.5) * (0.55 + dye*0.68);
		c += vec3(0.65,0.82,1.0) * (0.045*window + rim*rim*(0.06 + cool*0.25));
		c += vec3(1.0,0.87,0.68) * (0.44*glint + 0.065*pow(lit,16.0)) * (1.0 - frost*0.62);
		c += (0.09 + lit + cool) * (etch.a * (0.045 + 0.46*heart.b) + edge * (0.07 + etch.b * 0.17));
		c += (0.24 + dye) * (veil.a * (0.12 + 0.91*etch.b) + heart.a * 0.19) * (0.36 + 0.64 * lit);
		if (UV.y > 1.5) {
			float shell_mark = fract(length(uv + 0.032 * veil.b) * 13.0 + 0.17 * etch.b);
			float split = 1.0 - smoothstep(0.0,0.18,abs(shell_mark - 0.2));
			c = c * 0.68 + vec3(0.87,0.8,0.78) * (0.035 + 0.22*etch.b + 0.16*split + edge + etch.a);
		}
	} else {
		vec3 ray = refract(transpose(world) * -view, n, 1.0 / 1.61);
		c = interior(point, ray, world, dye);
		c = mix(c, lightbox(refl), 0.055 + 0.89 * pow(rim, 5.0));
		c += edge * (0.025 + 0.38 * max(refl.y, 0.0));
		if (face >= fresh) {
			float sweep = point.x * 0.68 + point.y * 0.34 + point.z * 0.64;
			float band = 1.0 - smoothstep(0.01, 0.25, abs(sweep - mix(-1.9,1.9,polish)));
			c += vec3(1.0,0.84,0.52) * (band * 1.6 + edge * 0.62) * (1.0 - step(1.0, polish));
		}
	}
	// Mark the boundary of the whole volume to be removed, without
	// drawing the buried portions of the other planes through the stone.
	if (n_target > 0) {
		float d = -10.0;
		for (int i = 0; i < n_target; i++) {
			d = max(d, dot(target[i].xyz, point) - target[i].w);
		}
		float line = 1.0 - smoothstep(0.002,0.019,abs(d));
		float halo = 1.0 - smoothstep(0.015,0.11,abs(d));
		c *= 1.0 - halo*0.45;
		c += vec3(0.075,0.026,0.006) * step(0.0,d) * (0.29 + pulse * 0.26 + halo);
		c += vec3(1.45,0.97,0.41) * line;
	}
	ALBEDO = mix(c, vec3(1.3), flash);
}
