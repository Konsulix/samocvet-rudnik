shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/astra/rime_contact.gdshaderinc"

#include "res://shaders/astra/rime_labels.gdshaderinc"

uniform vec3 turn;
uniform sampler2D plume_map : filter_linear_mipmap, repeat_disable;
uniform vec4 frame; // size, bend radius, top of the divider
uniform sampler2D lace_map : filter_linear_mipmap, repeat_disable;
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
	// (beside the name only the brass itself: a wider band read as a grey stripe)
	return unlettered(p)*max(window,1.0-smoothstep(metal+0.8,metal+3.2,d))*smoothstep(-2.6,-0.4,d);
}

float arrival(vec2 p) {
	if (phase > 6.9) { return 0.0; }
	float t = 0.37+length(p-focus)*0.0081;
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
	vec3 comb = texture(plume_map,uv,-0.34).rgb;
	return comb*fade*smoothstep(0.018,0.29,comb.r);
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
	// Two layers of one ice: the pane lies in the stone's window, under the name and the buttons,
	// and runs on beneath the panel's round shoulders; the case is only the frosted brass on top.
	bool pane = data.r < 0.5;
	float exposure = pane ? smoothstep(0.0,2.0,d) : guard(p,d);
	if (phase >= 0.0 && phase < 1.4 && count == 0 && heat_a.w+heat_b.w < 0.1
			&& length(p-focus) > phase*125.0+44.0) { discard; }
	if (exposure < 0.001) { discard; }
	float moisture = water_field(p)-0.5;
	float cloud = textureLod(corona,abs(fract(p/576.0+vec2(0.11,0.3))*2.0-1.0),5.5).a-0.5;
	float level = p.y-max(0.0,-sill)*0.56;
	float season = phase-8.37-level*0.0045+p.x*0.0014+1.6*cloud+0.41*moisture;
	float melt = smoothstep(-0.28,1.24,season);
	vec2 edge = vec2(p.x < frame.x*0.5 ? 2.5 : frame.x-2.5,p.y);
	float index = p.x < frame.x*0.5 ? banks.x : banks.y;
	float depth = p.x < frame.x*0.5 ? banks.z : banks.w;
	vec3 fern = vec3(0.0);
	float round_r = frame.z+metal*0.6;
	vec2 shoulder = vec2(round_r-side,round_r+sill);
	float above = length(max(shoulder,vec2(0.0)))-round_r;  // height over the panel's rounded top
	if (pane && side < 150.0 && above > -4.0) {
		fern = bank(side,clamp(p.y/(frame.w+26.0),0.0,1.0),index,140.0*depth,melt);
	}
	if (pane && p.y < 66.0) {
		vec3 lintel = bank(p.y,p.x/frame.x,mod(index+2.0,3.0),64.0,melt);
		if (lintel.r > fern.r) { edge = vec2(p.x,2.5); }
		fern = stronger(fern,lintel);
	}
	if (pane && above < 74.0 && above > -4.0) {
		vec3 bed = bank(above+4.0,1.0-p.x/frame.x,banks.y,71.0,melt);
		if (bed.r > fern.r) { edge = vec2(p.x,frame.w); }
		fern = stronger(fern,bed);
	}
	// (the info panel has its own ferns, under its words: astra_rime_panel)
	float vein = fern.g/max(0.027,fern.r);
	float facet = fern.b/max(0.027,fern.r);
	vec2 a = footprint(p,heat_a,return_a,vein,cloud);
	vec2 b = footprint(p,heat_b,return_b,vein,cloud);
	float heat = max(a.x,b.x);
	float regrow = max(a.y,b.y);
	float keep = max(1.0-melt,regrow)*(1.0-heat);
	float path = arrival(edge);
	if (sill < 0.0) {
		// Down both rails and round the lower corners in one run: no step where the foot begins.
		float post = p.x < frame.x*0.5 ? 2.5 : frame.x-2.5;
		path = min(path,arrival(vec2(post,frame.w))-sill*0.0048+max(0.0,side-metal)*0.0075);
	}
	float formed = phase-path-2.81*vein-0.22*cloud;
	float growth = max(smoothstep(-0.04,0.18,formed),regrow);

	// A translucent nap follows the rounded bevel. The sloping shoulders,
	// corner joints and the upper lip of the divider collect the most rime.
	float radius = frame.z+metal*0.6;
	vec2 corner = vec2(radius-side,radius+sill);
	float divider = p.y <= frame.w+radius ? radius-length(max(corner,vec2(0.0))) : 100.0;
	float rim = d-metal*0.5;
	float bar = divider-metal*0.5;
	bool seam = abs(bar) < abs(rim);
	float across = seam ? bar : rim;
	float rail = abs(across);
	vec3 fine = vec3(0.0);
	if (side < 133.0 || phase < 5.2) {
		fine = texture(crystal_map,p*vec2(0.0052,0.0055)).rgb;
	}
	float held = max(smoothstep(-0.08,0.34,phase-path+moisture*0.33),regrow);
	float brass = 0.0;
	float snow = 0.0;
	float grit = 0.0;
	if (!pane && rail < 10.0) {
		float margin = min(p.y,frame.y-p.y);
		float joint = 1.0-smoothstep(12.0,72.0,length(vec2(side,min(margin,abs(sill)))));
		float upper = 1.0-smoothstep(0.0,21.0,min(p.y,abs(sill)));
		float along = (seam || margin < side) ? p.x : p.y;
		float grain = textureLod(corona,abs(fract(p/101.0)*2.0-1.0),2.1).a-0.5;
		grit = ice_noise(floor(p*2.7));
		snow = clamp(0.29+0.35*joint+0.16*upper+0.67*cloud+0.19*moisture+0.21*grain,0.12,0.92);
		// Hoar, not a halo: it hugs the bevel, breaks into grains and lets the metal through.
		float flake = smoothstep(0.16,0.74,snow+0.62*(grit-0.5)+0.95*grain);
		float mantle = exp2(-rail*rail/(1.6+1.9*snow+1.2*joint))*mix(0.30,1.0,flake);
		float run = abs(fract(along/103.0+wind.y)*2.0-1.0);
		float y = clamp(0.5+across/(7.0+4.0*snow),0.015,0.985);
		vec2 comb = vec2(0.252+0.246*run,0.5+0.5*y);
		float spines = textureLod(lace_map,comb,0.88).r;
		float hairs = spines*(0.62+0.62*snow)*(1.0-smoothstep(2.6,5.6,rail));
		brass = held*max(mantle*snow*(0.72+0.22*grit),hairs);
	}
	// The ferns are rooted on the brass: no dark gap along it.
	float open = smoothstep(0.5,4.0,rail);
	float drift = 1.0-smoothstep(27.0,123.0+37.0*cloud,side);
	float haze = (pane ? 1.0 : 0.0)*drift*(0.026+0.052*moisture+0.09*fine.r)*held;
	float shadow = smoothstep(-0.26,0.27,0.69*cloud+0.52*moisture-0.091*sin(vein*17.0));
	float frost = (0.72*fern.r+0.28*fern.r*facet)*growth*mix(0.45,1.19,open);
	frost *= mix(0.82,1.0,shadow)*(1.0-0.63*smoothstep(60.0,123.0,side)*smoothstep(18.0,51.0,sill));
	float bright = sparkle(3.1*(formed-0.13));
	float glint = sparkle((sin(phase*1.49+dot(p,vec2(0.025,0.018)))+facet-0.56)*5.6);
	float value = clamp(0.14+0.85*facet+0.12*fern.r+0.19*bright+0.29*glint,0.0,1.0);
	vec3 lace = mix(vec3(0.27,0.36,0.46),vec3(0.99,0.995,1.0),value);
	vec3 silver = mix(vec3(0.48,0.53,0.58),vec3(0.95,0.96,0.97),0.17+0.57*snow+0.26*grit);
	float opacity = max(brass,max(haze,frost)*smoothstep(0.0,3.0,d));
	vec3 rgb = mix(lace,silver,brass/max(0.001,opacity));
	float wet = max(wet_lip(melt),wet_lip(heat))*(1.0-regrow);
	float film = wet*opacity;
	rgb = mix(rgb,vec3(0.23,0.28,0.32)+0.41*facet,wet*0.76);
	rgb += 0.37*wet*glint;
	if (frost > 0.12 && phase < 10.1) { rgb += 1.92*wink(p)*keep; }
	float alpha = opacity*keep+film*0.094;

	// A short belt of fractures branches ahead of the six main ribs.
	// As the tips reach the brass, the crown clears from the inside out.
	if (pane && phase > 0.18 && phase < 5.2 && sill > 0.0) {
		vec2 delta = p-focus;
		float dist = length(delta);
		float wave = front_age(p);
		if (wave > -0.22 && wave < 2.85) {
			vec2 q = vec2(dot(delta,wind),dot(delta,vec2(-wind.y,wind.x)));
			vec2 uv = q*vec2(0.00194,0.00154)+0.5;
			vec3 ray = textureLod(corona,uv,0.0).rgb;
			float path_arm = ray.g/max(ray.r,0.018);
			float t = min(wave-0.12,phase-0.37-1.91*path_arm-0.0018*dist);
			float arm = ray.r*smoothstep(-0.045,0.17,t);
			float hold = 1.0-smoothstep(0.35+0.0026*dist,1.13+0.0040*dist,wave);
			vec2 net = fract((p+wind*87.0)/157.0);
			vec3 split = textureLod(lace_map,vec2(0.5,0.0)+net*vec2(0.5,1.0),0.22).rgb;
			float progress = wave+0.081*moisture;
			float fringe = smoothstep(-0.17,0.02,progress)*(1.0-smoothstep(0.06,0.43,progress));
			float needles = fine.r*smoothstep(-0.075,0.12,progress)*(1.0-smoothstep(0.23,0.81,progress));
			float filaments = fringe*(0.78*split.r+0.31*split.b);
			float web = max(filaments,needles*0.72);
			float fresh = max(arm*0.94*hold,web)*mix(0.56,1.0,smoothstep(22.0,91.0,dist));
			fresh = min(0.95,fresh)*(1.0-heat)*smoothstep(1.0,13.0,sill)*smoothstep(0.0,10.0,p.y);
			float facet_ray = ray.b/max(0.04,ray.r)+0.26*sparkle(3.5*(t-0.09));
			vec3 white = mix(vec3(0.51,0.56,0.62),vec3(1.0),clamp(max(facet_ray,fringe*0.79+0.2*fine.b),0.0,1.0));
			rgb = mix(rgb,white,fresh/max(0.001,fresh+alpha*(1.0-fresh)));
			alpha += fresh*(1.0-alpha);
		}
	}
	return vec4(rgb,min(1.0,alpha)*exposure);
}

