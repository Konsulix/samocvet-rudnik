shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// The wheel and the card share the same clipped triangles. Only internal
// reflection uses a reduced hull (two traversals of at most 16 planes).
uniform vec3 body : source_color;
uniform vec3 body2 : source_color;
uniform float zone_k = 0.0;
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

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x),
		mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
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
		// Crystal growth steps, islands of frost and a broken, shell-like fracture.
		vec2 st = point.xy + point.z * vec2(0.67, -0.41) + fract(seed);
		float cloud = grain(st * 4.0) * 0.66 + grain(st * 15.0) * 0.34;
		float grit = grain(st * 65.0);
		float ridge = grain(vec2(st.x * 6.0, point.y * 60.0 + cloud * 3.0));
		float frost = smoothstep(0.49, 0.81, cloud + 0.19 * (grit - 0.5));
		float key = max(0.0, dot(wn, vec3(-0.49,0.81,0.32)));
		float glint = max(0.0, dot(refl,vec3(-0.46,0.74,0.49)));
		c = dye * (0.08 + 0.58 * key + 0.21 * ridge + 0.29 * cloud);
		c += (0.004 + 0.076 * frost + 0.035 * ridge * ridge) * (0.25 + key);
		c += (0.3 + grit) * pow(glint, 14.0) + vec3(0.25,0.38,0.54) * rim * rim;
		c += edge * (0.05 + 0.19 * grit);
		c += vec3(0.52,0.68,0.9) * smoothstep(0.76, 0.95, grit) * frost;
		if (UV.y > 1.5) {
			vec2 fault = st + (cloud - 0.5) * 0.31 + ridge * 0.016;
			float shell_mark = fract(length(fault) * 7.0 + 1.8 * grain(st * 3.2));
			float split = 1.0 - smoothstep(0.0,0.023,abs(shell_mark - 0.075));
			c = dye * (0.15 + 0.45 * cloud) + vec3(0.87,0.8,0.78)
				* (0.04 + 0.26 * grit * grit + 0.15 * shell_mark + 0.48 * split + edge);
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
		float line = 1.0 - smoothstep(0.008,0.032,abs(d));
		c += vec3(0.26,0.095,0.012) * step(0.0,d) * (0.42 + pulse * 0.36);
		c += vec3(1.65,1.24,0.59) * line;
	}
	ALBEDO = mix(c, vec3(1.3), flash);
}
