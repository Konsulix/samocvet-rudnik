shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/astra/rime.gdshaderinc"

uniform sampler2D plume_map : filter_linear_mipmap, repeat_disable;
uniform vec4 frame; // size, bend radius, top of the divider
uniform vec2 focus;
uniform vec2 wind;
uniform vec2 headline;
uniform float metal = 5.0;
varying vec2 sheet;
varying vec4 data;

void vertex() {
	sheet = VERTEX;
	data = COLOR;
}

float bevel_distance(vec2 p) {
	vec2 d = abs(p - 0.5 * frame.xy) - 0.5 * frame.xy + frame.z;
	return frame.z - (length(max(d, vec2(0.0))) + min(0.0,max(d.x,d.y)));
}

float melt_at(vec2 p, float scatter) {
	if (phase < 7.7 && heat_a.w < 0.1 && heat_b.w < 0.1) { return 0.0; }
	float tide = water_field(p) - 0.5;
	float level = p.y - max(0.0,p.y-frame.w)*0.46;
	float season = phase - 8.73 - level*0.0040 + p.x*0.0019;
	float ambient = smoothstep(0.04,0.70,season + tide*1.76 + scatter*0.059);
	return max(ambient,local_thaw(p, scatter + tide*25.0));
}

vec4 silver(vec2 p, float d, float hash) {
	float r = frame.z + 0.6 * metal;
	vec2 delta = vec2(abs(p.x - 0.5 * frame.x) - 0.5 * frame.x + r, frame.w + r - p.y);
	float divider = p.y <= frame.w + r ? r - length(max(delta, vec2(0.0))) : r + 27.0;
	float edge = min(abs(d - 0.5 * metal), abs(divider - 0.5 * metal));
	if (edge > 50.0 || d < -7.5) { discard; }
	vec3 ice = texture(crystal_map, p * vec2(0.0061,0.0059)).rgb;
	float rough = 2.31 * (ice.r-0.44) + 1.3 * (hash - 0.5);
	vec2 point_on_case = p - vec2(0.0,max(0.0,p.y-frame.w)*0.46);
	float arrival = 0.62 + length((point_on_case-focus)*vec2(1.0,1.05))*0.0081 + 0.098*rough;
	float t = phase - arrival;
	float loss = melt_at(p, rough * 2.0);
	float held = smoothstep(-0.19, 0.24, t) * (1.0 - loss);
	float front = sparkle((t - 0.22) * 1.7);
	float groove = (abs(d-0.5*metal) < abs(divider-0.5*metal) ? d : divider) / metal;
	float plate = 1.0 - smoothstep(0.46, 0.61, edge / metal + rough * 0.035);
	float bevel = 0.88 * sparkle((groove - 0.21) * 3.1) + 0.89 * sparkle((groove-0.84) * 3.7);
	float facet = 0.44 * bevel + 0.17 * hash + 0.35 * ice.r + 0.10 * sin(p.x*0.16 - p.y*0.12);
	float gleam = sparkle(2.2 * sin(phase * 1.6 + dot(p,vec2(0.015,0.019))));
	vec3 shade = mix(vec3(0.12,0.35,0.5), vec3(0.87,0.99,1.0), clamp(facet + 0.3*front,0.0,1.0));
	shade += vec3(0.39,0.57,0.68) * (0.25 * gleam + 0.46 * front) * (0.3 + bevel + ice.b);
	float depth = 1.0 - smoothstep(2.0,46.0,edge);
	float breath = water_field(p*1.14) - 0.5;
	float crystal = smoothstep(0.13,0.68,ice.r + 0.18*breath + hash*0.07);
	float glaze = smoothstep(0.02,0.61,0.38 + breath + ice.r*0.13);
	float cyan = 0.5+0.5*cos(0.027*p.y-0.046*p.x+phase*1.25);
	vec3 sky = mix(vec3(0.17,0.25,0.51),vec3(0.05,0.58,0.72),cyan);
	float legible = 1.0 - 0.90 * smoothstep(10.0, 18.0, edge) * max(step(frame.w,p.y),step(p.y,59.0));
	float mist = depth * (0.12+0.4*glaze+0.29*front) * exp2(-edge*0.028);
	float powder = depth*crystal*(0.47+0.34*hash)*smoothstep(0.0,0.45,t);
	float opacity = max(plate * 0.96, max(mist, powder))*legible;
	shade += vec3(0.19,0.25,0.33) * wet_lip(loss);
	shade += vec3(0.24,0.21,0.19)*crystal*glaze;
	shade = mix(shade,sky,0.13*gleam);
	vec3 snow = mix(sky,vec3(0.82,0.96,1.0),min(1.0,powder+0.51*front));
	return vec4(mix(snow, shade, plate), held * opacity * smoothstep(-7.3,-1.7,d));
}

