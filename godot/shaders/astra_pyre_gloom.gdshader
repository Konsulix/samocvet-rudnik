shader_type canvas_item;
render_mode unshaded;
uniform vec4 frame;
uniform float amount;
varying vec2 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec2 q = (p-frame.xy*.5)/vec2(frame.x,frame.y);
	float away = 1.-smoothstep(.489,.944,length(q*vec2(.9,1.05)));
	float label = exp(-pow(abs(p.y-40.)*.018,2.));
	float stats = smoothstep(frame.z-26.,frame.z+43.,p.y);
	float centre = exp(-dot(q,q)*4.);
	COLOR = vec4(.008,.003,.011,amount*away*(.46+.33*label+.14*stats+.14*centre));
}
