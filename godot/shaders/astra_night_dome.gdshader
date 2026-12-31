shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/night_chart.gdshaderinc"

// The old map now only supplies grain and the dark rift under the gas.
// Deep Star Maps 2020, NASA SVS, E. Wright, Gaia DR2.
uniform sampler2D galactic : filter_linear_mipmap, repeat_disable;
uniform sampler2D lagoon : filter_linear_mipmap, repeat_enable;
uniform sampler2D grains : filter_linear_mipmap, repeat_enable;
uniform vec3 haze = vec3(.32,.23,.55);
uniform vec4 arm = vec4(71.,349.,290.,90.);
uniform vec4 flow = vec4(.3,.4,35.,1.);
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

vec3 disk(vec2 p) {
	vec2 hub = pole();
	vec2 q = roll(-theta()) * (p-hub) + hub;
	vec2 axis = arm.zw-arm.xy;
	float span = max(1.,length(axis));
	vec2 dir = axis/span;
	vec2 along = q-arm.xy;
	vec2 lane = vec2(dot(along,dir),dot(along,vec2(-dir.y,dir.x)));
	lane.y -= flow.z*sin(PI*clamp(lane.x/span,-.5,1.5));
	lane.y /= flow.w;
	if (split) {
		lane = paper ? roll(.276)*(q-vec2(.331*frame.x,frame.z+94.))*1.41
		             : roll(.61)*(q-vec2(.735*frame.x,.253*frame.z))*1.19;
	}

	// Broad eddies move the rift, narrow filaments pass over it. Excitation
	// travels along the banks, independent of both motions and of the hand.
	float t = turn.z;
	float blur = abs(turn.y)*4.;
	vec2 u = lane/vec2(407.,318.) + flow.xy;
	vec3 drift = textureLod(lagoon,u*.68+vec2(.0041,-.0029)*t,4.7).rgb;
	vec2 bend = (drift.rb-.5)*vec2(.088,.068);
	vec3 far = texture(lagoon,u+bend+vec2(-.0061,.0019)*t,blur).rgb;
	vec3 near = texture(lagoon,u*.71-bend*1.41+vec2(.43,.11)+vec2(.0036,-.0048)*t,blur).rgb;
	vec2 uv = (lane + bend*vec2(438.,349.))/vec2(1130.,436.)+.5;
	vec3 dust = texture(galactic,uv,blur+.28).rgb;
	vec3 grit = texture(grains,q/431.+flow.yx,blur+.42).rgb;
	float wavefront = sin(.016*lane.x+.87*drift.b+.39*t+TAU*flow.y);
	float fire = .68+.26*wavefront+.37*drift.g;
	float y = lane.y + 35.*(drift.b-.5);
	float band = exp2(-.00017*y*y);
	float halo = exp2(-.000042*y*y);
	float knot = exp2(-.000096*(lane.x-span)*(lane.x-span));
	float slit = .22+.78*smoothstep(.04,.48,dust.r+dust.g+.38*dust.b);
	vec3 blue = mix(vec3(.089,.302,.77),vec3(.038,.636,.81),flow.y);
	vec3 plume = mix(vec3(.397,.149,.71),haze,.51);
	vec3 pearl = mix(vec3(1.,.51,.262),vec3(.922,.329,.692),flow.x);
	vec3 shade = mix(blue,plume,smoothstep(-.28,.96,near.g+.46*wavefront));
	vec3 sky = shade*(.192*dust.r+.14*dust.b+.063*halo);
	sky += (.19*plume+.11*blue)*far.g*far.g*(.26+.74*halo);
	sky += pearl*(.453*dust.g+.093*dust.b)*(.67+.53*near.g)*fire;
	sky += (.31*blue+.225*plume)*far.r*far.r*(.28+band+.41*knot)*slit*fire;
	// Dense foreground strands absorb the distant light. A different
	// colour catches along the lit edge of each of those same strands.
	sky *= 1.-.6*near.b*near.b;
	vec3 rim = mix(pearl,blue,smoothstep(-91.,111.,lane.x));
	sky += rim*(.378*near.r*near.r+.077*near.g)*(.29+.89*band)*(.81-.29*wavefront);
	sky += plume*(.11+.34*halo)*near.g*near.g*max(.0,.86-.76*far.b);
	// A second, much wider veil crosses the outer sky. As the main arm
	// rolls out of the lining this one still lights the space below the rim.
	float edge = smoothstep(145.,269.,length(q-hub));
	if (edge>.001) {
		vec2 curtain = (q-hub)/vec2(317.,229.) + flow.yx + bend*.82;
		vec3 wisp = textureLod(lagoon,curtain+vec2(-.0082,.0054)*t,.91+blur).rgb;
		float tide = .5+.5*sin(.51*t+.021*q.x-.014*q.y+4.4*wisp.g);
		vec3 tint = mix(.74*blue+.26*plume,.44*pearl+.56*plume,tide);
		float filament = .061+.253*wisp.r*wisp.r+.098*wisp.g;
		sky += tint*filament*edge*(1.-.63*band)*(.49+.69*near.b);
	}
	// Only the distant, unresolved dust uses the old pin plate. Layers of
	// gas reveal different grains and a long exposure melts them together.
	sky += grit*(.094+.52*halo*slit)*(.46+.74*far.r+.29*wavefront);
	return sky/(1.+.87*max(vec3(.0),sky-.227));
}

