shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

#include "res://shaders/astra/rime.gdshaderinc"

uniform mat4 from_world;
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
varying vec4 at_a;
varying vec4 at_b;

void vertex() {
	mat4 to_stone = from_world * MODEL_MATRIX;
	vec4 local = to_stone * vec4(VERTEX, 1.0);
	site = local.xyz;
	face = mat3(from_world) * MODEL_NORMAL_MATRIX * NORMAL;
	// Capture where THIS facet was when touched, even after a spin or zoom.
	at_a = shot_a * local;
	at_b = shot_b * local;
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
	float grain = ice_noise(floor((p.xy+p.z*vec2(0.64,-0.29))*174.0));
	float d = length(branch);
	float t = phase - 0.094 - 2.92*d - 0.48*vein - 0.13*grain + 0.34*(field-0.5);
	float growing = phase - 0.082 - path*0.94 - 0.45*d;
	float crystal = ridge*smoothstep(-0.07,0.10,growing);
	float hairs = clamp(chip.r*1.48,0.0,1.0) * smoothstep(-0.10,0.21,t);
	float fern = max(0.78*hairs,crystal);
	float facet = mix(chip.b / max(0.056,chip.r),seed.b / max(seed.r,0.056),crystal);
	float bevel = 0.57*facet + 0.43*fern;
	// Sloped flanks catch a white reflection on one side and cool shadow
	// on the other. Keep these derivatives outside the discard branches.
	vec2 slope = vec2(dFdx(bevel),dFdy(bevel)) * 2.6;
	float relief = dot(slope,vec2(-0.65,-0.76)) * inversesqrt(1.0+dot(slope,slope));
	float loss = phase - 9.40 + 1.88*p.y + 0.75*p.x + 0.48*vein + 1.79*(field-0.5);
	float natural = smoothstep(-0.31,0.64,loss);
	float rough = (grain-0.5)*2.1 + (vein-0.38)*6.9 + (field-0.5)*22.0;
	float touch = max(eroded(to_card(at_a),heat_a,rough),eroded(to_card(at_b),heat_b,rough));
	float thaw = max(natural,touch);
	float spread = max(crystal,smoothstep(-0.20,0.19,t));
	if (spread < 0.001 || thaw > 0.999) { discard; }
	float rim = pow(max(0.0,1.0-abs(dot(VIEW,NORMAL))),2.1);
	float sky = clamp(0.42+0.41*NORMAL.y-0.39*NORMAL.x+0.17*rim,0.0,1.0);
	float flare = max(sparkle((t-0.10)*2.83),ridge*sparkle((growing-0.085)*3.02));
	float wet = wet_lip(thaw);
	float beam = sparkle(sin(phase*1.8 + tilt*2.0 + dot(p,vec3(3.1,2.1,-1.62)))*3.2);
	float flash = beam * smoothstep(0.64,0.98,grain + 0.30*facet);
	float glints = (0.67*flash + 0.62*flare)*(0.11+fern) + 0.24*wet*(0.43+sky);
	float light = clamp(0.74*facet + 0.46*sky + 0.55*relief,0.0,1.0);
	float sheen = sparkle((field+0.52*sky+relief*0.36-0.9)*4.6);
	vec3 frost = mix(vec3(0.02,0.15,0.27),vec3(0.27,0.73,0.89),clamp(sky+0.31*relief,0.0,1.0));
	vec3 prisms = mix(vec3(0.14,0.31,0.58),vec3(0.99,0.98,1.0),light);
	vec3 color = mix(frost,prisms,fern) + vec3(0.16,0.29,0.39)*(rim+0.72*wet);
	color += vec3(0.56,0.84,0.97)*(0.24*sheen + 0.24*max(0.0,relief));
	ALBEDO = color*color;
	EMISSION = vec3(0.49,0.89,1.0) * glints;
	float body = (0.083+0.12*sky+0.22*rim+0.069*grain+0.08*sheen)*(1.0-0.53*bed);
	ALPHA = clamp(body + 0.68*fern + 0.28*flare + 0.23*wet, 0.0, 0.99) * spread * (1.0-thaw);
}
