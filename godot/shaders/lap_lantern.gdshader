shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// A tongue of fire inside the turned glass chimney. The tip follows the
// draught, leaving the foot of the flame seated on the wick.
uniform float age;
uniform vec3 origin;
varying float height;

void vertex() {
	height = clamp((VERTEX.y-origin.y+.06)/.162,0.,1.);
	float bend = height*height;
	VERTEX.x += bend*(.011*sin(9.*age)+.007*sin(15.*age)-.009);
	VERTEX.y += bend*(.010*sin(7.7*age)+.005*sin(18.5*age));
}

void fragment() {
	float rim = abs(dot(NORMAL,VIEW));
	float core = smoothstep(.16,.88,rim) * smoothstep(.02,.4,height);
	float tip = smoothstep(.68,1.,height);
	vec3 orange = mix(vec3(1.,.19,.018),vec3(1.,.74,.22),core);
	ALBEDO = orange*(1.+3.*core)*(1.-.44*tip);
}
