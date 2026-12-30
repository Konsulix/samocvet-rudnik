shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/astra/display.gdshaderinc"

uniform vec3 tint;
uniform float beat;
uniform bool slate = false;
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

float grain(vec2 p) {
	vec2 c = floor(p);
	vec2 k = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash21(c), hash21(c + vec2(1,0)), k.x),
			mix(hash21(c + vec2(0,1)), hash21(c + vec2(1,1)), k.x), k.y);
}

float lobe(float x) {
	return exp2(-x*x);
}

void fragment() {
	vec2 p = sheet;
	if (slate) {
		// Subpixel capillaries. Only the pressure changes, never the path.
		float x = abs(UV.x);
		float w = UV.y;
		float width = 0.11 + 0.046*w;
		float aa = max(0.002, 0.53*fwidth(UV.x));
		float core = 1.0 - smoothstep(width-aa, width+aa, x);
		float wall = lobe(x*2.9);
		float energy = w * (0.17 + 0.80*beat) * (1.0 - 0.52*smoothstep(41.0, 157.0, p.y));
		vec3 light = tint * (0.48*core + 0.39*wall) + vec3(0.18*core*beat*w);
		COLOR = vec4(light*energy, 0.0);
	} else {
		// Convex lip, recessed dark return and narrow polished arris. The
		// asymmetric highlight leaves the original brass texture visible.
		float d = brass(p);
		float light = grain(p*0.026 + 7.0);
		float tooth = grain(p*0.42);
		float seam = grain(p*0.106);
		float patina = 0.28 + 0.62*light + 0.24*tooth;
		float lip = lobe((d-1.42)*1.21);
		float face = lobe((d-2.45)*0.63);
		float inner = lobe((d-4.05)*1.75);
		float hot = lobe((seam-0.48)*9.4);
		float body = (0.12 + beat*0.88) * patina;
		float gold = (0.3 + 0.7*light) * (lip + inner*0.42);
		vec3 glint = mix(vec3(1.0,0.70,0.32), vec3(1.0,0.92,0.72), lip);
		vec3 energy = tint * body * (0.29*face + 0.37*inner + 0.54*hot*face);
		energy += glint * (0.14 + 0.34*beat) * gold;
		energy += tint * beat * lobe((d-3.0)*0.19) * (0.035 + 0.11*light);
		float shade = body * (0.22*face + 0.41*lobe((d-3.38)*2.42));
		COLOR = vec4(energy, shade);
	}
}
