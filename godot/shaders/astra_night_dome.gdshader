shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/night_chart.gdshaderinc"

// Light of the Galactic disk from Deep Star Maps 2020 (NASA SVS,
// E. Wright, Gaia DR2). The three bands are flux, bulge and resolved dust.
uniform sampler2D galactic : filter_linear_mipmap, repeat_disable;
uniform vec3 haze = vec3(.32,.23,.55);
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

vec3 disk(vec2 p) {
	vec2 hub = pole();
	vec2 q = roll(-theta()) * (p-hub) + hub;
	vec2 core = vec2(.173*frame.x,frame.z*.824);
	float angle = -1.047;
	vec2 extent = vec2(1088.,544.);
	if (split && !paper) {
		core = vec2(.735*frame.x,.253*frame.z);
		angle = -.61;
		extent = vec2(916.,458.);
	}
	if (split && paper) {
		core = vec2(.331*frame.x,frame.z+94.);
		angle = -.276;
		extent = vec2(726.,363.);
	}
	vec2 uv = roll(-angle)*(q-core)/extent+.5;
	vec3 f = texture(galactic,uv,abs(turn.y)*2.8).rgb;
	vec3 arm = mix(vec3(.109,.199,.362),vec3(.211,.163,.362),smoothstep(.41,.69,uv.x));
	arm += haze*.039;
	vec3 bulge = mix(vec3(.399,.182,.148),vec3(.573,.390,.217),f.g);
	vec3 sky = f.r*arm+f.g*bulge;
	sky += mix(vec3(.151,.231,.336),vec3(.371,.236,.181),f.g)*f.b;
	return sky;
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
		color = ground + galaxy*(split ? .56 : .62)*(1.-.53*row);
		color *= occlusion*(1.-.28*shadow)*(1.-.14*row);
		color += vec3(.011,.014,.026)*cos(.027*p.x+.018*y);
		if (wave.z>=0. && wave.z<1.58) {
			float r = length(p-wave.xy);
			float k = exp2(-.013*r - 3.64*wave.z);
			color += ring.y*(vec3(.109,.201,.317)+galaxy*.41);
			color += vec3(.49,.217,.087)*k;
		}
	} else {
		color = vec3(.008,.015,.047) + lens*(vec3(.019,.046,.078)+.068*haze);
		color += galaxy*(.816-.577*lens);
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
