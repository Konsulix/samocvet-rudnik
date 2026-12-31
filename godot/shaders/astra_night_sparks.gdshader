shader_type canvas_item;
render_mode unshaded, blend_add;

// One batch of sparks. Origins and exit velocities are fixed at release.
// Resolve drag and gravity analytically, including a short shutter time.
uniform vec4 ejection[224];
uniform float time_s = .0;
varying vec2 trail;
varying float energy;
varying float colour;

void vertex() {
	int i = clamp(int(floor(UV.x*.5)),0,223);
	vec2 q = vec2((UV.x-float(i)*2.)*2.-1.,UV.y);
	float t = time_s-4.*COLOR.r;
	float life = t/max(COLOR.g,.031);
	float size = COLOR.b;
	colour = COLOR.a;
	energy = .0;
	trail = q;
	if (life>=.0 && life<1.) {
		vec4 birth = ejection[i];
		float drag = 3.14-1.6*size;
		float speed = exp(-t*drag);
		vec2 gravity = vec2(.0,138.+size*101.);
		vec2 vel = speed*birth.zw + gravity*t;
		vec2 p = birth.xy + birth.zw*((1.-speed)/drag) + .5*gravity*t*t;
		float change = length(vel);
		vec2 axis = vel/max(change,.001);
		vec2 side = vec2(-axis.y,axis.x);
		float w = (1.39+2.139*size)*(1.-.33*life);
		float length_px = w+change*(.013+.016*size);
		VERTEX = p + (q.x*length_px-length_px+w)*axis + q.y*w*side;
		energy = (.78+size*.87)*(1.-smoothstep(.23,1.,life));
	} else {
		VERTEX = vec2(.0);
	}
}

void fragment() {
	vec2 p = trail;
	float ray = exp2(-4.3*p.x*p.x-29.*p.y*p.y);
	float dust = exp2(-3.2*p.x*p.x-5.3*p.y*p.y);
	vec3 rgb = mix(vec3(1.,.352,.068),vec3(1.,.853,.469),colour);
	if (colour>.903) rgb = vec3(.438,.731,1.);
	COLOR = vec4(energy*(rgb*(ray+.33*dust)+vec3(.39)*ray),1.);
}
