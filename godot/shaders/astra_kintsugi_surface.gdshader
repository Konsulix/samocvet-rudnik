shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display_skin.gdshaderinc"
#include "res://shaders/astra/urushi.gdshaderinc"

// Broken planes in specimen space. Each shorter stroke has a parent
// fracture at both ends or travels out through the side of the stone.
float teeth(float x) {
	return abs(fract(x)-0.5)*2.0-0.5;
}

float weld(vec3 p, float seed) {
	float k = clock.w+seed*0.36;
	float a0 = seed*1.173;
	p.xy = mat2(vec2(cos(a0),sin(a0)),vec2(-sin(a0),cos(a0)))*p.xy;
	p.z += 0.048*sin(seed*2.7);
	vec3 cell = p+0.033*vec3(teeth(p.y*8.6+k),teeth(p.z*6.4+p.x*4.2),teeth(p.x*7.9));
	cell += 0.007*vec3(teeth(p.z*39.0),teeth(p.y*28.0),teeth(p.z*23.0+p.y*8.0));
	float a = cell.y+0.36*cell.x+0.28*cell.z-0.076+0.066*teeth(cell.x*4.31+k);
	float b = cell.x-0.42*cell.y-0.18*cell.z+0.043*teeth(cell.y*4.14+k)-0.028;
	float c = cell.y-0.49*cell.x+0.17*cell.z+0.153+0.039*teeth(cell.x*6.7);
	float d = cell.z+0.45*cell.y-0.23*cell.x+0.022*teeth(9.3*cell.y)-0.039;
	float x = min(abs(a),abs(c)*1.25);
	if (a>0.0 || c<0.0) x = min(x,abs(b)*0.89);
	if (b<0.0 || a<0.0) x = min(x,abs(d)*1.23);
	if (b<0.0 && c>0.0) x = min(x,abs(a-0.61*b-0.14)*1.64);
	return x;
}


// Point on the original camera ray, in the stone's rotating local space.
uniform vec3 strike;

void fragment() {
	vec3 p = (site-centre)/span;
	vec2 at = SCREEN_UV*window.zw+window.xy;
	float seed = max(0.0,fracture.w-1.0);
	float d = weld(p,seed);
	float pixel = clamp(fwidth(d),0.00052,0.006);
	float w = 0.0084*(1.0-host*0.31)*(1.0+0.19*sin(57.0*p.y+29.0*p.z));
	float x = d/w;
	float channel = 1.0-smoothstep(w*1.45,w*1.45+pixel,d);
	float metal = 1.0-smoothstep(w,w+pixel,d);
	float t = fracture.z;
	float fire = t-length(at-fracture.xy)/783.0;
	float opened = smoothstep(0.0,0.064,fire);
	float age = t-pour-length(p-strike)*1.46;
	float laid = smoothstep(-0.027,0.02,age);
	vec3 n = NORMAL/max(length(NORMAL),0.0001);
	float gaze = clamp(dot(n,VIEW/max(length(VIEW),0.0001)),0.0,1.0);
	vec2 uv = p.xy*3.1+p.z*1.6;
	// the bead's slope away from its crest, on the stone's own face
	vec2 away = vec2(dFdx(d),-dFdy(d));
	away /= max(length(away),0.000001);
	vec3 crest = vec3(n.x*0.35+away.x*min(x,1.0)*0.8,-n.y*0.35-away.y*min(x,1.0)*0.8,1.0);
	vec3 gold = native(crest,uv,dot(p,vec3(0.9,1.5,0.6)),vec3(0.94,0.75,0.30));
	gold = anneal(gold,age);
	gold = gold*gold*gold*1.3+vec3(2.4,1.19,0.23)*molten(age);
	vec3 ditch = mix(vec3(0.008,0.001,0.0),vec3(0.086,0.022,0.005),peak(x));
	vec3 color = mix(ditch,gold,laid);
	float alpha = opened*mix(channel,metal,laid);
	if (seed>0.5) {
		float prior = weld(p,seed-1.0);
		float holding = (1.0-smoothstep(w,w+pixel,prior))*(1.0-smoothstep(0.53,1.35,fire));
		color = mix(color,vec3(0.92,0.54,0.098)*(0.58+0.61*gaze),holding);
		alpha = max(alpha,holding);
	}
	ALBEDO = color;
	ALPHA = alpha;
}
