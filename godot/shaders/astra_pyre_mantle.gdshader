shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/astra/pyre_heat.gdshaderinc"
#include "res://shaders/astra/skull_vane.gdshaderinc"

varying float caught;
varying float pulse;
varying float sprout;
varying vec3 plume;

void vertex() {
	vec3 pin = CUSTOM0.xyz;
	vec3 shaft = VERTEX-pin;
	float width = CUSTOM0.w;
	float phase = COLOR.r;
	float t = clamp(UV.y,0.,1.);
	float place = clamp(.108-.91*pin.z+.12*abs(pin.x)+.20*phase,.06,.94);
	float alive = .5+.5*sin(1.58*rhythm.x+6.9*pin.z+3.2*phase+2.9*pin.y);
	float age = rhythm.y-.08-.97*place;
	caught = smoothstep(.0,.64,age)*(1.-step(.0001,heat.z));
	pulse = alive;
	float growing = smoothstep(.0,.56,heat.z*1.25-(1.-place)*.54-.09*phase);
	sprout = (1.-growing)*step(.0001,heat.z);
	float fold = smoothstep(.0,.88,caught);
	// A feather coils around its own root. The shaft remains attached
	// much longer than either web. Growth is a separate, softer motion.
	float curl = (1.21*fold+.72*sprout)*t;
	vec3 along = unit(shaft);
	vec3 b = unit(NORMAL-along*dot(along,NORMAL));
	float flex = dot(shaft,shaft)>0. ? length(shaft) : 0.;
	vec3 rolled = shaft*cos(curl)+b*flex*sin(curl);
	float size = (1.-.14*smoothstep(.22,.6,flex))*(1.-.48*fold)*(1.-sprout*.995);
	float breeze = .045*sin(2.28*rhythm.x+5.92*phase+3.0*t);
	float lift = .086*alive+.64*heat.y+.22*sprout+breeze;
	VERTEX = pin+size*(rolled+width*t*t*lift*NORMAL);
	NORMAL = unit(NORMAL*cos(curl)-along*sin(curl));
	plume = VERTEX;
}

void fragment() {
	float t = clamp(UV.y,0.,1.);
	float w = abs(UV.x);
	float seed = COLOR.r;
	float gap = separation(UV.x,t,seed);
	float rachis = (1.-smoothstep(.022,.067+min(.18,fwidth(w)*.51),w))*(1.-smoothstep(.87,.99,t));
	float bar = barb_line(UV.x,t)+.27*seed;
	float splits = .5+.5*sin(83.*bar+.78*sin(21.*bar));
	float fleck = texture(coals,plume*5.+vec3(.0,-rhythm.x*.12,seed)).r;
	float loss = caught*(.59+.40*t+.53*w)+.16*caught*(splits+fleck)-.39*rachis;
	if (gap>.61 || loss>.78 || caught>.98 || sprout>.979) discard;
	vec3 n = unit(NORMAL);
	if (dot(n,VIEW)<0.) n=-n;
	float mark = bird==0 ? smoothstep(.12,.29,COLOR.b) : COLOR.b;
	vec3 tint = vane(n,VIEW,UV.x,t,seed,COLOR.g,mark)*COLOR.a;
	float facing = abs(dot(n,VIEW));
	float edge = smoothstep(.54,.97,w+.16*gap+.077*splits)+smoothstep(.88,.992,t);
	float ember = pulse*pulse;
	float wave = .11+.34*ember+.25*rhythm.z+.34*heat.y;
	float heatline = (.404+.54*wave)*(.51+.54*fleck);
	float filament = .8*edge+.77*rachis+.28*gap+.26*(1.-facing);
	tint *= (.73-.32*rhythm.z)*(1.-.57*gap);
	tint += vec3(.052,.006,.003)*(.53+ember)*(.44+.68*w);
	tint += vec3(.16,.047,.006)*pulse*rachis*fleck;
	tint += firelight(heatline*filament)*(.31+.60*ember+.69*heat.y);
	tint *= 1.-.964*smoothstep(.22,.55,loss);
	float charring = smoothstep(.15,.74,loss);
	float burning = max(charring,peak((caught-.28)*4.5)*.55)*smoothstep(.0,.17,caught);
	float heat_vein = smoothstep(.23,.8,caught)*rachis;
	tint += firelight(burning*(.16+.48*fleck+.26*edge)+.45*heat_vein+.24*heat.y);
	tint += vec3(.98,.33,.06)*sprout*(.29+edge+.75*rachis);
	ALBEDO = tint;
}
