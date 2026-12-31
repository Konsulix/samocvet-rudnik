shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/astra/pyre_heat.gdshaderinc"

uniform mat3 to_scan;
uniform vec4 orbit = vec4(.17,.04,-.29,.12);
uniform vec3 fault;
uniform vec3 mineral;
uniform vec3 grain_offset;
varying vec3 site;
varying vec3 flaw;
varying vec3 axis;
varying vec3 sight;

void vertex() {
	site = to_scan*VERTEX;
	flaw = VERTEX-fault;
	axis = to_scan*NORMAL;
	sight = to_scan*(transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.));
}

void fragment() {
	vec3 n = unit(NORMAL);
	if (dot(n,VIEW)<0.) n = -n;
	vec3 look = unit(sight);
	float side = look.x<0. ? -1. : 1.;
	float depth = orbit.x-side*site.x;
	vec2 mouth = site.yz+look.yz*max(depth,0.)/max(.22,abs(look.x));
	float socket = min(length(mouth-orbit.yz),length(site.yz-orbit.yz))/max(.01,orbit.w);
	float side_on = smoothstep(.16,.71,abs(look.x));
	float cavity = 1.-smoothstep(.62,1.24,socket);
	cavity *= max(smoothstep(-.02,.08,depth),1.-smoothstep(-.1,.52,side*axis.x))*(.32+.68*side_on);
	float lip = peak((socket-.98)*5.)*side_on;
	float ao = COLOR.r;
	float ridge = COLOR.g;
	float seat = COLOR.b;
	vec3 p = site+grain_offset;
	vec4 cells = texture(coals,p*.83);
	vec4 fine = texture(coals,p*3.86);
	vec4 grain = texture(coals,p*10.1);
	float dust = .53*fine.r+.47*grain.r;
	float wave = .5+.5*sin(rhythm.x*1.57+site.z*6.8+3.1*cells.g+1.86*site.y);
	// Each scan burns from the bill to the nape, the return runs back
	// along the same fissures. Keep the final glitter inside the cracks.
	float station = clamp(.5-.602*site.z+.23*(cells.r-.5),.07,.93);
	float front = 1.4*heat.x-station-.2;
	float burnt = smoothstep(-.126,.094,front);
	float blaze = peak(front*7.4)*smoothstep(0.,.09,heat.x)*(1.-smoothstep(.89,1.,heat.x));
	float hot = .32+.41*rhythm.z+.24*wave+.68*heat.y+.46*rhythm.w;
	float cleft = cells.b + .064*(fine.g-.5) + .043*(grain.r-.5);
	float vein = 1.-smoothstep(.014,.059+.007*wave,cleft);
	float branch = 1.-smoothstep(.047,.100,fine.b+.06*(grain.r-.5));
	float links = (1.-smoothstep(.015,.083,cells.a))*smoothstep(.43,.64,fine.g);
	float split = abs(flaw.x+sign(fault.x)*(-.49*flaw.z+.21*flaw.y)+.076*(cells.r-.5)+.028*(fine.g-.5));
	float crack = max(vein,.87*links);
	crack = max(crack,(1.-smoothstep(.0,.009,split))*smoothstep(.028,.22,seat));
	float pore = smoothstep(.639,.77,grain.r+.067*grain.g);
	float facing = max(dot(n,VIEW),0.);
	float edge = (1.-facing)*(1.-facing);
	vec3 light = vec3(.23,.215,.265)+vec3(.70,.60,.46)*max(0.,dot(n,vec3(-.44,.78,.42)));
	float occlusion = (.13+.87*ao)*(.38+.76*ridge)*(.79+.49*dust);
	vec3 ivory = mix(vec3(.23,.075,.028),vec3(.59,.401,.244),smoothstep(.15,.83,ao+.59*ridge-.38*cells.g));
	ivory *= (1.-.39*COLOR.a-.21*pore)*(1.-.48*crack);
	ivory = mix(ivory,mineral,.67*smoothstep(.04,.44,seat));
	ivory *= mix(.39,1.,smoothstep(-.41,.03,site.z));
	vec3 n2 = unit(n+vec3(fine.r-.5,fine.g-.5,grain.r-.5)*.51);
	vec3 ash = mix(vec3(.009,.005,.009),vec3(.055,.044,.043),smoothstep(.15,.83,dust+.31*ridge-.27*cells.g));
	ash *= (1.-.74*crack)*(1.-.57*pore)*(.65+.43*fine.g);
	float sheen = max(dot(n2,vec3(-.49,.57,.657)),0.);
	vec3 pigment = mix(ivory,ash,burnt)*light*occlusion;
	pigment += vec3(.26,.187,.134)*pow(sheen,14.)*ao*(.74+.4*ridge);
	pigment *= 1.-.91*cavity;
	float burial = (.18+.82*(1.-ao))*(.4+.6*(1.-smoothstep(.1,.71,site.z)));
	float smoulder = (.164+.349*burnt)*crack*(.10+.90*smoothstep(.24,.62,cells.g+.14*wave));
	smoulder += branch*(.052+.26*burnt)*smoothstep(.48,.84,grain.g);
	smoulder += .20*burial+.12*seat+.079*lip+.082*edge+.06*pore;
	smoulder *= .44+.53*hot;
	float pocket = (.1+.22*burnt)*(.61+grain.g*.51)*smoothstep(.24,.93,cells.r+.11*wave);
	float warmth = smoulder+(pocket+.033)*cavity+.44*blaze+.21*heat.y;
	warmth *= 1.-.40*cavity*peak(socket*2.3)*(1.-burnt);
	float back = max(0.,dot(n,vec3(.59,-.76,-.22)));
	pigment += vec3(.21,.036,.004)*hot*(back*back+.62*edge)*(.34+.22*burnt+.68*rhythm.w);
	pigment += firelight(warmth)*(.40+.29*burnt+.37*blaze+.06*cavity);
	pigment += vec3(1.6,.36,.039)*edge*(rhythm.w*.28+blaze*.67+burnt*.031);
	// Before ignition a thinner layer of bone transmits the slow wave
	// underneath. It reaches the tip of the bill along the same cracks.
	if (burnt<.999) {
		float thread = smoothstep(.47,.87,.64*wave+.34*rhythm.z+.13*cells.r);
		float opening = max(crack,.61*branch)*(.32+.68*fine.g);
		float panel = (.31+.47*thread)*opening+.16*lip+.28*burial;
		float glow = max(.0,panel+.17*edge+.09*thread);
		pigment += firelight(glow)*(.12+.26*thread)*(1.-burnt);
		pigment += vec3(.52,.086,.004)*edge*(.51+.7*wave)*hot*(1.-burnt);
	}
	ALBEDO = pigment;
}