vec4 feather(vec2 p, float d, float hash, vec2 uv) {
	if (d < 1.0) { discard; }
	vec3 crystal = texture(plume_map, vec2(uv.x-2.0, uv.y)).rgb;
	float haze = textureLod(plume_map,vec2(uv.x-2.0,uv.y),3.7).r;
	if (max(crystal.r,haze) < 0.015) { discard; }
	// G stores travel along parent, leaf, then barb. This lets a fresh
	// trunk outrun the side branches without moving any of the grown ice.
	float vein = crystal.g / max(0.012,crystal.r);
	float face = crystal.b / max(0.012,crystal.r);
	float t = phase - data.r * 6.0 - vein * data.g * 3.0;
	float solid = smoothstep(-0.055,0.13,t);
	float ice = 1.0 - melt_at(p, (hash-0.5)*2.8 + 9.1*(vein-0.33));
	vec2 tile = abs(fract(uv*2.0)-0.5);
	float seal = 1.0 - smoothstep(0.411,0.492,max(tile.x,tile.y));
	float ridge = smoothstep(0.06,0.9,crystal.r);
	float a = (0.86*ridge + 0.20*haze) * data.a * solid * ice * seal;
	float interior = smoothstep(11.0,24.0,d);
	float text = max(1.0-smoothstep(58.0,87.0,p.y), smoothstep(frame.w+6.0, frame.w+16.0,p.y));
	a *= 1.0 - 0.97 * text * interior;
	float window = smoothstep(0.0, 44.0, min(p.x,frame.x-p.x));
	float tip = sparkle((t-0.08)*3.1);
	float gleam = sparkle(2.5 * sin(phase*1.77 + dot(p,vec2(0.023,0.026)) + vein*2.7));
	float light = clamp(0.81*face + 0.13*hash + 0.12*window + 0.27*tip,0.0,1.0);
	// A blue shadow under the translucent skirt, a silvery spine and
	// cold reflections running along the sloped faces of the larger laths.
	float glint = sparkle((face-0.66)*2.8 + sin(phase*1.44+vein*6.2));
	vec3 low = mix(vec3(0.046,0.185,0.41),vec3(0.089,0.39,0.57),window);
	float sheen = 0.5 + 0.5*cos(p.x*0.084 + p.y*0.039 - phase*1.37 + vein*4.3);
	low = mix(low,vec3(0.34,0.30,0.64),0.49*sheen);
	vec3 rgb = mix(low,vec3(0.91,0.98,1.0),light*(0.66+0.34*ridge));
	rgb += vec3(0.62,0.82,1.0) * (gleam*face*0.33 + tip*0.27 + glint*ridge*0.30 + wet_lip(1.0-ice)*0.43);
	return vec4(rgb,clamp(a*(1.13 + 0.55*tip),0.0,1.0));
}

// Only the little quads around the travelling highlights and breath.
vec4 flare(vec2 u) {
	float m = dot(u, u);
	float halo = exp2(-4.5*m) * (1.0 - smoothstep(0.40, 1.0,m));
	float core = exp2(-92.0*m);
	float star = exp2(-74.0*abs(u.x*u.y) - 8.0*m);
	vec3 tint = mix(vec3(0.18,0.65,0.96),vec3(0.96,1.0,1.0),min(1.0,1.26*star + core));
	return vec4(tint, data.a * (0.25*halo + 0.54*star + 0.64*core));
}

