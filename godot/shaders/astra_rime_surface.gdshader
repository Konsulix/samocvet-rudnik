shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

#include "res://shaders/astra/rime_contact.gdshaderinc"

uniform mat4 from_world;
uniform mat4 casting;
uniform vec2 pane;
uniform mat4 shot_a;
uniform mat4 shot_b;
uniform vec2 window;
uniform vec3 origin;
uniform vec3 middle;
uniform float span = 1.0;
uniform float tilt;
instance uniform float bed = 0.0;
varying vec3 site;
varying vec3 face;
varying vec4 cast_at;
varying vec4 at_a;
varying vec4 at_b;

void vertex() {
	mat4 to_stone = from_world * MODEL_MATRIX;
	vec4 local = to_stone * vec4(VERTEX, 1.0);
	site = local.xyz;
	face = mat3(from_world) * MODEL_NORMAL_MATRIX * NORMAL;
	// Capture where THIS facet was when touched, even after a spin or zoom.
	cast_at = phase < 5.2 ? casting * local : vec4(0.0);
	at_a = heat_a.w > 0.1 ? shot_a * local : vec4(0.0);
	at_b = heat_b.w > 0.1 ? shot_b * local : vec4(0.0);
	VERTEX += NORMAL * (span * 0.0007 / max(0.001, length(to_stone[0].xyz)));
}

vec2 to_card(vec4 clip) {
	return (clip.xy * vec2(0.5,-0.5) / max(clip.w, 0.001) + 0.5) * window;
}

void fragment() {
	vec3 p = (site - middle) / span;
	vec3 n = face * inversesqrt(max(dot(face, face), 0.0001));
	vec3 m = n * n;
	m *= m;
	m = m / max(0.0001, m.x + m.y + m.z);
	// A ridge field anchored in the rotating specimen. Local tangent
	// projections keep the branches legible across steeply turned facets.
	vec3 tex = p * 1.14 + vec3(tilt, 0.45, 0.18 - tilt * 0.29);
	vec3 chip = texture(crystal_map, tex.xy).rgb * m.z
	          + texture(crystal_map, tex.zx + vec2(0.42, 0.75)).rgb * m.y
	          + texture(crystal_map, tex.zy + vec2(0.17, 0.28)).rgb * m.x;
	// Large, angular plates radiate from the crystal crown. A coarser
	// triplanar lace follows the smaller faces. Both turn with the stone.
	vec3 branch = (site-origin) / span;
	vec2 sprout = branch.xy + vec2(-0.31,0.12)*branch.z;
	float spin = 0.92*tilt;
	vec2 axis = vec2(cos(spin),sin(spin));
	vec2 st = vec2(dot(sprout,axis),dot(sprout,vec2(-axis.y,axis.x)));
	vec4 seed = texture(corona,vec2(0.5)+st*vec2(1.71,1.52));
	float germ = 1.0 - smoothstep(0.17,0.37,length(st));
	float path = seed.g / max(seed.r,0.035);
	float vein = chip.g / max(chip.r,0.056);
	float ridge = seed.r * germ;
	float field = water_field((p.xy+p.z*vec2(-0.62,0.18))*287.0);
	float d = length(branch);
	float wave = phase < 5.2 ? front_age(to_card(cast_at)+pane) : 2.0;
	float t = wave + 0.10*(field-0.5) - 0.21*vein;
	float growing = phase - 0.064 - path*0.94 - 0.45*d;
	float crystal = ridge*smoothstep(-0.07,0.10,min(growing,wave));
	float facet = mix(chip.b / max(0.056,chip.r),seed.b / max(seed.r,0.056),crystal);
	float bevel = 0.39*facet + 0.61*chip.r;
	vec2 slope = vec2(dFdx(bevel),dFdy(bevel))*2.4;
	float relief = dot(slope,vec2(-0.65,-0.76))*inversesqrt(1.0+dot(slope,slope));

	// Negative normal curvature on a smooth recess catches snow too.
	// Use a screen-independent radial test on the flat cut faces.
	vec3 dx = dFdx(p);
	vec3 dy = dFdy(p);
	float bend = dot(dFdx(n),dx)+dot(dFdy(n),dy);
	float hollow = smoothstep(0.8,11.0,-bend/max(dot(dx,dx)+dot(dy,dy),0.000001));
	float pocket = 1.0-smoothstep(-0.12,0.09,dot(p,n));
	float deposit = clamp(0.62*smoothstep(0.02,0.86,n.y)+0.33*pocket+0.38*hollow,0.0,1.0);
	float loss = phase-9.46+1.79*p.y+0.59*p.x+0.24*vein+1.03*(field-0.5);
	float thaw = smoothstep(-0.53,0.82,loss);
	vec2 a = footprint(to_card(at_a),heat_a,return_a,vein,field-0.5);
	vec2 b = footprint(to_card(at_b),heat_b,return_b,vein,field-0.5);
	float regrow = max(a.y,b.y);
	float heat = max(a.x,b.x);
	float spread = max(regrow,max(crystal,smoothstep(-0.054,0.18,t)));
	float fern = max(chip.r*1.29*spread,crystal);
	// A brief local whitening just behind the tips, with clear mineral ahead.
	float shock = wave+(field-0.5)*0.085;
	float snap = smoothstep(-0.02,0.07,shock)*(1.0-smoothstep(0.09,0.53,shock));
	float wet = wet_lip(thaw)*(1.0-regrow)*spread;
	float keep = max(1.0-thaw,regrow)*(1.0-heat);
	if ((spread+snap)*keep+wet < 0.001) { discard; }

	float rim = max(0.0,1.0-abs(dot(VIEW,NORMAL)));
	float sky = clamp(0.46+0.44*NORMAL.y-0.28*NORMAL.x+0.11*rim,0.0,1.0);
	float light = clamp(0.54*facet+0.51*sky+0.48*relief+0.13*deposit,0.0,1.0);
	vec3 frost = mix(vec3(0.37,0.43,0.49),vec3(0.98,0.99,1.0),light);
	vec3 color = mix(frost,vec3(0.86,0.90,0.94),snap*0.73);
	// Narrow, view-dependent flashes on individual platelets.
	float reflection = dot(NORMAL,vec3(-0.31,0.53,0.79))+0.12*relief;
	float flash = sparkle((reflection-0.94)*17.0)*smoothstep(0.53,0.82,facet);
	float glint = flash*fern + wet*max(0.0,relief)*sky;
	ALBEDO = color*color + vec3(1.0)*glint*0.89;
	float body = (0.035+0.081*sky+0.13*rim*rim+0.20*deposit*field)*(1.0-0.46*bed);
	float ice = body*spread+(0.39+0.27*deposit)*fern+snap*(0.27+0.19*field);
	ALPHA = clamp(ice*keep+wet*(0.048+0.19*glint)*(1.0-heat),0.0,0.95);
}
