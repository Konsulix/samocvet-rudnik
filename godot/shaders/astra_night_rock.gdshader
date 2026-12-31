shader_type canvas_item;
render_mode unshaded;

// A convex chondrite and its spalls. In local rock coordinates each
// facet clips the orthographic ray to a half-space. The moving surface
// point and normal light the real faces as the fragment tumbles.
uniform vec4 facets[22];
uniform sampler2D plasma : filter_linear_mipmap, repeat_enable;
uniform float time_s = .0;
varying vec3 rx;
varying vec3 ry;
varying vec3 rz;

void vertex() {
	float chip = COLOR.r;
	float a = COLOR.g*6.28 + time_s*(5.72+chip*9.18);
	float b = -a*.657;
	float c = a*.392;
	float x = cos(a);
	float y = sin(a);
	float s = sin(b);
	float u = cos(b);
	float l = sin(c);
	float h = cos(c);
	mat3 m = mat3(vec3(h,l,0.),vec3(-l,h,0.),vec3(.0,.0,1.))
			* mat3(vec3(u,.0,-s),vec3(.0,1.,.0),vec3(s,0.,u))
			* mat3(vec3(1.,.0,.0),vec3(.0,x,y),vec3(.0,-y,x));
	rx = m[0];
	ry = m[1];
	rz = m[2];
}

void fragment() {
	vec2 q = (UV*2.-1.)*1.69;
	float glow = COLOR.b;
	float chip = COLOR.r;
	float d = dot(q,q);
	float alpha = .0;
	vec3 rgb = vec3(.0);
	if (d<2.8) {
		vec3 pos = rx*q.x+ry*q.y;
		float front = 5.;
		float back = -5.;
		vec3 plane = vec3(.0,.0,1.);
		float slope = .1;
		float reverse = .1;
		for (int i=0; i<22; ++i) {
			vec4 p = facets[i];
			float f = dot(p.xyz,rz);
			float k = p.w-dot(p.xyz,pos);
			if (f>=.0) {
				float z = k/max(f,.0002);
				if (z<front) {
					front = z;
					slope = f;
					plane = p.xyz;
				}
			} else {
				float z = k/min(f,-.0002);
				if (z>back) {
					back = z;
					reverse = -f;
				}
			}
		}
		float depth = min(slope,reverse)*(front-back);
		float aa = .026+.091*chip;
		if (depth>-aa) {
			float rock = smoothstep(-aa,aa,depth);
			float forward = smoothstep(-.86,1.,q.x);
			float rim = exp2(-7.3*abs(depth));
			vec3 hot = vec3(1.,.457,.093);
			vec3 white = vec3(1.,.921,.661);
			vec3 jet = mix(hot,white,forward*forward);
			if (rock>.0) {
				vec3 n = vec3(dot(rx,plane),dot(ry,plane),slope);
				vec3 p = pos+rz*front;
				vec3 a = abs(plane);
				vec3 w = a*a*a*a;
				w /= max(.001,w.x+w.y+w.z);
				vec3 tex = textureLod(plasma,p.yz*.208+.281,.78+chip*1.9).rgb*w.x
					+textureLod(plasma,p.zx*.218+.717,.78+chip*1.9).rgb*w.y
					+textureLod(plasma,p.xy*.195+.626,.78+chip*1.9).rgb*w.z;
				vec3 scale = textureLod(plasma,vec2(p.x-.84*p.z,p.y+.28*p.z)*.61,1.52+chip*1.7).rgb;
				float wind = max(.0,n.x*.84+n.z*.21-.163*n.y);
				float torn = smoothstep(.103,.57,tex.b+.106*scale.b);
				float fire = clamp(wind*.52+forward*.47+.627*tex.r-.42*tex.g-.31,.0,1.);
				float grade = smoothstep(.19,.62,fire);
				float skin = dot(n,vec3(-.44,-.64,.52))*.5+.5;
				float crag = (tex.r+.75*scale.r)*skin;
				rgb = vec3(.041,.016,.028)+vec3(.243,.15,.21)*crag;
				rgb += vec3(.53,.108,.023)*fire + vec3(.77,.234,.04)*grade*grade;
				rgb *= .64+.684*scale.g;
				rgb += hot*wind*wind*(.24+glow*.44);
				rgb += mix(vec3(1.,.238,.041),white,grade*.69)*torn*(.57+glow);
				rgb += jet*rim*.94;
			}
			alpha = rock;
		}
		// Incandescent pressure wave wraps the windward face. This is
		// asymmetric even when the rock is coming straight at the panel.
		if (chip<.4) {
			float gas = textureLod(plasma,vec2(q.x*.246+time_s*1.73,q.y*.431),1.31).r;
			float band = 1.139-q.x-.611*q.y*q.y+.13*(gas-.46);
			float span = 1.-smoothstep(.5,1.35,abs(q.y));
			float cap = exp2(-11.56*abs(band))*span;
			float haze = exp2(-3.9*abs(band))*(1.-smoothstep(.73,1.383,abs(q.y)));
			float rim = exp2(-36.*abs(band+.115))*span*gas;
			rgb = mix(vec3(1.24,.47,.137),rgb,alpha);
			rgb += vec3(1.,.729,.437)*(cap+rim);
			alpha = max(alpha,min(1.,cap+.82*haze+rim));
			alpha *= 1.-smoothstep(1.95,2.77,d);
		}
	}
	COLOR = vec4(rgb,alpha*COLOR.a);
}
