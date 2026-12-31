shader_type canvas_item;
render_mode unshaded, blend_add;
#include "res://shaders/astra/night_chart.gdshaderinc"

// One quad per source. Only its bounding rectangle grows on a fast turn.
// Integrate the PSF along a circular arc in the fragment, never as steps.
varying vec2 local;
varying vec4 shape;
varying vec4 light;
varying float spikes;

vec3 spectrum(float hue) {
	if (hue<.36) return mix(vec3(.33,.57,1.),vec3(.84,.923,1.),hue/.36);
	if (hue<.59) return vec3(.746,.878,1.);
	if (hue<.75) return vec3(.96,.915,1.);
	if (hue<.83) return vec3(.61,.917,1.);
	return mix(vec3(1.,.876,.63),vec3(1.,.469,.271),(hue-.83)/.17);
}

void vertex() {
	vec2 pivot = pole();
	vec2 centre = VERTEX - UV;
	float flux = COLOR.r;
	float bright = flux*flux;
	float phase = COLOR.b;
	float size = .285 + .615*COLOR.g + bright*.41;
	float t = turn.z*(.7+phase*.93)+31.*COLOR.a;
	float twinkle = .887+smoothstep(.42,.79,flux)*(.113*sin(t)+bright*.097*cos(t*1.63));
	float angle = theta();
	float tail = turn.y*(.69+.38*phase)*(paper && split ? .60 : 1.);
	vec2 p = pivot + roll(angle)*(centre-pivot);
	if (paper && wave.z>=0. && wave.z<1.24) {
		vec2 front = crest(p);
		p += 8.*front.x*(p-wave.xy)/max(1.,length(p-wave.xy));
		twinkle += 2.71*front.y;
	}
	float limb = max(length(p-pivot),.01);
	float a = abs(tail)*.5;
	vec2 mid = roll(-.5*tail)*(p-pivot);
	vec2 radial = mid/limb;
	vec2 tangent = vec2(-radial.y,radial.x)*(tail<0. ? -1. : 1.);
	float half_chord = limb*sin(a);
	float sag = limb*(1.-cos(a));
	float shine = smoothstep(.70,1.,flux);
	float margin = size*(3.74+shine*6.86)+.89;
	local = UV*vec2(margin+half_chord,margin+.5*sag)-vec2(0.,.5*sag);
	VERTEX = pivot+mid+radial*local.y+tangent*local.x;
	float level = (flux*.83+.69*bright)*twinkle*(paper ? .65 : 1.);
	level *= (1.-turn.w*.67)*smoothstep(.0,.211,turn.z);
	light = vec4(spectrum(COLOR.a),level);
	spikes = shine;
	shape = vec4(limb,half_chord,sag,size);
}

void fragment() {
	float l = shape.y;
	vec2 tip = vec2(l,-shape.z);
	float r = shape.w;
	// At rest the end caps coincide. Use an isotropic pixel footprint.
	// The L1 width of a rotating quad varies by 41% across an octant.
	float pixel = length(vec2(dFdx(local.y),dFdy(local.y)));
	float width = max(r,.774*pixel);
	vec2 v = local-tip;
	float rad = length(local+vec2(0.,shape.x))-shape.x;
	float arc_dist = abs(local.x)<l ? abs(rad) : length(vec2(abs(local.x),local.y)-tip);
	float ds = arc_dist / width;
	float dsq = dot(v,v)/(width*width);
	float head = exp2(-1.37*dsq)+.19*exp2(-.186*dsq);
	float point = head;
	if (l>.01) {
		float along = clamp(.5+.5*local.x/l,.0,1.);
		float trail = (.072+.527*along)*exp2(-1.61*ds*ds);
		point = mix(head,head*.57+trail,smoothstep(.0,1.9,l));
	}
	if (spikes>.001) {
		vec2 ab = abs(v)/width;
		point += spikes*(.16*exp2(-.059*dsq)+.31*exp2(-4.4*min(ab.x,ab.y)-.49*max(ab.x,ab.y)));
	}
	COLOR = vec4(light.rgb*point*light.w*r/width,1.);
}
