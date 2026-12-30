shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/astra/rime_contact.gdshaderinc"

#include "res://shaders/astra/rime_labels.gdshaderinc"

uniform vec3 turn;
uniform sampler2D plume_map : filter_linear_mipmap, repeat_disable;
uniform vec4 frame; // size, bend radius, top of the divider
uniform vec2 focus;
uniform vec2 wind;
uniform float metal;
uniform vec4 banks;
uniform float reverse;
uniform vec4 sites[8];
uniform int count;

varying vec2 sheet;
varying vec4 data;

void vertex() {
	sheet = VERTEX;
	data = COLOR;
}

float bevel_distance(vec2 p) {
	vec2 d = abs(p-0.5*frame.xy)-0.5*frame.xy+frame.z;
	return frame.z-(length(max(d,vec2(0.0)))+min(0.0,max(d.x,d.y)));
}

// Only the margins of the header and slate can hold ice.
float guard(vec2 p, float d) {
	float window = smoothstep(57.0,105.0,p.y-6.0*sin(p.x*0.058))*(1.0-smoothstep(frame.w+3.0,frame.w+11.0,p.y));
	return unlettered(p)*max(window,1.0-smoothstep(8.0,17.0,d))*smoothstep(-0.75,0.65,d);
}

float arrival(vec2 p) {
	float t = 0.53+length((p-focus)*vec2(1.0,1.04))*0.0076;
	if (phase > 8.0) { return t; }
	for (int i=0; i<count; i++) {
		t = min(t,sites[i].z+distance(sites[i].xy,p)*0.012);
	}
	return t;
}

// Each bank is a complete family of connected ferns. Green records
// the distance along the spine, fork and finally the individual barb.
vec3 bank(float inward, float along, float index, float depth, float melt) {
	float x = inward/depth;
	float v = mix(along,1.0-along,reverse);
	float fade = (1.0-smoothstep(0.61,0.984,x))*smoothstep(0.0,0.036,v)*(1.0-smoothstep(0.967,1.0,v));
	vec2 uv = vec2((341.0*index+3.0+333.0*clamp(x,0.0,1.0))/1024.0,v);
	// The vanes sag into a wet, transparent impression before clearing.
	uv.y -= (1.0-2.0*reverse)*melt*melt*(0.012+0.009*x);
	vec3 comb = texture(plume_map,uv).rgb;
	vec3 mist = textureLod(plume_map,uv,3.8).rgb;
	return (comb*0.91+mist*0.24)*fade;
}

vec3 stronger(vec3 a, vec3 b) {
	return a.r > b.r ? a : b;
}

// Occasionally a single platelet catches the light as the stone turns.
// Keep it under the fern mask and fade before the edge of its cell.
float wink(vec2 p) {
	vec2 cell = floor(p/23.0);
	float h = ice_noise(cell);
	vec2 u = fract(p/23.0)-0.25-0.5*vec2(h,fract(h*37.0));
	float lobe = dot(turn,vec3(h-0.5,0.2,0.7-h));
	float light = sparkle((fract(phase*0.19+0.35*lobe+h)-0.5)*12.0);
	float ray = exp2(-34.0*length(u)-140.0*min(abs(u.x),abs(u.y)));
	return light*(1.6*ray+exp2(-410.0*dot(u,u)));
}

