shader_type canvas_item;
// The painted lap's disc coming alive (Lapidary): a rect over the painted disc's ellipse. mode 0 (a light laid on): light running
// round the steel — a few bright scratches and the lamp's long glint turning with the disc, its fine grooves
// shimmering; mode 1 (laid over): the wet slurry of the stone's dust, darker where the stone grinds (contact) and
// spreading while it grinds (wet).
uniform int mode = 0;
uniform float spin = 0.0;       // the disc's angle, radians
uniform float wet = 0.0;        // 0..1 the slurry
uniform vec2 contact = vec2(0.0, 0.2);   // where the stone touches, in the ellipse's unit circle
uniform float glint = 1.0;

float h(float x) { return fract(sin(x * 91.7) * 43758.5); }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float edge = smoothstep(1.0, 0.94, r) * smoothstep(0.06, 0.12, r);
	float a = atan(p.y, p.x) - spin;
	if (mode == 0) {
		float s = 0.0;
		for (int i = 0; i < 7; i++) {
			float ai = h(float(i) + 0.7) * 6.2832;
			float da = abs(mod(a - ai + 3.1416, 6.2832) - 3.1416);
			float r0 = 0.25 + 0.6 * h(float(i) * 2.3);
			s += (1.0 - smoothstep(0.0, 0.025, da)) * smoothstep(0.25, 0.0, abs(r - r0)) * (0.4 + 0.6 * h(float(i) * 5.1));
		}
		// the lamp's glint: a bright arc fixed in space (top left), the grooves shimmering under it
		float ga = atan(p.y, p.x);
		float lamp = exp(-pow((ga + 2.3) * 2.2, 2.0)) * smoothstep(0.35, 0.85, r);
		float grooves = 0.5 + 0.5 * sin(r * 120.0 + a * 0.0 + sin(a * 3.0) * 0.4);
		float k = clamp(s * 0.35 + lamp * (0.22 + 0.14 * grooves) * glint, 0.0, 1.0) * edge;
		COLOR = vec4(1.0, 0.92, 0.76, k);
	} else {
		// slurry: a grey-brown ring of paste and water dragged round the disc from where the stone touches
		float rc = length(contact);
		float ring = exp(-pow((r - rc) * 7.0, 2.0));
		float ac = atan(contact.y, contact.x);
		float behind = mod(ac - atan(p.y, p.x) + 6.2832, 6.2832);
		float trail = exp(-behind * 0.9);
		float spot = exp(-dot(p - contact, p - contact) * 30.0);
		float k = clamp(ring * (0.25 + 0.75 * trail) + spot, 0.0, 1.0) * wet;
		float streaks = 0.7 + 0.3 * sin(a * 40.0 + r * 9.0);
		COLOR = vec4(vec3(0.16, 0.13, 0.11), k * 0.55 * streaks * edge);
	}
}
