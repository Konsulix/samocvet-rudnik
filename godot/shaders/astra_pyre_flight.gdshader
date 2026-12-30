shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/astra/pyre_heat.gdshaderinc"

#include "res://shaders/astra/pyre_bones.gdshaderinc"

varying vec3 plume;
varying float span;
varying float pressure;
varying float loft;
varying float phase;

void vertex() {
	plume = VERTEX;
	span = clamp((length(CUSTOM0.xyz)+length(VERTEX-CUSTOM0.xyz)*.72)/274.,0.,1.2);
	phase = stroke-.032*(hand*.5+.5);
	vec2 lift;
	vec3 n = NORMAL;
	VERTEX = flying(VERTEX,n,UV.y,COLOR.rgb,UV2,stroke,span,lift);
	NORMAL = n;
	pressure = lift.x;
	loft = lift.y;
}

void fragment() {
	float t = UV.y;
	float u = abs(UV.x);
	float seed = COLOR.r;
	float kind = COLOR.g;
	float rank = COLOR.b;
	float flight = 1.-smoothstep(.18,.59,kind);
	float arc = t-(.29-.18*t-.064*flight)*u*(1.09-.23*u);
	float v = arc+.071*sign(UV.x)+.421*seed;
	float furrow = abs(fract(4.63*v+.092*sin(19.*v))-.5);
	float split = (1.-smoothstep(.012,.073,furrow))*smoothstep(.42+.18*sin(27.*v),1.,u);
	float tooth = sin(v*191.+2.67*sin(v*64.1)+seed)*.052+.031*sin(v*55.3);
	float margin = u+.62*split+tooth;
	if (margin>1.004) discard;
	vec3 q = plume*vec3(.0066,.0048,.0087);
	vec4 swirl = texture(coals,q+vec3(seed*.064,-.237*phase,phase*.107));
	vec4 grit = texture(coals,q*3.75+vec3(.21*swirl.g,-phase*.69,.2*seed));
	float kindle = .64*swirl.r+.36*grit.g;
	float dust = .37*grit.r+.25*grit.a+.38*swirl.g;
	float formation = phase*1.37-.75*span-.16*t-.18*seed+.43*(dust-.4);
	float scatter = (1.95-phase)*1.46+.33*(1.-span)+.24*seed+.36*(dust-.46)-.22*u;
	float release = smoothstep(1.63,2.1,phase);
	scatter -= (1.-smoothstep(.0,.41,span))*.34*release;
	if (min(formation,scatter)<.0) discard;
	float cell = min(formation,scatter);
	float caught = 1.-smoothstep(.0,.28,cell);
	float edge = smoothstep(.59,1.02,margin+.285*(grit.g-.5));
	float rail = peak(u*(10.+6.*flight))*(1.-smoothstep(.9,1.,t));
	float notch = sin(75.*v+seed*31.)*sin(36.*v+sign(UV.x));
	float freq = 113.+159.*flight;
	float bristle = sin(freq*v+notch*1.37+seed*5.3)*(1.-smoothstep(2.2,5.8,fwidth(v)*freq));
	float paths = .5+.5*sin(u*21.6+sin(11.*arc+6.*swirl.r)+21.*arc+phase*2.7+rank*11.);
	vec3 n = unit(NORMAL);
	if (dot(n,VIEW)<0.) n = -n;
	float rim = 1.-clamp(dot(n,VIEW),0.,1.);
	float lamp = max(0.,dot(n,vec3(-.43,.68,.594)));
	float satin = peak((UV.x+.22*sin(t*3.7+seed*6.28)-.32)*3.7);
	float gloss = pow(lamp,6.)*(.46+.54*satin);
	float bounce = .5+.5*sin(6.7*rank+12.6*kind-2.8*phase+2.6*t);
	float feed = peak((t-.02-.95*fract(seed*.49+phase*.61))*7.5);
	// The dark web and the white-hot rachis are on the same curved
	// surface. Heat runs down grooves, escapes along individual barbs
	// and erodes the ends, instead of tinting a transparent silhouette.
	float stripe = (1.-smoothstep(.73,1.,t+.16*u))*.095;
	float shadow = (.38+.62*smoothstep(.04,.65,t))*COLOR.a;
	float shade = .02+.13*kind+.159*lamp+.096*satin+.042*bristle+.057*notch;
	float molten = .05+.41*kindle+.17*bounce+.075*paths-.173*u-.14*span;
	float heatline = (.51+.23*bounce+.23*feed)*rail+(.14+.34*grit.g)*edge+.148*split;
	float glow = shadow*(shade+molten+stripe+.16*(swirl.a-.41))+(heatline+.041*loft)*(.28+.72*shadow)+.064*pressure;
	glow += .14*gloss+.07*rim+.17*feed*(edge+rail+.21);
	glow *= .81+.26*seed;
	glow += .31*caught+.044*rhythm.w+.25*edge*smoothstep(.57,.92,swirl.r+.15*grit.g);
	float black = smoothstep(.58,.93,t+.14*margin)*(.29+.29*flight);
	glow *= 1.-black*(1.-min(1.,rail+edge+.53*caught));
	vec3 tint = firelight(glow);
	tint += vec3(.088,.009,.006)*shadow*(.43+.58*paths)*(1.-edge);
	tint += vec3(.7,.19,.04)*gloss*shade+vec3(.056,.013,.024)*bristle;
	tint *= (.30+.70*shadow)*(1.-.77*split)*(1.-.20*edge);
	ALBEDO = max(vec3(.0),tint);
}
