shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/astra/pyre_heat.gdshaderinc"
uniform vec4 brush;
uniform float rim;
uniform vec4 smoke;
uniform vec4 light;
varying vec2 p;
varying vec3 kind;

void vertex() {
	p = VERTEX;
	kind = COLOR.rgb;
}

void fragment() {
	float t = rhythm.x;
	vec3 fire = vec3(0.);
	float dim = 0.;
	if (kind.r>.5) {
		vec2 v = (p-smoke.xy)/max(.01,smoke.z);
		float h = clamp(-v.y/161.,.0,1.);
		float fade = smoke.w*(1.-smoothstep(.51,1.,h))*smoothstep(-15.,12.,-v.y);
		float x = v.x-13.*h*sin(t*2.7+h*4.)-6.*sin(t*3.1-h*8.);
		if (abs(x)>(26.+37.*h) || fade<.001) discard;
		vec3 flow = vec3(.018*x,.011*v.y+t*.87,t*.096);
		vec4 eddy = texture(coals,flow);
		float thread = x+(eddy.r-.5)*(39.+56.*h);
		float n = texture(coals,flow*2.33+.414*eddy.g).r;
		float density = smoothstep(.27,.75,n+.27*eddy.g);
		float plume = peak(thread/(3.8+22.*h))*density;
		plume += .34*peak((thread-16.*(n-.5))/(11.+23.*h))*eddy.g;
		float wrap = 1.-smoothstep(.58,1.,abs(x)/(26.+37.*h));
		float alpha = clamp(plume*wrap*fade,.0,1.);
		fire = mix(vec3(.32,.147,.094),vec3(.33,.31,.34),smoothstep(.04,.44,h))*alpha*.69;
		dim = .27*alpha;
	} else if (kind.g>.5) {
		vec2 q = (p-light.xy)/(light.z*104.);
		float radius = dot(q,q);
		float scatter = peak(radius*1.74);
		fire = vec3(1.,.284,.033)*scatter*light.w;
	} else {
		// A lick from the stroked feathers, pushed upwards by the hot air.
		// The vanes outlive the flame by several seconds.
		vec2 v = p-brush.xy;
		float h = clamp(-v.y/61.,.0,1.);
		float foot = 1.-smoothstep(.0,22.,v.y);
		float age = brush.z;
		float ready = .91+.09*smoothstep(.0,.12,age);
		vec3 flow = vec3(v.x*.039,.023*v.y+t*2.37,.21*t);
		vec4 smokelet = texture(coals,flow);
		float n = texture(coals,2.1*flow+.39*smokelet.g).g;
		float shape = abs(v.x+11.*h*sin(7.*h+6.*t)+21.*(smokelet.r-.5));
		float feed = (1.-.51*h)*ready*brush.w;
		float curl = (smokelet.g*.87+.57*n)*feed-.034*shape-.14*h;
		float flame = smoothstep(.07,.53,curl);
		float spread = peak(v.x*.059)*peak(v.y*.05)*brush.w;
		vec3 flare = mix(vec3(1.,.105,.007),vec3(1.,.78,.23),smoothstep(.12,.75,curl));
		fire = (flare*(flame+.04*spread)+vec3(.56,.071,.005)*spread)*foot;
		fire *= (1.-smoothstep(.78,1.,h))*(1.-smoothstep(27.,37.,abs(v.x)));
		float cover = smoothstep(13.,31.,p.y-rim);
		fire *= 1.-.48*cover;
		dim = flame*.31*foot*(1.-cover);
	}
	COLOR = vec4(fire,dim);
}
