shader_type canvas_item;
render_mode unshaded, blend_add;

// Local rectangles only, from the same material for tiny stellar flares,
// the connecting threads, and high altitude meteors in the studio.
uniform float phase = .0;
uniform vec3 map_x = vec3(1.,.0,.0);
uniform vec3 map_y = vec3(.0,1.,.0);
uniform int words = 0;
uniform vec4 ink[16];
varying vec2 sheet;
const vec3 BLUE = vec3(.34,.693,1.);
const vec3 HONEY = vec3(1.,.616,.203);

void vertex() {
	vec3 pos = vec3((MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy,1.);
	sheet = vec2(dot(pos,map_x),dot(pos,map_y));
}

void fragment() {
	vec2 p = UV*2.-1.;
	float k = COLOR.a;
	float mode = COLOR.r;
	float hue = COLOR.g;
	float age = COLOR.b;
	vec3 tint = mix(BLUE,HONEY,hue);
	float d = length(p);
	vec3 rgb = vec3(0.);
	if (mode<.1) {
		// Fraunhofer wings plus a minute white centre and a tinted halo.
		vec2 q = abs(p);
		float core = exp2(-222.*d*d);
		float wing = exp2(-4.3*max(q.x,q.y)-56.*min(q.x,q.y));
		float spike = exp2(-10.*d-44.*abs(q.x-q.y));
		float drop = exp2(-7.3*d);
		float veil = .47*exp2(-28.*d*d);
		rgb = tint*(.63*drop+veil+.8*wing+.47*spike)+vec3(1.)*core;
		rgb *= 1.-smoothstep(.77,1.,d);
	} else if (mode<.3) {
		float along = UV.x;
		float y = abs(p.y);
		float arc = exp2(-57.*y*y)+.21*exp2(-5.*y*y);
		float pulse = exp2(-14.*abs(along-age));
		float dust = .57+.23*sin(along*6.28+.47-phase*2.)+.061*sin(31.*along+phase*3.1);
		rgb = (mix(BLUE,vec3(1.,.864,.612),along)*dust+.81*tint*pulse)*arc;
		// Lower just the thread behind the measured ink of a word.
		// A line through the digits must not read like a crossed-out price.
		float margin = 6.;
		for (int i=0; i<words; ++i) {
			vec2 edge = abs(sheet-ink[i].xy)-ink[i].zw;
			margin = min(margin,max(edge.x,edge.y));
		}
		rgb *= .18+.82*smoothstep(-1.3,4.,margin);
	} else if (mode<.5) {
		// A tapered ion train. The head is a bright needle with only
		// a tiny point spread. The shot dies before reaching the horizon.
		float s = UV.x;
		float y = abs(p.y);
		float w = .032+.084*s;
		float a = smoothstep(.0,.98,s)*(1.-smoothstep(.93,.985,s));
		float head = exp2(-3120.*(s-.931)*(s-.931)-65.*y*y);
		float streak = exp2(-y*y/(w*w));
		vec3 tail = mix(vec3(.303,.526,1.),tint,s);
		rgb = a*(tail*(.282*exp2(-7.*y)+streak)+vec3(.6)*streak*s*s) + head*.68;
	} else if (mode<.7) {
		float ray = exp2(-15.*abs(p.y)-5.*abs(p.x));
		rgb = mix(tint,vec3(1.),.4)*ray*1.76*(1.-smoothstep(.62,1.,abs(p.x)));
	} else if (mode<.9) {
		// A very thin chromatic edge around the lens and the impact.
		float err = abs(d-.84);
		float line = exp2(-181.*err)+.11*exp2(-19.*err);
		rgb = mix(tint,vec3(.57,.74,1.),p.x*.5+.5)*line*(.44+.56*abs(p.x));
	} else {
		rgb = tint*(1.-smoothstep(.0,1.,d))*exp2(-5.4*d*d);
	}
	COLOR = vec4(rgb*k,1.);
}
