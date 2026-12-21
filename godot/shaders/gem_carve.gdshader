shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// The wheel and the card share the same clipped triangles. Only internal
// reflection uses a reduced hull (two traversals of at most 16 planes).
uniform vec3 body : source_color;
uniform vec3 body2 : source_color;
uniform mat3 cut_axes;
uniform float zone_k = 0.0;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform float seed = 0.0;
uniform float crust = 0.0;
uniform int count;
uniform vec4 shell[16];
uniform int n_target = 0;
uniform vec4 target[24];
uniform float pulse = 0.0;
uniform float flash = 0.0;
uniform float display = 0.0;
uniform float sweep = 1.0;
uniform float fresh = 10000.0;
uniform float polish = 1.0;
uniform float stroke_score = 1.0;

varying vec3 point;
varying flat vec3 normal;
varying flat float face;

void vertex() {
	point = VERTEX;
	normal = NORMAL;
	face = UV2.x;
}

// Angular bands of the work lamp and its cool return, with dark flags.
// Tilt the tent to keep the spaces between the lights off the table axis.
vec3 lightbox(vec3 r) {
	vec3 v = vec3(r.x + 0.21*r.y, r.y - 0.21*r.x + 0.18*r.z, r.z - 0.18*r.y);
	float sky = smoothstep(-0.2,0.65,v.y);
	float seam = abs(abs(v.x) - abs(v.z));
	float dark = 1.0 - smoothstep(0.61,0.89,v.z);
	float skybox = smoothstep(0.08,0.22,seam) * smoothstep(-0.41,0.17,v.y);
	float lamp = (1.0 - smoothstep(0.008,0.042,abs(v.x+0.46))) * smoothstep(0.06,0.29,abs(v.z-0.18));
	float silk = 1.0 - smoothstep(0.003,0.022,abs(abs(v.y - 0.1)-0.47));
	float stripe = smoothstep(0.1,0.19,abs(v.z-0.18)) * (1.0 - smoothstep(0.17,0.3,abs(v.z-0.18)));
	vec3 neutral = mix(vec3(0.42,0.62,1.0),vec3(1.0,0.94,0.84),sky);
	return vec3(0.003,0.006,0.014) + neutral * (skybox * (0.105 + 0.47*sky*(0.26+seam))*dark
		+ lamp * (0.18 + 3.8*sky) + silk * smoothstep(0.24,0.51,seam)*3.3 + stripe * (0.25 + 0.38*dark))
		+ vec3(8.0,6.6,4.7) * smoothstep(0.97,0.998,dot(r,vec3(-0.54,0.77,0.34)));
}

// Approximate the smaller pavilion halves and stars at a hit on the
// coarse shell. Fold in the stone's frame, not in screen coordinates.
vec3 minor_face(vec3 p, vec3 n) {
	vec3 v = transpose(cut_axes) * (p + vec3(0,0.27,0));
	vec3 h = transpose(cut_axes) * n;
	vec2 axis = h.xz * inversesqrt(max(0.001,dot(h.xz,h.xz)));
	vec2 side = vec2(-axis.y,axis.x);
	float x = dot(v.xz,axis);
	float z = dot(v.xz,side);
	float wing = step(0.31 - 0.23*x,abs(z));
	float end = step(0.62, x + abs(z)*0.46);
	h.xz += side * (0.14*sign(z)*wing) + axis * (0.13*end - 0.068*wing);
	return cut_axes * normalize(h);
}