void fragment() {
	vec2 p = sheet;
	vec2 q = p;
	vec2 ring = vec2(0.);
	if (paper && wave.z>=0. && wave.z<1.24) {
		ring = crest(p);
		q -= 8.*ring.x*(p-wave.xy)/max(1.,length(p-wave.xy));
	}
	vec2 centre = vec2(.5*frame.x,.55*frame.z);
	vec2 d = (p-centre)/vec2(164.,201.);
	float lens = exp2(-1.91*dot(d,d));
	float shadow = 1.-smoothstep(5.,64.,min(p.x,frame.x-p.x));
	vec3 galaxy = disk(q);
	vec3 color;
	if (paper) {
		// Dark enamel, a brighter inner bevel, a narrow cast shadow
		// immediately under the divider. The lettering sits above it.
		float y = p.y-frame.z;
		float bottom = frame.y-p.y;
		float occlusion = 1.-.55*exp2(-.19*max(0.,y))-.22*exp2(-.070*max(0.,bottom));
		float row = exp2(-.00169*(y-34.)*(y-34.));
		vec3 ground = mix(vec3(.038,.063,.133),vec3(.014,.025,.048),smoothstep(0.,172.,y));
		ground += vec3(.044,.067,.088)*exp2(-.016*abs(y-9.));
		float open = smoothstep(-5.,20.,clearance(p,7.));
		color = ground + galaxy*(.21+.748*open)*(1.-.16*row);
		color *= occlusion*(1.-.28*shadow)*(1.-.14*row);
		color += vec3(.011,.014,.026)*cos(.027*p.x+.018*y);
		if (wave.z>=0. && wave.z<1.58) {
			float r = length(p-wave.xy);
			float k = exp2(-.013*r - 3.64*wave.z);
			color += ring.y*(vec3(.109,.201,.317)+galaxy*.41);
			color += vec3(.49,.217,.087)*k;
		}
	} else {
		color = vec3(.006,.011,.036) + lens*(vec3(.012,.029,.057)+.036*haze);
		color += galaxy*(.261+.715*opening(p));
		color *= 1.-.21*shadow;
	}
	color *= 1.-turn.w*.47;
	// A moving pool of light brightens the surface on which the type
	// and button silhouettes will be cast. It is below all of them.
	if (sun.w>.0001) {
		vec2 rel = p-sun.xy;
		float lamp = sun.w/(1.+dot(rel,rel)*(paper ? .000071 : .000168));
		vec3 lit = (vec3(.418,.189,.081)+vec3(.068,.091,.171)*min(1.,lamp))*lamp;
		color += lit/(1.+lit*(paper ? 1.84 : 1.12));
		if (paper) color = color/(1.+max(vec3(.0),color-.35)*1.12);
	}
	COLOR = vec4(max(vec3(.0),color),smoothstep(.0,.211,turn.z));
}
