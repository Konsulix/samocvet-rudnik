shader_type canvas_item;
render_mode unshaded;

// Texcoords pack a small material id on each quad. Only the fine
// stone dust and the edge of a flame evaluate turbulence.
float hash(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.0919,.1137));
	v += dot(v,v.zyx+31.71);
	return fract((v.x+v.z)*v.y);
}

float swirl(vec2 p) {
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	vec2 a = floor(p);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),
		mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.)),f.x),f.y);
}

vec4 fleck(float kind, vec2 q, vec4 data) {
	float rad = dot(q,q);
	if (rad>1.) return vec4(0.);
	float age = data.r;
	float k = data.g;
	float power = data.b;
	float a = data.a;
	float r = sqrt(max(0.,rad));
	if (kind<.5) {
		float core = 1.-smoothstep(.085,.56,r);
		vec3 hue = mix(vec3(1.,.303,.032),vec3(1.24,.879,.479),core*power);
		return vec4(hue,a*(core+.54*(1.-r)));
	}
	if (kind<1.5) {
		float m = 1.-r;
		vec3 hue = mix(vec3(.497,.741,1.),vec3(1.,.487,.11),smoothstep(.27,.53,power));
		return vec4(hue+m*m*vec3(.21,.17,.13),a*m*m);
	}
	if (kind<3.5) {
		float n = hash(floor(q*13.+k*19.));
		float edge = max(abs(q.y+.21*q.x),abs(q.x+.26*q.y));
		edge = max(edge,.84*abs(q.x-q.y))-.098*n;
		float face = q.x*.62+q.y*1.35+.53*(k-.5);
		float shine = .36+.34*sin(age*12.+k*TAU)+.27*n;
		float side = .33+(.39+.28*shine)*(1.-smoothstep(-.19,.02,face));
		float lip = smoothstep(.47,.67,edge)*(1.-smoothstep(-.38,.67,face));
		float lit = side*(.49+.71*shine)+lip*(.37+.53*n);
		vec3 rock = vec3(.51,.369,.275)*lit;
		vec3 brass = vec3(.85,.52,.163)*lit+vec3(.39,.296,.26)*smoothstep(.71,1.,lit);
		return vec4(kind<2.5?rock:brass,a*(1.-smoothstep(.59,.79,edge)));
	}
	if (kind<4.5) {
		float f = swirl(q*3.9+vec2(age,k)*9.1);
		float mist = smoothstep(0.,.61,1.-r+.24*(f-.5));
		return vec4(vec3(.65,.504,.349)*(.64+.55*f),a*mist*(.43+.58*f));
	}
	if (kind<5.5) {
		float glint = 1.-smoothstep(.12,.53,length(q+vec2(.23,.41)));
		float base = smoothstep(.14,.83,q.y);
		float rim = smoothstep(.54,.91,r);
		vec3 water = vec3(.179,.182,.183)+vec3(.48,.52,.61)*rim;
		water += vec3(.786,.848,.947)*glint+vec3(.58,.387,.197)*base;
		return vec4(water,a*(1.-smoothstep(.75,1.,r)));
	}
	if (kind<6.5) {
		float band = 1.-smoothstep(.034,.256,abs(r-.73));
		return vec4(vec3(.995,.839,.578),band*a*.86);
	}
	float v = .5+.5*q.y;
	float noise = swirl(q*2.37+vec2(sin(age*TAU)+12.*k,cos(age*TAU)));
	float along = q.x*(1.71-v)+.37*(noise-.51)+.38*(1.-v)*sin(age*TAU+q.y*6.1+3.*k);
	float tongue = 1.-smoothstep(.0,.63+v*.154,abs(along)+.28*rad);
	tongue *= smoothstep(.013,.41,v+.117*noise)*(1.-smoothstep(.732,.94,v));
	return vec4(mix(vec3(1.,.25,.04),vec3(1.,.853,.31),v),tongue*a*(.72+noise));
}

void fragment() {
	COLOR = fleck(floor(UV.x),vec2(fract(UV.x),UV.y)*2.-1.,COLOR);
}
