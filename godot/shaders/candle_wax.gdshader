// (9.12) The wax of the candles' altar on the card (CardCandle): ivory, a little glossy — and translucent: near a
// flame it glows from within, warm, most where it is thin (a pillar's hollowed top round its flame, a drip's tip).
// The flames come in the layer's world space; COLOR's red darkens the hollows and the undersides.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 wax_col : source_color = vec3(0.93, 0.86, 0.68);
uniform vec4 flames[16];      // xyz: a flame's place (world), w: how lit
uniform int nf = 0;
uniform float reach = 22.0;
uniform float cold = 0.0;   // (9.12) after the candles' song: their light the colour of the find's crystals
uniform vec3 gem : source_color = vec3(0.55, 0.22, 0.75);
varying vec3 wpos;

float wh(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float wn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(wh(i), wh(i + vec3(1, 0, 0)), f.x), mix(wh(i + vec3(0, 1, 0)), wh(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(wh(i + vec3(0, 0, 1)), wh(i + vec3(1, 0, 1)), f.x), mix(wh(i + vec3(0, 1, 1)), wh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float ao = COLOR.r;
	// (old wax: not one even colour — paler and yellower in patches, a little grime)
	float n = wn(wpos * 0.35) * 0.6 + wn(wpos * 1.3) * 0.4;
	// (9.12: barely a mottle — any grain read as crumpled paper in the dark)
	vec3 col = wax_col * mix(0.95, 1.02, n);
	col = mix(col, col * vec3(1.0, 0.9, 0.7), smoothstep(0.55, 0.9, wn(wpos * 0.12 + 7.0)) * 0.3);
	ALBEDO = col * mix(0.45, 1.0, ao);
	// (wax passes light: lit from behind or from the side, it glows through rather than going grey)
	BACKLIGHT = col * vec3(0.7, 0.5, 0.3);
	// smooth wax: a soft broad sheen, and its edges, thin, let the light through warm
	ROUGHNESS = 0.38;
	SPECULAR = 0.4;
	RIM = 0.35;
	RIM_TINT = 0.85;
	// glowing from within near a flame
	float g = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= nf) break;
		vec4 f = flames[i];
		if (f.w <= 0.01) continue;
		vec3 d = (wpos - f.xyz) / vec3(reach, reach * 1.25, reach);
		g += f.w * exp(-dot(d, d) * 2.0);
	}
	g = 1.0 - exp(-g * 1.3);
	// (9.12: weaker — a big candle near its flame glowed all over, flat, a smeared pale blob)
	EMISSION = mix(mix(vec3(1.0, 0.5, 0.15), gem * 0.7, cold), mix(vec3(1.0, 0.75, 0.4), mix(gem, vec3(1.0), 0.3), cold), g) * g * 0.45 * mix(0.6, 1.0, ao);
	// the well round a burning wick and the thin wall under its lip: the flame shines through the wax there,
	// a deep warm glow (COLOR.g: how much; g: is a flame lit near)
	float well = COLOR.g * smoothstep(0.15, 0.6, g);
	EMISSION += mix(vec3(1.0, 0.62, 0.25), gem, cold) * well * well * 1.2;
}
