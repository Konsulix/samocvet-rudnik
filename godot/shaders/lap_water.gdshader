shader_type spatial;
// Water on the lapidary's wheel (Lapidary).
// mode 1 — a falling drop or a splash droplet: clear, a bright fresnel edge and a glint.
// mode 0 — where a drop met the turning steel: a flat quad lying on the disc (parented to it, so it is carried round).
//   The disc ran on under the drop, so the water lies as a wet smear drawn out along the disc's motion (+x of the quad,
//   from the impact at x = 0.25 of the quad towards its far end), widening and thinning as it goes; the film is dark
//   (wet steel) with a thin bright meniscus along its edge; it spreads out and dries.
// mode 2 — the soft shadow under the stone.
// mode 3 — the wet track a drop leaves: the disc turns fast, so the water is carried round as an arc on the drop's
//   radius, running from the impact the way the steel turns (a whole ring in about a second), thinner the farther it
//   has been carried, then drying. A quad over the whole disc (not turning), polar coordinates.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform int mode = 0;
// Mode 4 is a single film shared by the working lap and its swarf.
uniform vec2 contact = vec2(0.0);
uniform vec3 powder : source_color;
uniform float pressure = 0.0;
uniform float spin = 0.0;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform vec4 deposits[36];
uniform int drop_count = 0;
varying vec2 disc;
uniform float strike = 0.0;
uniform float age = 0.0;        // 0..1 over the splash's life
uniform float seed = 0.0;
uniform float dark = 0.5;       // the shadow's strength (mode 2)
uniform float ring_r = 0.6;     // mode 3: the track's radius (of the disc's)
uniform float ang0 = 0.0;       // where the drop fell (radians, in the quad's x/y)
uniform float spin_dir = 1.0;   // which way the steel carries it
uniform float run = 0.0;        // radians the water has been carried

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	disc = VERTEX.xz*2.0;
}

