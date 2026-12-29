shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/cinder.gdshaderinc"
uniform vec3 map_x = vec3(1.0,0.0,0.0);
uniform vec3 map_y = vec3(0.0,1.0,0.0);
uniform bool paper = false;
varying vec2 sheet;

void vertex() {
	vec3 world = vec3((MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy,1.0);
	sheet = vec2(dot(world,map_x),dot(world,map_y));
}

// Broad lanceolate vanes, with slanting barbs and a fine ember rachis.
vec3 vanes(vec2 p,float flare) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	float seed = hash21(cell+clock.w);
	float x = abs(local.x*2.0-1.0);
	float h = local.y;
	float border = abs(h-0.982+0.96*pow(x,1.42));
	float cut = h+0.96*pow(x,1.42);
	float shaft = peak(x*16.0)*smoothstep(0.79,0.96,1.0-abs(h-0.5)*0.45);
	float bars = 0.5+0.5*cos(49.0*h+29.0*x+seed*3.1);
	float ember = 0.54+0.44*sin(clock.x*1.48+0.9*cell.y+0.63*p.x+seed*2.4);
	float glow = 0.74*peak(border*8.6)+0.26*peak((border-0.115)*15.0)+0.55*shaft;
	vec3 ash = mix(vec3(0.027,0.021,0.045),vec3(0.131,0.042,0.046),seed);
	ash *= (0.46+0.37*bars+0.45*abs(1.0-x))*(1.0-0.66*step(1.0,cut));
	vec3 ribbon = mix(vec3(0.66,0.106,0.025),vec3(1.0,0.71,0.23),ember);
	return ash+ribbon*(0.39+0.58*ember+flare)*(glow+0.052*bars);
}

void fragment() {
	vec2 p = sheet;
	float d = edge_of_fire(p);
	float flash = peak(d*0.015);
	vec4 base = COLOR;
	float line = brass(p);
	vec2 weave;
	if (paper) {
		weave = p/vec2(17.2,21.0);
		weave.x += (p.x-frame.x*0.5)*0.00094*(p.y-frame.z)*0.043+0.22*sin(0.021*p.y+0.3*weave.x);
		weave.y += abs(p.x-frame.x*0.5)*0.017+0.24*sin(0.028*p.x);
	} else {
		weave = vec2((p.x+p.y)*0.097,0.5+(line-2.5)*0.116);
		weave.x += 0.22*line;
	}
	vec3 plumage = vanes(weave,flash);
	float protection = paper ? mix(0.34,1.16,smoothstep(0.19,0.49,abs(p.x/frame.x-0.5))) : 1.0;
	vec3 painted = paper ? plumage*protection : base.rgb*0.68+plumage*1.22;
	vec3 coat = mix(base.rgb,painted,smoothstep(0.07,0.86,clock.x));
	coat *= 0.41+0.59*smoothstep(0.0,37.0,d);
	coat += fringe(d)*protection;
	COLOR = vec4(coat,base.a*smoothstep(-4.3,1.3,d));
}
