shader_type canvas_item;
render_mode unshaded, blend_add;
#include "res://shaders/astra/night_chart.gdshaderinc"
#include "res://shaders/astra/night_light.gdshaderinc"

// One quad per source. Only its bounding rectangle grows on a fast turn.
// Integrate the PSF along a circular arc in the fragment, never as steps.
varying vec2 local;
varying vec2 sheet;
varying vec4 shape;
varying vec4 light;
varying vec2 beams;

void vertex() {
	vec2 pivot = pole();
	vec2 centre = VERTEX - UV;
	float flux = COLOR.r;
	float bright = flux*flux;
	float phase = COLOR.b;
	float pulse = twinkle(turn.z,phase,fract(COLOR.g+.416*COLOR.a));
	float response = .0;
	float angle = theta();
	float tail = turn.y*(.69+.38*phase)*(paper && split ? .60 : 1.);
	vec2 p = pivot + roll(angle)*(centre-pivot);
	if (paper && wave.z>=0. && wave.z<1.24) {
		vec2 front = crest(p);
		p += 8.*front.x*(p-wave.xy)/max(1.,length(p-wave.xy));
		response = 2.71*front.y;
	}
	float limb = max(length(p-pivot),.01);
	float a = abs(tail)*.5;
	vec2 mid = roll(-.5*tail)*(p-pivot);
	vec2 radial = mid/limb;
	vec2 tangent = vec2(-radial.y,radial.x)*(tail<0. ? -1. : 1.);
	float half_chord = limb*sin(a);
	float sag = limb*(1.-cos(a));
	float shine = smoothstep(.60,.97,flux);
	float size = (.267+.279*COLOR.g+.222*flux+.502*bright*flux)*(.93+.108*pulse);
	float margin = size*(4.82+shine*12.1)+1.05;
	local = UV*vec2(margin+half_chord,margin+.5*sag)-vec2(0.,.5*sag);
	VERTEX = pivot+mid+radial*local.y+tangent*local.x;
	sheet = VERTEX;
	float level = (flux*.965+.28*bright)*(mix(1.,pulse,.72+.26*flux)+response);
	if (paper) {
		level *= .83-.36*smoothstep(1.,19.,half_chord);
	} else {
		level *= .14+.86*opening(p);
	}
	level *= (1.-turn.w*.67)*smoothstep(.0,.211,turn.z);
	light = vec4(spectrum(COLOR.a),level);
	beams = vec2(shine*(.4+.41*pulse),(.09+.18*phase)*(tail<0. ? -1. : 1.));
	shape = vec4(limb,half_chord,sag,size);
}

void fragment() {
	float l = shape.y;
	vec2 tip = vec2(l,-shape.z);
	float r = shape.w;
	// Isotropic pixel footprint. The L1 width of a rotating quad varies
	// by 41% across an octant. Broaden smoothly at subpixel diameters.
	float px = length(vec2(dFdx(local.y),dFdy(local.y)));
	float width = sqrt(r*r+.465*px*px);
	vec2 v = local-tip;
	vec2 pos = v/width;
	float dsq = dot(pos,pos);
	float core = exp2(-1.64*dsq);
	float point = core+.174*exp2(-.218*dsq);
	if (l>.01) {
		float rad = length(local+vec2(0.,shape.x))-shape.x;
		float dist = abs(local.x)<l ? abs(rad) : length(vec2(abs(local.x),local.y)-tip);
		float ds = dist / width;
		float along = clamp(.5+.5*local.x/l,.0,1.);
		float trail = (.072+.527*along)*exp2(-1.61*ds*ds);
		point = mix(point,point*.57+trail,smoothstep(.0,1.9,l));
	}
	if (beams.x>.001) {
		vec2 crosshair = pos+vec2(-pos.y,pos.x)*beams.y;
		point += beams.x*(.112*exp2(-.031*dsq)+.49*diffraction(crosshair));
	}
	vec3 rgb = mix(light.rgb,vec3(1.),.44*core)*point;
	// Shade only the part of a moving arc that actually crosses a word.
	if (paper) {
		if (point>.0008) rgb *= .018+.982*smoothstep(.0,7.,clearance(sheet,0.));
	} else {
		rgb *= .09+.91*smoothstep(41.,71.,sheet.y);
	}
	COLOR = vec4(rgb*light.w*r/width,1.);
}
