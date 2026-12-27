shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/cabinet.gdshaderinc"

// The old 8/16-sided RockKit cuts can stay in the display as real meshes.
// A studio's screen_texture would see black behind a transparent specimen.
// Instead, follow the ray through the pavilion to the warm and cool sides
// of the room. No copy of the phone screen, depth texture or cube map.
uniform vec3 stone = vec3(.38,.178,.08); // SpecMat's linear colour
uniform int sides = 16;
uniform float film = .45;
uniform float presence = 0.;
varying vec3 object_pos;
varying vec3 incoming;
varying vec3 smooth_n;

void vertex() {
	object_pos = VERTEX;
	incoming = transpose(mat3(MODEL_MATRIX)) *
		((MODEL_MATRIX * vec4(VERTEX,1.)).xyz - INV_VIEW_MATRIX[3].xyz);
	smooth_n = NORMAL;
}

vec4 boundary(vec3 origin, vec3 ray) {
	// Exactly the four straight sections of RockKit.gem. The apothem
	// at height y is min(intercepts - y * slopes) * cos(PI/sides).
	vec2 half_step = sides == 8 ? vec2(.38268343,.92387953) : vec2(.19509032,.98078528);
	vec2 step_angle = sides == 8 ? vec2(.70710678,.70710678) : vec2(.38268343,.92387953);
	mat2 turn = mat2(step_angle.yx,vec2(-step_angle.x,step_angle.y));
	vec4 slopes = half_step.y * vec4(1.26086957,1.,-1.125,-11.);
	vec4 bound = half_step.y * vec4(.0,.12,1.1825,7.7) + slopes*origin.y;
	vec4 dy = slopes*ray.y;
	vec2 radial = half_step;
	vec3 face = vec3(0.,1.,0.);
	float best = 4.;
	for (int i = 0; i < 16; ++i) {
		if (i >= sides) break;
		vec4 d = vec4(dot(ray.xz,radial))-dy;
		vec4 t = (bound-dot(origin.xz,radial))/max(d,vec4(.00001));
		t = mix(vec4(5.),t,greaterThan(d,vec4(.00001)));
		float k = min(min(t.x,t.y),min(t.z,t.w));
		if (k < best) {
			float h = k == t.w ? slopes.w : (k == t.z ? slopes.z : (k == t.y ? slopes.y : slopes.x));
			face = vec3(radial.x,-h,radial.y);
			best = k;
		}
		radial = turn*radial;
	}
	return vec4(cabinet_dir(face),clamp(best,.0,1.9));
}

float flash(vec3 r, vec3 d, float focus) {
	float k = max(0.,1.-dot(r,cabinet_dir(d)));
	float f = 1./(1.+k*focus);
	return f*f;
}

vec3 room(vec3 r) {
	// The long reflector and the small bulb above this shelf, blue
	// panes across the room, gold posts, and the red cushions below.
	vec3 result = vec3(.096,.056,.053);
	float window = smoothstep(.49,.876,r.z);
	float sky = smoothstep(-.13,.37,r.y);
	float bars = min(abs(fract(.5+r.x*3.)-.5),abs(fract(.5+r.y*2.7)-.5));
	result += vec3(.33,.51,.86)*window*sky*smoothstep(.011,.074,bars);
	result += vec3(.186,.064,.033)*smoothstep(.06,.68,-r.y);
	result += vec3(.62,.44,.17)*smoothstep(.942,.992,abs(r.x));
	float strip = 1./(1.+22.*abs(.41-r.y+.18*r.x));
	result += vec3(1.,.74,.377) * (
		strip*strip*(.5+.81*window)+2.6*flash(r,vec3(-.14,1.,.23),23.)+
		.94*flash(r,vec3(.84,.34,-.65),22.));
	return result;
}

void fragment() {
	vec3 v = cabinet_dir(incoming);
	vec3 nn = cross(cabinet_dir(dFdx(object_pos)),cabinet_dir(dFdy(object_pos)));
	vec3 n = cabinet_dir(sides == 0 ? smooth_n : nn);
	n *= dot(n,v) < 0. ? 1. : -1.;
	mat3 basis = mat3(MODEL_MATRIX);
	vec3 r = cabinet_dir(basis*reflect(v,n));
	float edge = 1.-clamp(-dot(v,n),0.,1.);
	vec3 through = refract(v,n,.656);
	vec3 p = object_pos-.00035*n;
	float distance_in = .26;
	if (sides > 0) {
		distance_in = 0.;
		for (int j = 0; j < 3; ++j) {
			vec4 exit_face = boundary(p,through);
			distance_in += exit_face.w;
			p += exit_face.w*through;
			vec3 out_ray = refract(through,-exit_face.xyz,1.52439);
			if (dot(out_ray,out_ray) > .001) {
				through = out_ray;
				break;
			}
			through = reflect(through,exit_face.xyz);
			p -= exit_face.xyz*.00035;
		}
	} else {
		through.y = abs(through.y);
	}
	vec3 pigment = sqrt(max(stone,vec3(.0)));
	vec3 hue = pigment/max(.3,max(max(pigment.r,pigment.g),pigment.b));
	vec3 light = room(cabinet_dir(basis*through));
	float depth = clamp(distance_in*.53,.0,1.);
	vec3 core = mix(vec3(1.),hue,.69+.26*depth);
	vec3 c = pigment*(.26+.18*(1.-depth)) + core*light*1.18;
	c += room(r)*(.48+.69*edge*edge);
	c += film*.12*(.5+.5*cos(vec3(.8,2.7,4.4)+7.*edge+distance_in*3.));
	c += vec3(.91,.97,1.)*(edge*edge*.47+1.47*flash(r,vec3(-.63,.32,.71),56.));
	c *= .77+.28*smoothstep(.0,.53,object_pos.y);
	ALBEDO = cabinet_linear(cabinet_rolloff(c));
	ALPHA = presence;
}
