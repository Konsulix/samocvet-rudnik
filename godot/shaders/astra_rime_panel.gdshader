shader_type canvas_item;
render_mode unshaded, blend_mix;

// The info panel freezes on its own: ferns from its own four sides, each side with its
// own start and pace. The layer lies on the slate, under the words, so it hides none of them.
#include "res://shaders/astra/rime.gdshaderinc"

uniform sampler2D plume_map : filter_linear_mipmap, repeat_disable;
uniform vec2 panel;
uniform vec4 late;   // left, right, top, bottom: seconds after the panel's own start
uniform vec4 pace;
uniform vec4 shift;  // where along the side its family of ferns begins
uniform vec4 reach;  // how deep each side grows, points

varying vec2 sheet;

void vertex() { sheet = UV*panel; }

// One row of connected ferns; two rows half a length apart hide each other's ends.
vec3 row(float inward, float along, float family, float depth, float lod) {
	float x = inward/depth;
	if (x > 0.985 || x < 0.0) { return vec3(0.0); }
	float v = fract(along);
	float fade = (1.0-smoothstep(0.70,0.985,x))*smoothstep(0.0,0.05,v)*(1.0-smoothstep(0.95,1.0,v));
	vec2 uv = vec2((341.0*mod(family,3.0)+3.0+333.0*x)/1024.0,v);
	vec3 comb = textureLod(plume_map,uv,lod).rgb;
	return comb*fade*smoothstep(mix(0.30,0.10,x),mix(0.72,0.46,x),comb.r);
}

// rgb of the stronger row, and in w how long ago the ice reached this barb.
vec4 grow(float inward, float along, float family, float depth, float start, float speed, float lod) {
	float length_v = depth*3.1;
	vec3 a = row(inward,along/length_v,family,depth,lod);
	vec3 b = row(inward,along/length_v+0.5,family+1.0,depth*0.82,lod);
	vec3 c = a.r > b.r ? a : b;
	float vein = c.g/max(0.027,c.r);
	return vec4(c,(phase-start)*speed-2.6*vein);
}

void fragment() {
	vec2 p = sheet;
	float points = max(0.0001,length(fwidth(p))*0.7071);
	float lod = max(0.0,log2(points*5.0))-0.95;
	float moisture = water_field(p+vec2(71.0,29.0))-0.5;
	// Start as the brass around the panel has just turned white.
	vec4 begin = vec4(1.35)+late;
	vec4 best = grow(p.x,p.y+shift.x*200.0,0.0,reach.x,begin.x,pace.x,lod);
	vec4 side = grow(panel.x-p.x,p.y+shift.y*200.0,1.0,reach.y,begin.y,pace.y,lod);
	if (side.r*smoothstep(-0.04,0.2,side.w) > best.r*smoothstep(-0.04,0.2,best.w)) { best = side; }
	side = grow(p.y,p.x+shift.z*200.0,2.0,reach.z,begin.z,pace.z,lod);
	if (side.r*smoothstep(-0.04,0.2,side.w) > best.r*smoothstep(-0.04,0.2,best.w)) { best = side; }
	side = grow(panel.y-p.y,p.x+shift.w*200.0,0.0,reach.w,begin.w,pace.w,lod);
	if (side.r*smoothstep(-0.04,0.2,side.w) > best.r*smoothstep(-0.04,0.2,best.w)) { best = side; }
	float grown = smoothstep(-0.04,0.2,best.w);
	float facet = best.b/max(0.027,best.r);
	float melt = smoothstep(-0.28,1.24,phase-8.75-p.y*0.0045+p.x*0.0014+1.1*moisture);
	float edge = min(min(p.x,panel.x-p.x),min(p.y,panel.y-p.y));
	float ice = (0.72*best.r+0.28*best.r*facet)*grown;
	float held = smoothstep(0.0,1.6,phase-1.2-late.x*0.4);
	float haze = held*(1.0-smoothstep(4.0,46.0+34.0*moisture,edge))*(0.06+0.12*moisture);
	float tip = sparkle(3.1*(best.w-0.13));
	float glint = sparkle((sin(phase*1.31+dot(p,vec2(0.027,0.019)))+facet-0.56)*5.6);
	vec3 rgb = mix(vec3(0.27,0.36,0.46),vec3(0.99,0.995,1.0),clamp(0.12+0.8*facet+0.12*best.r+0.2*tip+0.24*glint,0.0,1.0));
	float wet = wet_lip(melt);
	rgb = mix(rgb,vec3(0.23,0.28,0.32)+0.41*facet,wet*0.76);
	float alpha = max(min(1.0,ice*1.12)*mix(1.0,0.50,smoothstep(22.0,44.0,edge)),haze);
	alpha = alpha*(1.0-melt)+wet*alpha*0.094;
	COLOR = vec4(rgb,alpha);
}