void fragment() {
	if (mode == 6) {
		// Moving pieces of the parent crystal with sharp, unpolished lips.
		if (!FRONT_FACING) discard;
		vec3 n = normalize(NORMAL);
		vec3 r = reflect(-VIEW,n);
		float light = max(0.0,dot(n,normalize(vec3(-0.74,0.64,0.39))));
		float hot = smoothstep(0.78,0.99,dot(r,normalize(vec3(-0.6,0.7,0.42))));
		float edge = 1.0-smoothstep(0.0,0.085,min(UV.y, min(UV.x-0.5*UV.y,1.0-UV.x-0.5*UV.y)));
		ALBEDO = powder*(0.095 + 1.18*light) + vec3(1.0,0.92,0.78)*(hot*2.7 + edge*(0.065+0.25*light));
		ALPHA = 0.98;
	} else if (mode == 1) {
		if (!FRONT_FACING) discard;
		vec3 n = normalize(NORMAL);
		vec3 r = reflect(-VIEW,n);
		float f = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.0);
		float glint = smoothstep(0.82,0.98,dot(r,normalize(vec3(-0.74,0.6,0.31))));
		float window = smoothstep(0.65,0.98,dot(r,normalize(vec3(0.66,0.29,-0.26))));
		float heel = smoothstep(0.45,0.83,-n.y)*smoothstep(0.25,0.81,n.z);
		ALBEDO = vec3(0.022,0.038,0.055) + vec3(0.51,0.72,1.0)*(f+window+heel)
			+ vec3(2.4,1.78,1.08)*glint;
		ALPHA = clamp(0.37 + 0.6*f + glint + window*0.59+heel*0.4,0.0,1.0);
	} else if (mode == 2) {
		// A soft contact core surrounded by reflected colour on wet steel.
		vec2 p = disc;
		float r = length(p);
		float caustic = 1.0 - smoothstep(0.0,0.19,abs(r-0.62+0.07*sin(8.0*p.x+spin)));
		float broken = 0.47 + 0.32*sin(p.x*18.0 + p.y*7.0 - spin) + 0.21*sin(p.y*34.0);
		vec3 hue = mix(powder,vec3(0.68,0.8,1.0),0.18);
		ALBEDO = vec3(0.009,0.009,0.018) + hue * (0.028 + caustic * broken * 0.28);
		ALPHA = dark * (1.0 - smoothstep(0.13, 1.0, r));
	} else if (mode == 4) {
		vec2 p = disc;
		float r = length(p);
		if (r > 0.996 || r < 0.145) discard;
		float a = atan(p.y,p.x);
		float phase = a - spin;
		float texture_a = sin(phase*3.0 + r*22.0) + 0.6*cos(phase*5.0 - r*57.0);
		float roll = r + texture_a*0.003;
		float grain = 0.5 + 0.5 * sin(roll*332.0 + phase*2.0);
		float lamp = pow(max(dot(p/r,vec2(-0.75,0.66)),0.0),19.0);
		float rim = pow(max(dot(p/r,vec2(0.94,0.34)),0.0),32.0);
		float pool = smoothstep(0.18,0.48,r) * (1.0-smoothstep(0.91,0.996,r));
		float glass = smoothstep(0.43,0.51,roll) - smoothstep(0.83,0.865,roll);
		float slit = 1.0 - smoothstep(0.0,0.013,abs(roll-0.842));
		vec3 steel = vec3(0.012,0.023,0.039);
		steel += (vec3(1.0,0.68,0.31)*lamp + vec3(0.35,0.64,1.0)*rim) *
			(0.135 + grain*0.055 + 0.065*texture_a + slit*0.48);
		float opacity = 0.14 + glass*0.18 + slit*0.17;
		// Drag all deposits with the lap. The outer lip creeps away
		// from the spindle. Long fibres stretch along the direction of spin.
		vec2 local = vec2(cos(phase),sin(phase))*r;
		vec4 fleck = texture(grit,local*1.77);
		vec4 flow = texture(grit,vec2(cos(phase)*0.27+sin(phase)*0.32,r*2.15+0.006*texture_a));
		float grit_r = r + 0.019*(fleck.b-0.42) + 0.024*(flow.b-0.46);
		float slurry = 0.0;
		float fill = 0.0;
		for (int i = 0; i < drop_count; i++) {
			vec4 spot = deposits[i];
			vec2 radius = normalize(spot.xy);
			vec2 axis = vec2(radius.y,-radius.x);
			vec2 d = local - spot.xy;
			float elapsed = spot.z;
			float tangential = dot(axis,d) - 0.047*elapsed;
			float radial = dot(radius,d) + grit_r-r - 0.046*elapsed*elapsed;
			vec2 width = vec2(0.091+elapsed*0.16,0.026+0.03*spot.w+0.024*elapsed);
			vec2 offset = vec2(tangential,radial)/width;
			float mask = (1.0-smoothstep(0.03,1.4,dot(offset,offset)));
			float fade = 1.0-smoothstep(0.14,1.46,elapsed);
			slurry = max(slurry,mask*fade);
			fill += mask*fade*spot.w;
		}
		float paste = clamp(0.49*flow.b + 0.38*fleck.b + 0.24*flow.g + grain*0.12,0.0,1.0);
		float lip = 1.0-smoothstep(0.022,0.15,abs(slurry-0.33));
		float glint = smoothstep(0.58,0.73,flow.g+0.21*(fleck.r-0.5));
		float wet = smoothstep(0.02,0.86,slurry*(0.39 + 0.87*paste));
		vec3 dust = mix(powder,vec3(0.76,0.83,0.91),0.49)*(0.032+paste*paste*0.44);
		dust += vec3(1.0,0.9,0.79)*(0.085*min(1.0,fill) + 0.38*glint)*paste;
		steel = mix(steel,dust,wet) + vec3(0.68,0.84,1.0)*lip*(0.026+glint*0.38+0.19*fleck.a);
		opacity += lip*0.36;
		vec2 delta = p-contact;
		float hot = exp(-dot(delta,delta)*77.0) * pressure;
		vec3 light = mix(vec3(1.0,0.13,0.023),vec3(0.52,0.81,1.0),step(0.5,strike));
		light = mix(light,vec3(1.0,0.61,0.16),step(0.99,strike));
		ALBEDO = max(steel,vec3(0.0)) + light * hot * (0.54 + grain*0.23);
		ALPHA = clamp(pool * (opacity + wet + hot),0.0,0.96);
	} else if (mode == 3) {
		vec2 p = disc;
		float r = length(p);
		float a = atan(p.y, p.x);
		// how far round from the impact, the way the disc turns (0 .. 2pi)
		float s = mod((a - ang0) * spin_dir + 6.2832, 6.2832);
		// the running front: no straight cut — a thin ragged tongue fading out, the water ahead of it in beads
		float jag = 0.35 * (n2(vec2(r * 40.0, seed)) - 0.5) + 0.25 * (n2(vec2(r * 110.0, seed + 3.0)) - 0.5);
		float to_front = run - s + jag;
		float carried = smoothstep(0.0, 0.6, to_front) * (1.0 - s / 6.2832 * 0.7);
		float tip = smoothstep(0.0, 0.9, to_front);                       // the arc narrows into its tongue
		float wid = mix(0.018, 0.04, smoothstep(0.0, 0.4, age)) * (0.8 + 0.4 * n2(vec2(a * 6.0, seed))) * mix(0.35, 1.0, tip);
		float band = 1.0 - smoothstep(wid * 0.4, wid, abs(r - ring_r));
		float dry = 1.0 - smoothstep(0.35, 1.0, age);
		// a fresh splash at the impact itself
		vec2 imp = vec2(cos(ang0), sin(ang0)) * ring_r;
		float spot = (1.0 - smoothstep(0.0, 0.06, length(p - imp))) * (1.0 - smoothstep(0.0, 0.25, age));
		float edge = smoothstep(wid * 0.5, wid * 0.85, abs(r - ring_r)) * band;
		float film = clamp(band * carried + spot, 0.0, 1.0) * dry;
		float front = length(p-imp)-age*1.04;
		float ripple = (1.0-smoothstep(0.001,0.012,abs(front)))*(1.0-smoothstep(0.0,0.105,age));
		float lip = n2(vec2(p.x*52.0,p.y*47.0));
		ALBEDO = mix(vec3(0.012,0.03,0.06),vec3(0.75,0.86,1.0),edge*(0.34+0.67*lip)+ripple);
		ALPHA = min(0.92,film*0.64+ripple*0.58);
	} else {
		// the smear: along x from the impact (x0) it runs out to a length growing with age; its half-width grows
		// slowly along it and with age; ragged by noise
		float x0 = 0.18;
		float len = mix(0.1, 0.78, smoothstep(0.0, 0.35, age));
		float u = (UV.x - x0) / len;                 // 0 at the impact .. 1 at the smear's end
		float y = UV.y * 2.0 - 1.0;
		float w = mix(0.16, 0.34, clamp(u, 0.0, 1.0)) * (0.8 + 0.3 * smoothstep(0.0, 0.5, age));
		w *= 0.85 + 0.3 * n2(vec2(UV.x * 9.0, seed));
		// a rounded head at the impact, a tapering tail
		float along = smoothstep(-0.12, 0.05, u) * (1.0 - smoothstep(0.7, 1.05, u));
		float across = 1.0 - smoothstep(w * 0.55, w, abs(y + 0.08 * sin(u * 3.0 + seed)));
		float inside = along * across;
		// the meniscus: a thin bright line along the edge of the film
		float edge = smoothstep(w * 0.55, w * 0.78, abs(y)) * across * along;
		float dry = 1.0 - smoothstep(0.55, 1.0, age);
		float film = inside * (0.55 - 0.25 * clamp(u, 0.0, 1.0)) * dry;
		float hl = edge * 0.85 * dry;
		ALBEDO = mix(vec3(0.03, 0.035, 0.04), vec3(0.88, 0.93, 0.97), clamp(hl / max(film + hl, 0.001), 0.0, 1.0));
		ALPHA = clamp(film + hl, 0.0, 1.0);
	}
}
