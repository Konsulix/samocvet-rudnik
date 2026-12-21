shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// The wheel and the card share the same clipped triangles. The same live
// planes bound the internal light paths, including the moving cuts.
uniform vec3 body : source_color;
uniform vec3 body2 : source_color;
uniform int matte_count;
uniform float zone_k = 0.0;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform float seed = 0.0;
uniform float crust = 0.0;
uniform int count;
uniform vec4 shell[128];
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

// The studio is a small dome around the cut. Point and direction both
// matter: a nearby window slides across a facet as the stone is turned.
float panel(vec2 p, vec2 extent, float penumbra) {
	vec2 d = abs(p) - extent;
	return 1.0 - smoothstep(-penumbra,penumbra,max(d.x,d.y));
}

vec3 studio_light(vec3 r) {
	const vec3 amber = vec3(1.0,0.78,0.52);
	const vec3 ice = vec3(0.58,0.81,1.0);
	float high = smoothstep(-0.15,0.64,r.y);
	float hood = smoothstep(0.58,0.94,r.z);
	vec3 sky = mix(ice*0.024,vec3(0.48,0.54,0.65),high);
	vec3 c = sky * (1.0-0.98*hood) * (0.32+0.68*abs(r.z));
	float under = smoothstep(-0.15,0.63,-r.y);
	vec3 beam = normalize(vec3(-0.47,0.75,0.46));
	float shade = dot(beam,r);
	float pocket = dot(r,normalize(vec3(0.3,0.85,-0.41)));
	c += vec3(1.0,0.75,0.9) * (0.46*smoothstep(0.18,1.0,pocket) + 2.2*smoothstep(0.93,0.995,pocket));
	c += vec3(0.67,0.75,1.0) * smoothstep(0.16,0.83,shade)*0.37;
	c += ice*under*0.49*max(0.0,1.0-abs(2.6*r.x-r.z));
	// Cross bars in the high arched window, a dark flag against the sky.
	vec2 w = vec2(r.z + 0.26*r.y, r.y - 0.26*r.z);
	float frame = panel(w - vec2(-0.03,0.17),vec2(0.54,0.65),0.033)*step(0.0,r.x);
	float bars = smoothstep(0.016,0.037,abs(w.x-0.1))*smoothstep(0.025,0.046,abs(w.y-0.31));
	c += ice*frame*bars*(0.26 + 2.7*high)*(0.35+0.95*smoothstep(-0.28,0.53,w.x));
	c *= 1.0-0.96*panel(r.xz-vec2(-0.24,0.17),vec2(0.17,0.55),0.026);
	// Broad silk over the bench, brass rim and hot core of the lamp.
	vec2 silk = vec2(r.x+0.38*r.y,r.y-0.38*r.x);
	float box = panel(silk-vec2(-0.34,0.12),vec2(0.45,0.38),0.048)*step(r.z,0.0);
	c += box * vec3(1.0,0.95,0.89)*(0.48+smoothstep(-0.17,0.5,silk.y)*1.32);
	float lamp = dot(r,normalize(vec3(-0.73,0.64,0.35)));
	c += amber * (0.8*smoothstep(0.76,0.95,lamp)+13.0*smoothstep(0.977,0.996,lamp));
	c += amber * 4.8 * (1.0-smoothstep(0.003,0.014,abs(lamp-0.94)));
	// Reflections off the steel and two small return lights near the lens.
	vec2 steel = vec2(r.x-0.31*r.z,r.z+0.31*r.x);
	c += mix(amber,ice,smoothstep(-0.3,0.2,r.x)) * step(r.y,0.0) * (
		panel(steel-vec2(0.24,0.29),vec2(0.51,0.16),0.026)*1.6 +
		panel(steel+vec2(0.41,0.36),vec2(0.095,0.51),0.045)*2.1);
	c += vec3(6.7,7.1,8.0) * smoothstep(0.977,0.997,dot(r,normalize(vec3(0.48,0.16,0.85))));
	c += vec3(9.4,6.3,4.0) * smoothstep(0.984,0.999,dot(r,normalize(vec3(-0.37,-0.36,0.84))));
	// A broken crescent of reflected light on the steel below the cut.
	float dist = length(vec2(r.x+0.26,r.z-0.12));
	float crescent = 1.0-smoothstep(0.018,0.136,abs(dist-0.51));
	c += vec3(0.75,0.85,1.0)*crescent*under*(1.0+2.4*r.x);
	c += vec3(1.0,0.84,0.64)*smoothstep(0.94,1.0,dot(r,normalize(vec3(-0.48,-0.83,0.16))))*4.8;
	c *= 1.0-0.92*panel(silk-vec2(0.105,0.31),vec2(0.08,0.35),0.033)*step(0.0,r.z);
	// Narrow facets of the brass reflector. Alternating flags split up
	// broad whites, leaving pockets of black between the highlights.
	vec3 flag = normalize(vec3(0.72,0.35,-0.61));
	float mirror = dot(r,flag);
	float lip = 1.0-smoothstep(0.006,0.032,abs(mirror-0.18));
	float blind = smoothstep(0.18,0.22,mirror) - smoothstep(0.39,0.44,mirror);
	float axe = dot(r,normalize(vec3(-0.49,0.78,0.51)));
	float black = smoothstep(-0.36,-0.33,axe)-smoothstep(-0.12,-0.07,axe);
	c *= 1.0 - 0.94*max(blind,black);
	c += vec3(2.4,1.98,1.7)*lip*smoothstep(-0.11,0.25,r.z);
	return max(vec3(0.0),c) + vec3(0.003,0.002,0.006);
}