vec3 interior(vec3 p, vec3 ray, mat3 world, vec3 dye) {
	float path = 0.0;
	vec3 split = vec3(0.0);
	vec3 inclusion = p + ray*0.52;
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
		n = minor_face(p,n);
		float cos_a = dot(ray, n);
		split = ray - n * cos_a;
		if (cos_a > 0.786) {
			ray = refract(ray, -n, 1.61);
			break;
		}
		ray = reflect(ray, n);
	}
	// A dimmer second image out through the crown. Fold the exit in
	// octants about the cut axis to approximate the last row of stars.
	vec3 exit_p = transpose(cut_axes) * (p + ray*0.61 + vec3(0,0.27,0));
	vec2 v = abs(exit_p.xz);
	vec2 dir = step(vec2(max(v.x,v.y)*0.4142),v) * sign(exit_p.xz);
	// Three widths of the exit band break up a broad back face,
	// especially on the rose where the base has just one normal.
	float radial = max(v.x,v.y) + 0.4142*min(v.x,v.y);
	float tier = step(0.38, radial) + step(0.72, radial);
	vec3 star = normalize(vec3(dir.x,2.4 - tier*0.65,dir.y));
	vec3 r = normalize(world * (ray + p * 0.29));
	vec3 ghost = normalize(world * (reflect(ray,cut_axes*star) + p*0.24));
	float pale = smoothstep(0.09,0.62,min(dye.x, min(dye.y,dye.z)));
	vec3 offset = world * split * mix(0.012,0.043,pale);
	vec3 light = lightbox(r);
	vec3 fire = vec3(lightbox(r - offset).r, light.g, lightbox(r + offset).b);
	fire = mix(light,fire,0.56 + pale*0.32);
	vec3 tint = pow(max(dye, vec3(0.003)), vec3(0.44 + 0.36 * path));
	vec3 white = lightbox(ghost);
	// Small, hot reflections of the filament in otherwise dark facets.
	float pin = abs(fract(1.62 * ghost.x + 0.71 * ghost.z) - 0.5);
	float facets = abs(fract(1.21*ghost.x + 1.74*ghost.y - 1.16*ghost.z) - 0.5);
	float hot = (1.0 - smoothstep(0.02,0.16,facets))*smoothstep(0.12,0.36,pin);
	float filament = (1.0 - smoothstep(0.0,0.028,pin)) * smoothstep(0.46,0.74,abs(ghost.y));
	white += vec3(3.9,3.3,2.4) * filament;
	white += hot * mix(vec3(0.71,1.41,2.02),vec3(2.2,1.56,0.84),step(0.0,ghost.x));
	// Dispersion in the small return highlights, strongest on pale cuts.
	vec3 prism = max(vec3(0.0),1.0 - abs(vec3(facets)-vec3(0.21,0.145,0.08))*15.0);
	white += prism*prism * (0.14 + 1.82*pale) * smoothstep(0.22,0.47,pin);
	// A polished window can still look out through the back of the
	// rough. Its inclusions recede as the remaining skin is ground off.
	vec3 haze = vec3(0.0);
	if (crust > 0.0) {
		vec2 uv = inclusion.xy * 0.41 + inclusion.z * vec2(-0.19,0.27) + fract(seed);
		vec4 veil = texture(skin,uv);
		vec4 dust = texture(skin,uv*0.57 + r.xy*0.085);
		haze = (dye + 0.018) * (0.024 + 0.34*veil.b*dust.b + 0.55*dust.a);
		haze += vec3(0.88,0.74,0.62) * veil.a * (0.04 + 0.46*light.g);
	}
	vec3 crystal = fire * (tint * 1.19 + 0.014) + white * (0.35*tint + 0.034);
	return haze*crust + crystal*(1.0 - 0.32*pale) + filament*0.19 + dye*0.013;
}

