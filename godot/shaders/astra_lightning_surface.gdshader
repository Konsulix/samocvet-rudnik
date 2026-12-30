shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

// A second pass on the actual facets. Keep depth testing on, including
// inside the sockets and between the teeth. Adjacent meshes sample a
// common electric field in the rotating specimen's coordinates.
uniform mat4 to_stone;
uniform vec3 centre;
uniform float extent = 1.0;
uniform float salt;
uniform float charge;
uniform float front;
uniform vec3 outlet;
uniform float ignition;
uniform float clock_s;
uniform vec3 tone_deep;
uniform vec3 tone_mid;
uniform vec3 tone_core;
uniform vec3 tone_glow;
uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
instance uniform float relief = 0.0;

varying vec3 site;
varying float plate;

void vertex() {
	site = ((to_stone * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centre) / max(extent, 0.0001);
	plate = CUSTOM1.x;
	VERTEX += NORMAL * (0.00019 * extent / max(length(MODEL_MATRIX[0].xyz), 0.0001));
}

// An antialiased white filament, its coloured sleeve and scattered light.
vec3 filament(float d, float width) {
	float px = clamp(fwidth(d), 0.0008, 0.024);
	float r = abs(d) / width;
	float aa = px / width;
	return vec3(1.0 - smoothstep(0.0006, 0.0019 + aa * 0.67, r),
		exp2(-r * 188.0), exp2(-r * 48.0)) * min(1.0, 0.006 / aa);
}

void fragment() {
	vec3 p = site;
	vec2 uv = vec2(p.x + 0.51*p.z, p.y - 0.68*p.z) + salt;
	vec4 grain = textureLod(fields, uv * 0.66, 2.45);
	vec4 fine = textureLod(fields, uv * 2.89, 2.1);
	float warp = 0.158*(grain.r-0.5) + 0.037*(fine.r-0.5);
	warp += 0.013*(abs(fract(p.y*11.0 + p.z*4.3 + salt)-0.5)-0.25);
	float wave = 1.0 - smoothstep(0.0, 0.21, abs(p.y+0.5 - front));
	float phase = clock_s*3.1 + p.y*7.0 - 4.0*p.z + salt*TAU;
	float pulse = 0.5 + 0.5*sin(phase);
	float power = min(1.0, charge*0.49);
	float width = 1.06 + 0.25*wave + 0.54*power;

	// Two wandering fault planes intersect the relief. Secondary branches
	// diverge from the same zero crossing, then dwindle into the surface.
	float fissure = p.x + 0.29*p.y + 0.18*p.z + warp;
	float crosscut = p.y - 0.59*p.x - 0.35*p.z + 0.69*warp;
	float root = p.y - 0.12 + 0.20*p.z;
	float twig = fissure - root*0.91 + root*0.35*(grain.a-0.5);
	vec3 arc = filament(fissure, width) * (0.54 + 0.46*pulse);
	arc = max(arc, filament(crosscut, width*0.78) * (0.86 - 0.58*pulse + power*0.23));
	arc = max(arc, filament(twig, width*0.62) * (1.0 - smoothstep(0.06, 0.32, abs(root))));
	float near_arc = 1.0 - smoothstep(0.01, 0.18, min(abs(fissure), abs(crosscut)));
	float pool = ignition * exp2(-length(p-outlet)*23.0);
	float spur = crosscut + 0.82*fissure + warp*0.31;
	float tip = 1.0 - smoothstep(0.01, 0.19, abs(fissure));
	arc = max(arc, filament(spur, width*0.54) * tip * (pulse + 0.27*wave));
	if (relief == 1.0) {
		// Scan channels: ambient exposure, ridge, mineral contact.
		// Follow the lip of each hollow, down to the enamel and jaw.
		float tooth = UV.y;
		float socket = COLOR.r - 0.42 + 0.19*(COLOR.g-0.5) + 0.38*warp;
		float crest = COLOR.b - 0.21 + 0.25*warp;
		float rim = 1.0 - smoothstep(0.06, 0.31, abs(socket));
		float beat = 0.58 + 0.30*cos(phase + p.x*5.0) + 0.28*power;
		arc = max(arc, filament(socket*0.081, width*0.71) * beat);
		arc = max(arc, filament(crest*0.105, width*0.58) * (0.43 + 0.46*wave));
		pool += (rim*0.20 + 0.14*tooth + 0.13*(1.0-smoothstep(0.11,0.41,COLOR.r))) * beat;
	} else if (relief == 2.0) {
		// Hematite stores the radial growth coordinate on each plate.
		arc = max(arc, filament((plate-0.946)*0.087, width*0.63) *
			(0.29 + 0.66*near_arc + power*0.48) * (0.68 + 0.32*cos(phase + COLOR.r*14.0)));
	} else if (relief == 3.0) {
		// Native gold's growth coordinate starts at the rolled edge and
		// runs down the triangular terraces. Wires have no terraces.
		float seam = UV.x - 0.103 + 0.41*warp;
		float lip = smoothstep(0.0, 0.055, UV.x) * (0.51 + 0.41*sin(phase + 8.0*p.x));
		arc = max(arc, filament(seam*0.13, width*0.73) * lip * (0.25 + 0.68*near_arc + power*0.31));
	}
	float flicker = 0.91 + 0.09*sin(floor(clock_s*13.0)*3.81 + 42.0*p.y);
	float energy = (0.91 + 0.82*wave + 1.02*power) * flicker;
	if (relief < 0.0) energy *= 0.39 + 0.26*power;
	float wire = clamp(arc.x*energy, 0.0, 1.0);
	float aura = arc.y*0.73 + arc.z*0.38 + pool;
	ALBEDO = mix(mix(tone_deep, tone_mid, min(1.0, aura*1.35)), tone_core, wire);
	EMISSION = energy * (tone_glow*arc.x*1.8 + tone_mid*aura);
	ALPHA = min(1.0, wire + (arc.y*1.22 + 0.31*arc.z + pool)*energy);
}