vec4 window_ice(vec2 p, float d) {
	float side = min(p.x,frame.x-p.x);
	float sill = frame.w-p.y;
	float exposure = guard(p,d);
	if (exposure < 0.001) { discard; }
	float moisture = water_field(p)-0.5;
	float cloud = textureLod(corona,abs(fract(p/576.0+vec2(0.11,0.3))*2.0-1.0),5.5).a-0.5;
	float level = p.y-max(0.0,-sill)*0.56;
	float season = phase-8.37-level*0.0045+p.x*0.0014+1.6*cloud+0.41*moisture;
	float melt = smoothstep(-0.28,1.24,season);
	vec2 edge = vec2(p.x < frame.x*0.5 ? 2.5 : frame.x-2.5,p.y);
	float index = p.x < frame.x*0.5 ? banks.x : banks.y;
	float depth = p.x < frame.x*0.5 ? banks.z : banks.w;
	vec3 fern = bank(side,p.y/frame.w,index,140.0*depth,melt);
	if (sill < 78.0 && sill > 0.0) {
		vec3 bed = bank(sill,1.0-p.x/frame.x,banks.y,67.0,melt);
		if (bed.r > fern.r) { edge = vec2(p.x,frame.w); }
		fern = stronger(fern,bed);
	}
	if (p.y < 17.0 || p.y > frame.y-17.0 || sill < 0.0) {
		float margin = min(p.y,frame.y-p.y);
		fern = stronger(fern,bank(margin,p.x/frame.x,banks.x,34.0,melt));
		if (margin < side) { edge = vec2(p.x,p.y < 17.0 ? 0.0 : frame.y); }
		if (sill < 0.0) {
			fern = stronger(fern,bank(side,(p.y-frame.w)/(frame.y-frame.w),banks.y,44.0,melt));
		}
	}
	float vein = fern.g/max(0.027,fern.r);
	float facet = fern.b/max(0.027,fern.r);
	vec2 a = footprint(p,heat_a,return_a,vein,cloud);
	vec2 b = footprint(p,heat_b,return_b,vein,cloud);
	float heat = max(a.x,b.x);
	float regrow = max(a.y,b.y);
	float keep = max(1.0-melt,regrow)*(1.0-heat);
	float path = arrival(edge);
	if (sill < 0.0 && side < metal*2.0 && p.y < frame.y-17.0) {
		path = min(path,arrival(vec2(edge.x,frame.w))-sill*0.0048);
	}
	float formed = phase-path-2.81*vein-0.22*cloud;
	float growth = max(smoothstep(-0.04,0.18,formed),regrow);

	// Matte brass. Snow gathers on irregular islands and in the seam,
	// with gaps wide enough to see the warm bevel between them.
	float radius = frame.z+metal*0.6;
	vec2 corner = vec2(radius-side,radius+sill);
	float divider = p.y <= frame.w+radius ? radius-length(max(corner,vec2(0.0))) : 100.0;
	float rail = min(abs(d-metal*0.5),abs(divider-metal*0.5));
	vec3 fine = texture(crystal_map,p*vec2(0.0052,0.0055)).rgb;
	float rust = water_field(p*2.7+17.0)-0.5;
	float grit = ice_noise(floor(p*1.41));
	float snow = smoothstep(-0.09,0.28,cloud*1.03+moisture*0.89+rust*0.59+fine.r*0.24);
	float powder = (1.0-smoothstep(1.0,7.8+rust*6.1,rail))*(0.05+0.82*snow)*(0.68+0.32*grit);
	float down = 1.0-smoothstep(0.0,28.0+cloud*21.0,rail);
	float held = max(smoothstep(-0.08,0.34,phase-path+moisture*0.33),regrow);
	float brass = held*max(powder,down*fine.r*(0.25+0.42*snow));
	float open = smoothstep(2.0,17.0,rail);
	float drift = 1.0-smoothstep(27.0,123.0+37.0*cloud,side);
	float haze = drift*(0.078+0.13*moisture+0.16*fine.r)*held;
	float shadow = smoothstep(-0.26,0.27,0.69*cloud+0.52*moisture-0.091*sin(vein*17.0));
	float frost = (0.72*fern.r+0.28*fern.r*facet)*growth*mix(0.19,1.0,open);
	frost *= mix(0.71,0.98,shadow)*(1.0-0.63*smoothstep(60.0,123.0,side)*smoothstep(18.0,51.0,sill));
	float bright = sparkle(3.1*(formed-0.13));
	float glint = sparkle((sin(phase*1.49+dot(p,vec2(0.025,0.018)))+facet-0.56)*5.6);
	float value = clamp(0.032+0.75*facet+0.12*fern.r+0.19*bright+0.29*glint,0.0,1.0);
	vec3 lace = mix(vec3(0.27,0.36,0.46),vec3(0.99,0.995,1.0),value);
	vec3 silver = mix(vec3(0.48,0.53,0.58),vec3(0.95,0.96,0.97),0.17+0.57*snow+0.26*grit);
	float opacity = max(brass,max(haze,frost));
	vec3 rgb = mix(lace,silver,brass/max(0.001,opacity));
	float wet = max(wet_lip(melt),wet_lip(heat))*(1.0-regrow);
	float film = wet*opacity;
	rgb = mix(rgb,vec3(0.23,0.28,0.32)+0.41*facet,wet*0.76);
	rgb += 0.37*wet*glint;
	if (frost > 0.12 && phase < 10.1) { rgb += 1.92*wink(p)*keep; }
	float alpha = opacity*keep+film*0.094;

	// The six primary arms travel from the crown. No perimeter line:
	// the tips of the armature itself are the advancing front.
	if (phase > 0.08 && phase < 4.93 && sill > 0.0) {
		vec2 delta = p-focus;
		vec2 q = vec2(dot(delta,wind),dot(delta,vec2(-wind.y,wind.x)));
		vec2 uv = q*vec2(0.00186,0.00158)+0.5;
		vec3 ray = texture(corona,uv).rgb;
		float dist = length(delta);
		float t = phase-0.14-1.98*ray.g/max(ray.r,0.016)-0.0012*dist;
		float arrived = smoothstep(-0.025,0.15,t);
		float hold = 1.0-smoothstep(0.43,1.46,t);
		float arm = ray.r*hold*arrived*(0.65+0.34*smoothstep(24.0,103.0,dist));
		float front = phase-0.44-dist*0.0076+0.18*moisture;
		float needles = fine.r*smoothstep(-0.10,0.26,front)*(1.0-smoothstep(0.29,1.31,front));
		float fresh = max(arm*0.92,needles*0.31)*(1.0-heat)*smoothstep(3.0,14.0,sill)*smoothstep(51.0,75.0,p.y);
		vec3 white = mix(vec3(0.57,0.65,0.73),vec3(1.0),clamp(ray.b/max(0.04,ray.r)+0.28*sparkle(3.5*(t-0.09)),0.0,1.0));
		rgb = mix(rgb,white,fresh/max(0.001,fresh+alpha*(1.0-fresh)));
		alpha += fresh*(1.0-alpha);
	}
	return vec4(rgb,min(1.0,alpha)*exposure);
}