void fragment() {
	vec3 n = normalize(normal);
	mat3 world = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	vec3 view = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
	vec3 wn = world * n;
	vec3 refl = reflect(-view, wn);
	float rim = 1.0 - clamp(dot(view, wn), 0.0, 1.0);
	vec3 dye = mix(body, body2, zone_k * smoothstep(-0.25, 0.25, point.x + point.y * 0.3));
	float edge = 1.0 - smoothstep(0.0, 0.008, UV.x);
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
		float layer = fract(dot(point,vec3(0.77,2.6,-0.16)) + 0.044*heart.b + 0.021*veil.b);
		float border = smoothstep(0.64,0.92,layer) * (1.0-smoothstep(0.92,1.0,layer));
		float smoke = (0.28 + 0.84 * heart.b) * (0.35 + veil.b);
		tint = mix(tint, dye, 0.36);
		tint *= (0.68 + 0.44 * veil.b + border*0.22) * (0.72 + 0.61 * max(dot(wn,key),0.0));
		c = tint * (0.013 + smoke * (0.12 + thin * 1.48) + 0.085 * lit + 0.16 * cool);
		c += (0.008 + 0.135 * frost*frost) * (0.16 + 0.83 * lit + cool * 0.5) * (0.55 + dye*0.68);
		c += vec3(0.65,0.82,1.0) * (0.045*window + rim*rim*(0.06 + cool*0.25));
		c += vec3(1.0,0.87,0.68) * (0.44*glint + 0.065*pow(lit,16.0)) * (1.0 - frost*0.62);
		c += vec3(0.58,0.72,0.92) * border * frost * (0.013 + 0.072*lit) * veil.b;
		c += (0.09 + lit + cool) * (etch.a * (0.045 + 0.46*heart.b) + edge * (0.07 + etch.b * 0.17));
		c += (0.24 + dye) * (veil.a * (0.12 + 0.91*etch.b) + heart.a * 0.19) * (0.36 + 0.64 * lit);
		if (UV.y > 1.5) {
			float shell_mark = fract(length(uv + 0.032 * veil.b) * 13.0 + 0.17 * etch.b);
			float split = 1.0 - smoothstep(0.0,0.18,abs(shell_mark - 0.2));
			c = c * 0.68 + vec3(0.87,0.8,0.78) * (0.035 + 0.22*etch.b + 0.16*split + edge + etch.a);
			if (face >= fresh) {
				c += vec3(1.0,0.13,0.018) * (1.0-polish) * (0.18 + edge + split);
			}
		}
	} else {
		vec3 ray = refract(transpose(world) * -view, n, 1.0 / 1.61);
		c = interior(point, ray, world, dye);
		c = mix(c, lightbox(normalize(refl + world * point * 0.095)), 0.022 + 0.79 * pow(rim, 5.0));
		float glitter = smoothstep(0.76,0.98, dot(refl,vec3(-0.54,0.77,0.34)));
		c += edge * (0.008 + 0.14 * max(refl.y, 0.0) + glitter * 0.71);
		if (display > 0.0) {
			// Light the crown on both the bench and the card. Only the
			// initial move through the lamp is driven by the reveal.
			vec3 pos = world * point;
			float band = abs(pos.x - pos.y*0.43 - mix(-2.2,2.2,sweep));
			float ribbon = 1.0 - smoothstep(0.0,0.21,band);
			vec3 key = normalize(vec3(-0.57+0.18*sin(TIME*1.6),0.73,0.44));
			float glint = smoothstep(0.966,0.999,dot(normalize(refl + 0.18 * pos),key));
			c += (vec3(1.0,0.86,0.63) * (ribbon * (0.12 + glitter*0.82 + edge) + glint*0.78)
				+ c*0.24 + edge * vec3(0.067,0.092,0.13)) * display;
		}
		if (face >= fresh && polish < 1.0) {
			// The lap leaves parallel arcs in a veil of wet powder. The
			// veil clears behind a narrow travelling specular reflection.
			vec3 pos = world * point;
			float across = pos.x + pos.y * 0.37 - pos.z * 0.23;
			float d = across - mix(-1.96,1.96,polish);
			float scratch = pos.y * 0.85 + pos.x * (0.18*pos.x + 0.19) + pos.z*0.41;
			vec4 grit = texture(skin, vec2(pos.x * 0.067, scratch * 0.67) + fract(seed));
			float fines = texture(skin,point.xy * 0.73 + point.z*0.44).b;
			float groove = smoothstep(0.48,0.69,grit.g + 0.07 * sin(scratch*97.0 + 6.0*grit.b));
			float coat = smoothstep(-0.28,0.25,d + 0.36*(grit.b-0.5));
			float streak = 1.0 - smoothstep(0.0,0.12,abs(d));
			float clean = step(0.99, stroke_score);
			float chip = 1.0 - step(0.5, stroke_score);
			vec3 powder = mix(dye * 0.34,vec3(0.69,0.74,0.78),0.11 + 0.29*grit.b + 0.21*groove + 0.22*fines);
			powder *= 0.26 + 0.39 * (1.0-rim) + 0.26 * grit.r;
			c = mix(c, powder, coat * (0.93-0.24*chip));
			vec3 hot = mix(vec3(0.52,0.76,1.0), vec3(1.0,0.84,0.45),clean);
			hot = mix(hot,vec3(1.0,0.09,0.017),chip);
			c += hot * (streak * (0.49 + clean*1.65) + edge*0.45*coat);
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
		c *= 1.0 - halo*0.70;
		c += vec3(0.075,0.026,0.006) * step(0.0,d) * (0.29 + pulse * 0.26 + halo);
		c += vec3(1.45,0.97,0.41) * line;
	}
	ALBEDO = mix(c, vec3(1.3), flash);
}
