shader_type canvas_item;
render_mode unshaded;

// Work on InfoRim's real metal. An opening in its alpha exposes the
// live view, including sparks and stone, without sampling a black strip.
#include "res://shaders/astra/cave_cut.gdshaderinc"

varying vec4 tint;
const float LIFT = 3.;

void vertex() {
	tint = COLOR;
	VERTEX.y -= LIFT*(1.-UV.y);
}

// Return the edge light and the fraction of the original colour left.
// Find the sampling point first so even a bent edge reads the rim once.
vec4 brass(vec2 uv, float height, out vec2 src, out float opacity) {
	float y = uv.y*(height+LIFT)-LIFT;
	src = vec2(uv.x,y/height);
	opacity = step(0.,y);
	vec4 base = vec4(0.,0.,0.,1.);
	float x = (hit.y>0. ? uv.x : 1.-uv.x)*hit.z;
	float edge = hit.z-x;
	if (y>24. || edge>hit.z*.146+65. || edge<4.7) return base;
	float inside = inset(edge,y);
	if (inside< -2.96 || inside>9.5) return base;
	float f = nail_at(x,y);
	float id = clamp(floor(f+.5),-2.,2.);
	if (abs(f-id)>.46) return base;
	float rough = hash(floor(vec2(x,y)*1.21));
	float fleck = hash(floor(vec2(x,y)*.53));
	vec4 k = cut(f,id,y,1.12*(fleck-.5)+.58*(rough-.5),chatter(y,id));
	if (k.z<.001) return base;
	vec2 pull = buckle(k.x,id,inside,k.z);
	src -= pull*vec2(hit.y/hit.z,1./height);
	float d = abs(k.x);
	float wall = margin(k,id,rough,fleck);
	float gap = 1.-smoothstep(-.30,.30,wall);
	float lifted = smoothstep(-.5,.51,k.x);
	float shade = 1.-smoothstep(.36,2.1,wall);
	float burr = 1.-smoothstep(.34,1.21+.53*lifted+.25*rough,wall);
	float bevel = 1.-smoothstep(.05,.56,abs(wall-.34-.33*lifted));
	float hot = 1.-smoothstep(.016,.253,k.y);
	float amber = .56+.2*light.x+.28*light.y;
	vec3 face = mix(vec3(.318,.136,.045),vec3(.93,.57,.234),lifted);
	face *= amber*(.81+.27*rough);
	face += vec3(.71,.598,.438)*bevel*(.45+.53*lifted+hot+.6*k.w);
	float crush = (1.-smoothstep(1.1,7.3,d))*(1.-lifted);
	float keep = (1.-k.z*(.44*shade+.29*crush))*(1.-burr*k.z);
	vec3 gold = face*burr*k.z;
	gold += vec3(.28,.164,.083)*k.z*lifted*(1.-smoothstep(1.3,4.8,d))*(1.-burr);
	opacity = smoothstep(-.27,.27,src.y*height)*(1.-gap*smoothstep(.0,.32,k.z));
	return vec4(gold,keep);
}

void fragment() {
	vec2 src;
	float opacity;
	vec4 edge = brass(UV,float(textureSize(TEXTURE,0).y)/3.,src,opacity);
	vec4 band = texture(TEXTURE,src);
	COLOR = vec4(band.rgb*edge.a+edge.rgb,band.a*opacity)*tint;
}