// Inside a convex stone the nearest positive plane intersection is the
// next exit. Compare fractions before dividing. The normal stored by the
// game may have been rounded for the card.
int next_face(vec3 p, vec3 ray, out float travel) {
	int hit = -1;
	travel = 9.0;
	for (int i = 0; i < count; i++) {
		vec4 plane = shell[i];
		float den = dot(plane.xyz,ray);
		float gap = plane.w - dot(plane.xyz,p);
		if (den > 0.00001 && gap > 0.000003 && gap < travel*den) {
			travel = gap / den;
			hit = i;
		}
	}
	return hit;
}

vec3 pigment(vec3 p) {
	return mix(body,body2,zone_k * smoothstep(-0.25,0.25,p.x+p.y*0.3));
}

// Keep the reflected fraction at an exit and continue through the stone.
// Each wavelength can hit a different facet, or internally reflect where
// the others escaped. Attenuation follows the length inside each zone.
// Light returned by the polished wheel beneath the cut. For a finite
// reflector the footprint at exit changes even across one flat facet.
vec3 returned_light(vec3 dir, vec3 origin) {
	vec3 l = studio_light(dir);
	vec3 q = origin + dir * (1.42 - 0.38*dot(origin,dir));
	vec2 v = vec2(q.x+0.38*q.y-0.29*q.z,q.z+0.57*q.y);
	float d = abs(dot(q,normalize(vec3(-0.42,0.09,0.87)))+0.32);
	float dark = smoothstep(0.035,0.06,d) - smoothstep(0.26,0.37,d);
	float strip = 1.0 - smoothstep(0.004,0.03,d);
	float slit = panel(v-vec2(-0.48,0.46),vec2(0.11,0.46),0.018);
	float point_a = smoothstep(0.69,0.96,1.0-length(v-vec2(0.82,0.42)));
	float point_b = smoothstep(0.74,0.98,1.0-length(v+vec2(0.3,1.5)));
	return l*(1.0-0.98*dark) + (vec3(3.9,3.8,3.5)*strip+vec3(2.0,3.4,4.1)*slit)
		+ vec3(6.7,4.8,2.4)*point_a + vec3(3.2,5.6,7.2)*point_b;
}

float channel(vec3 p, vec3 incident, vec3 n, mat3 world, float index, vec3 band) {
	vec3 ray = refract(incident,n,1.0/index);
	float energy = 1.0;
	float sum = 0.0;
	float f0 = (index-1.0)/(index+1.0);
	f0 *= f0;
	for (int b = 0; b < 7; b++) {
		float travel;
		int hit = next_face(p,ray,travel);
		if (hit < 0) break;
		vec3 dye = pigment(p + ray * (travel*0.5));
		float ink = max(0.017,dot(dye,band));
		energy *= pow(ink,0.34*travel);
		p += ray * travel;
		vec3 plane = normalize(shell[hit].xyz);
		float cos_a = clamp(dot(plane,ray),0.0,1.0);
		float k = 1.0-index*index*(1.0-cos_a*cos_a);
		if (hit < matte_count) {
			// A second view of the weathered surface through a clear facet.
			vec4 veil = textureLod(skin,p.xy*0.36+p.z*vec2(0.19,-0.23)+fract(seed),1.6);
			float key = max(0.0,dot(world*plane,normalize(vec3(-0.6,0.83,0.3))));
			sum += energy*(0.09+0.43*veil.b+veil.a*1.14)*(0.34+1.48*key);
			energy *= 0.34;
		} else if (k > 0.0) {
			float ct = sqrt(k);
			vec3 out_ray = index*ray + (ct-index*cos_a)*plane;
			float fresnel = f0 + (1.0-f0)*pow(1.0-ct,5.0);
			vec3 dir = normalize(world * (out_ray + (p+vec3(0.0,0.27,0.0))*0.65));
			sum += energy*(0.9-0.9*fresnel)*dot(returned_light(dir,world*(p+vec3(0.0,0.27,0.0))),band);
			energy *= mix(0.13,1.0,fresnel);
		}
		if (energy < 0.007) break;
		ray = reflect(ray,plane);
	}
	return sum + energy*0.075;
}

vec3 interior(vec3 p, vec3 incident, vec3 n, mat3 world, vec3 dye) {
	float pale = smoothstep(0.1,0.51,min(dye.x,min(dye.y,dye.z)));
	float spread = mix(0.014,0.021,pale);
	float index = mix(1.795,1.91,pale);
	vec3 light;
	light.r = channel(p,incident,n,world,index-spread,vec3(1,0,0));
	light.g = channel(p,incident,n,world,index,vec3(0,1,0));
	light.b = channel(p,incident,n,world,index+spread,vec3(0,0,1));
	vec3 tint = pow(max(dye,vec3(0.006)),vec3(0.4));
	return light * (0.7*tint + 0.23) * (1.01-0.57*pale) + tint*0.006;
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
		vec3 ray = transpose(world) * -view;
		c = interior(point, ray, n, world, dye);
		c = mix(c, studio_light(normalize(refl + world * point * 0.17)), 0.014 + 0.79 * pow(rim, 5.0));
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
				+ c*0.18 + edge * vec3(0.041,0.062,0.09)) * display;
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