// The glass acquires a narrow advancing edge. Lateral spikes spring from
// the six trunks. Their travel time is encoded in G, so they open behind
// their parent, then clear from the centre, leaving the edge to the ferns.
vec4 freeze_glass(vec2 p) {
	float lip = min(min(p.x,frame.x-p.x),frame.w-p.y);
	float title = 1.0-smoothstep(headline.x,headline.x+39.0,p.x);
	float landmark = max(title, smoothstep(frame.x-133.0,frame.x-102.0,p.x));
	float guard = 0.076 + 0.924*smoothstep(28.0,100.0,p.y+12.0*cos(p.x*0.043));
	guard *= 1.0 - 0.86*landmark*(1.0-smoothstep(headline.y,headline.y+40.0,p.y));
	guard = mix(guard,1.0,1.0-smoothstep(5.0,22.0,min(p.x,frame.x-p.x)));
	float mask = smoothstep(2.0,12.0,lip)*smoothstep(4.0,12.0,p.y)*guard;
	if (mask < 0.001) { discard; }
	vec2 d = p-focus;
	vec2 q = vec2(dot(d,wind),dot(d,vec2(-wind.y,wind.x)));
	float distance_from_tip = length(d);
	float slope = distance_from_tip * 0.0081;
	float rough = water_field(p);
	float branch = water_field(p*2.88+33.0);
	float frost = (rough-0.5) + 0.31*(branch-0.5);
	float wave = phase - 0.55 - slope + frost * min(0.57,slope*1.04);
	if (wave < -0.51 || wave > 3.1) { discard; }
	vec2 uv = q * vec2(0.00194,0.00154)+0.5;
	vec3 ice = texture(corona,uv).rgb;
	vec3 fine = texture(crystal_map,p * vec2(0.0040,0.0037) + wind*0.14).rgb;
	float vein = ice.g / max(0.018,ice.r);
	float plate = ice.b / max(0.018,ice.r);
	float light = fine.b / max(0.09,fine.r);
	float behind = smoothstep(-0.02,0.09,wave);
	float retain = 1.0 - smoothstep(0.20+0.46*slope,1.02+0.72*slope,wave);
	float arrived = wave + 0.17 + slope*0.49 - 1.52*vein;
	float dendrite = ice.r * smoothstep(-0.05,0.20,arrived);
	float edge = sparkle(wave * 4.7);
	float line = sparkle(wave * 22.0) * (0.46 + 0.6*branch);
	float glint = sparkle((arrived-0.115)*2.9) * dendrite;
	float petal = behind * fine.r * smoothstep(0.2,0.61,rough);
	float veil = behind * (0.16 + 0.42*rough + 0.39*petal) * smoothstep(0.12,0.87,branch);
	float keep = 1.0-local_thaw(p,frost*31.0);
	float alpha = clamp(0.79*dendrite + 0.51*petal + 0.34*veil + 0.49*edge + 0.61*line,0.0,0.94);
	float over_stone = 0.49 + 0.51*smoothstep(14.0,109.0,distance_from_tip);
	vec3 fog = mix(vec3(0.06,0.27,0.46),vec3(0.40,0.74,0.83),rough);
	vec3 needles = mix(vec3(0.12,0.48,0.63),vec3(0.93,0.98,1.0),plate*0.84+light*0.37);
	vec3 colour = mix(fog,needles,min(1.0,dendrite*1.5+petal*0.53));
	colour += vec3(0.43,0.74,0.91)*(0.39*edge + 0.97*line + 0.87*glint);
	return vec4(colour,alpha*mask*keep*retain*over_stone);
}