vec4 flower(vec2 p, vec2 uv, float d) {
	vec3 crystal = texture(corona,uv).rgb;
	float vein = crystal.g/max(0.02,crystal.r);
	float face = crystal.b/max(0.02,crystal.r);
	float time = data.r*1.5-0.19;
	float age = time-vein*0.96;
	float needles = smoothstep(-0.025,0.12,age)*crystal.r;
	float keep = 1.0-local_thaw(p,0.0);
	if (data.g > 0.5) { keep = 1.0; }
	vec3 rgb = mix(vec3(0.56,0.64,0.72),vec3(1.0),min(1.0,face+0.29*sparkle(4.0*(age-0.12))));
	return vec4(rgb,min(1.0,0.91*needles)*data.a*keep*guard(p,d));
}

void fragment() {
	float d = bevel_distance(sheet);
	if (UV.x < 1.5) {
		COLOR = window_ice(sheet,d);
	} else if (UV.x < 3.5) {
		COLOR = flower(sheet,UV-vec2(2.0,0.0),d);
	} else {
		vec2 q = (UV-vec2(4.5,0.5))*2.0;
		float s = exp2(-80.0*abs(q.x*q.y)-7.0*dot(q,q))+exp2(-62.0*dot(q,q));
		COLOR = vec4(vec3(1.0),s*data.a*guard(sheet,d));
	}
}
