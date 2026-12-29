shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display_skin.gdshaderinc"
#include "res://shaders/astra/urushi.gdshaderinc"

// Broken planes in specimen space. Each shorter stroke has a parent
// fracture at both ends or travels out through the side of the stone.
float teeth(float x) {
	return abs(fract(x)-0.5)*2.0-0.5;
}

float weld(vec3 p) {
	float k = clock.w;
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

void fragment() {
	vec3 p = (site-centre)/span;
	vec2 at = SCREEN_UV*window.zw+window.xy;
	float d = weld(p);
	float pixel = max(0.00052,min(fwidth(d),0.007));
	float w = 0.00618*(1.0-host*0.36)*(1.0+0.22*sin(57.0*p.y+29.0*p.z));
	float x = d/w;
	float channel = 1.0-smoothstep(w*1.52,w*1.52+pixel,d);
	float metal = 1.0-smoothstep(w,w+pixel,d);
	float stroke = laying()*1.39-0.17-(0.5-p.y+0.16*p.x-0.09*p.z);
	float gaze = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
	float polish = wax(at);
	float previous = step(1.5,fracture.w)*(1.0-smoothstep(0.0,0.17,fracture.z-length(at-fracture.xy)/763.0));
	float laid = max(previous,smoothstep(-0.027,0.025,stroke));
	float flash = peak(stroke*21.0);
	float open = step(0.5,fracture.w)*max(previous,smoothstep(-0.12,0.19,fracture.z-length(at-fracture.xy)/622.0));
	float light = 0.21+0.16*texture(aurotex,p.xy*3.1+p.z*1.6).r+0.54*peak((x-0.48)*1.67)+0.23*gaze;
	light += 0.23*cos(17.0*p.y+5.0*NORMAL.x+clock.x*1.46);
	light += 0.095*teeth(140.0*p.x+259.0*p.y);
	vec3 gold = leaf(light+polish*0.95)+vec3(1.51,0.83,0.16)*(flash+polish);
	vec3 ditch = mix(vec3(0.009,0.001,0.0),vec3(0.114,0.026,0.006),peak(x));
	ALBEDO = mix(ditch,gold,metal*laid);
	ALPHA = channel*open*smoothstep(0.17,0.83,clock.x);
}