vec4 melt_lip(vec2 p, vec4 warm) {
	if (warm.w < 1.0 || p.y > frame.w - 0.5 || p.y < 51.0 || bevel_distance(p) < 3.0) { discard; }
	float r = length(p-warm.xy);
	float fog = water_field(p);
	float wet = eroded(p,warm,25.0*(fog-0.5));
	if (wet < 0.01) { discard; }
	float lip = wet_lip(wet);
	float beads = water_field(6.7*p+81.7);
	float caustic = smoothstep(0.49,0.71,beads) * 0.96 + 0.14;
	float spec = sparkle((wet-0.72)*8.5) * caustic;
	float fringe = lip * smoothstep(0.47,0.78,texture(crystal_map,p*0.0061).r+0.29*beads);
	float striae = smoothstep(0.49,0.76,water_field(p * vec2(4.4,1.59)));
	float wetness = (0.05+0.12*striae)*smoothstep(4.0,53.0,r);
	vec3 colour = mix(vec3(0.035,0.17,0.23),vec3(0.39,0.64,0.70),0.44*caustic + 0.49*striae);
	colour += vec3(0.8,0.94,1.0)*spec;
	colour += vec3(0.33,0.61,0.73)*fringe;
	float alpha = wetness*wet+0.27*lip*caustic+0.34*spec+0.38*fringe;
	return vec4(colour,alpha*smoothstep(5.0,37.0,warm.w));
}

// Ice rosettes at the ends of selected branches. Cold returning to a
// reservoir of meltwater also starts a flower at the drop's actual site.
vec4 flower(vec2 p, vec2 uv) {
	if (p.y > frame.w+1.5 || p.y < 51.0 || bevel_distance(p) < 1.0) { discard; }
	vec4 c = texture(corona,uv);
	float aura = textureLod(corona,uv,5.6).r;
	float vein = c.g / max(0.02,c.r);
	float face = c.b / max(0.02,c.r);
	float elapsed = phase - 6.0*data.r - 3.0*data.g*vein;
	float formed = smoothstep(-0.025,0.11,elapsed);
	float frozen = 1.0 - melt_at(p, (vein-0.42)*8.0);
	if (data.b > 0.5) { frozen *= 1.0-smoothstep(1.64,3.8,phase); }
	float bright = sparkle(3.2*(elapsed-0.13));
	float glints = sparkle(sin(phase*1.67 + p.x*0.037 - p.y*0.016 + 1.17*face)*2.1);
	vec3 rgb = mix(vec3(0.15,0.46,0.61),vec3(0.93,0.97,1.0),clamp(face + 0.18*c.a,0.0,1.0));
	rgb += vec3(0.65,0.85,1.0)*(0.5*bright + 0.68*glints*c.r + 0.4*wet_lip(1.0-frozen));
	float a = 0.25*aura + c.r*(1.1+0.34*bright);
	if (data.b > 0.5) {
		// Freeze the water in place before the ice grows out of it.
		// The hairline front and the milky bead clear into a crystal.
		float radius = length((uv-0.5)*vec2(1.1,0.8));
		float bead = (1.0-smoothstep(0.033,0.062,radius))*(1.0-smoothstep(0.27,0.88,phase));
		float t = phase-data.r*6.0-radius*1.35+(c.a-0.5)*0.26;
		float race = sparkle(t*7.9)*smoothstep(0.0,0.17,phase);
		float mist = smoothstep(0.27,0.73,c.a)*smoothstep(0.0,0.13,t)*(1.0-smoothstep(0.23,0.95,t));
		float feathering = 1.0-smoothstep(0.26,0.48,radius);
		float lens = bead+feathering*(race*0.74+mist*0.41);
		rgb = mix(rgb,vec3(0.62,0.89,1.0),min(1.0,lens));
		formed = max(formed,min(1.0,lens*2.6));
		a += lens;
	}
	return vec4(rgb,min(1.0,a)*data.a*frozen*formed*smoothstep(51.0,75.0,p.y));
}

void fragment() {
	vec2 p = sheet;
	if (UV.x < 3.5) {
		float d = bevel_distance(p);
		float grain = ice_noise(floor(p * 1.27));
		if (UV.x < 1.5) {
			COLOR = silver(p,d,grain);
		} else {
			COLOR = feather(p,d,grain,UV);
		}
	} else if (UV.x < 5.5) {
		COLOR = flare(vec2(UV.x-4.0, UV.y) * 2.0 - 1.0);
	} else if (UV.x < 7.5) {
		COLOR = freeze_glass(p);
	} else if (UV.x < 11.5) {
		COLOR = melt_lip(p, UV.x < 9.5 ? heat_a : heat_b);
	} else {
		COLOR = flower(p, vec2(UV.x-12.0,UV.y));
	}
}