vec4 sprig(vec2 p, vec2 uv, float d) {
	vec3 crystal = texture(lace_map,uv).rgb;
	float vein = crystal.g/max(0.02,crystal.r);
	float face = crystal.b/max(0.02,crystal.r);
	float age = data.r*1.12-vein;
	float needles = smoothstep(-0.025,0.10,age)*crystal.r;
	float keep = data.g > 0.5 ? 1.0 : 1.0-local_thaw(p,0.0);
	vec3 rgb = mix(vec3(0.56,0.62,0.68),vec3(1.0),min(1.0,face+0.29*sparkle(4.0*(age-0.12))));
	return vec4(rgb,needles*data.a*keep*guard(p,d)*smoothstep(0.0,4.0,d));
}

void fragment() {
	float d = bevel_distance(sheet);
	if (UV.x < 1.5) {
		COLOR = window_ice(sheet,d);
	} else if (UV.x < 3.5) {
		COLOR = sprig(sheet,UV-vec2(2.0,0.0),d);
	} else {
		vec2 q = (UV-vec2(4.5,0.5))*2.0;
		float s = exp2(-80.0*abs(q.x*q.y)-7.0*dot(q,q))+exp2(-62.0*dot(q,q));
		COLOR = vec4(vec3(1.0),s*data.a*guard(sheet,d));
	}
}
