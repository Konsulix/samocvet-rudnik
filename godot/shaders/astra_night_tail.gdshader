shader_type canvas_item;
render_mode unshaded, blend_add;

// A ribbon of samples from the rock's earlier positions. The local
// transverse coordinate follows the turn rather than pointing at the head.
uniform vec4 spine[48];
uniform sampler2D plasma : filter_linear_mipmap, repeat_enable;
uniform vec4 clock = vec4(.0);

void vertex() {
	int i = clamp(int(round(UV.x*47.)),0,47);
	vec4 pose = spine[i];
	VERTEX = pose.xy + pose.zw*UV.y;
}

void fragment() {
	float t = clock.x;
	float u = clock.y+UV.x*clock.z;
	float y = UV.y;
	float head = 1.-u;
	float span = smoothstep(.0,.11,t);
	float glow = clock.w;
	vec2 flow = vec2(.738*u-.804*t,y*.359+.129*t);
	vec3 gas = texture(plasma,flow).rgb;
	vec3 mist = texture(plasma,vec2(.45-.48*t+.63*u,.2+y*.64+.075*t)).rgb;
	float crosswind = (gas.r-.5)*.49+(mist.g-.49)*.58;
	float v = y + crosswind*(.19+u);
	vec3 shreds = texture(plasma,vec2(1.47*u-t*2.35,v*1.29+.14*t)).rgb;
	float irregular = .42*gas.r+.31*mist.g+.27*shreds.g;
	float wake = 1.-smoothstep(.72,1.,abs(y));
	wake *= (1.-smoothstep(.55,1.,u))*(1.-smoothstep(.88,1.,UV.x));
	wake *= smoothstep(.0,.037+.158*abs(y),UV.x);
	// The cold ion stream survives after the yellow vapour has burnt out.
	float d = abs(v);
	float stream = exp2(-9.43*v*v)*(.061+.319*irregular);
	float edge = .27+.23*u+.061*sin(15.*u-4.1*t);
	float wing = abs(d-edge);
	float neon = exp2(-46.*wing)*(.5+shreds.b+gas.g);
	float knot = exp2(-32.*abs(d-edge*.61-.11*crosswind))*mist.r;
	vec3 rgb = mix(vec3(.137,.458,1.),vec3(.298,.185,.796),u)*(stream+neon*.49+.58*knot);
	// Unequal flame lengths on the two lips. Chopped hot filaments stay
	// slightly behind the advancing shock, fine dust drifts off the edges.
	float hot = head*head;
	float fuzz = (shreds.g-.5)*(.131+.21*u);
	float width = max(.035,.163*hot+.055+.102*irregular+fuzz);
	float dist = d/width;
	float cut = 1.-smoothstep(.12,1.53,dist);
	float raw = clamp(1.46*irregular-.30*u,0.,1.4);
	float ember = smoothstep(.18,.61,raw)*cut + .29*exp2(-2.44*dist);
	float vein = exp2(-66.*abs(d-width*(.73+.16*mist.r)));
	float ray = exp2(-59.*abs(v-.103*crosswind));
	float flare = hot*ember;
	float thread = (vein*.78+ray*1.03)*raw*(1.-smoothstep(.12,.93,u));
	rgb += mix(vec3(1.,.162,.014),vec3(1.,.454,.089),hot)*flare*(.921+1.02*raw);
	rgb += vec3(1.,.694,.241)*(thread+.72*hot*cut*shreds.b);
	rgb += vec3(.79,.82,.648)*hot*hot*exp2(-16.*d)*.52;
	COLOR = vec4(rgb*wake*glow*span,1.);
}
