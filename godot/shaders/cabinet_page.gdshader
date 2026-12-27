shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

// A leaf of the field guide: UV.x from the spine to the fore-edge, UV.y
// from the foot to the head. turn 0 lies on the right, 1 on the left. In
// between the fore-edge trails behind the hand (CabinetBook).
uniform sampler2D recto : filter_linear_mipmap, repeat_disable;
uniform sampler2D verso : filter_linear_mipmap, repeat_disable;
uniform float turn = 0.0;
uniform float lift = 0.0;
varying float shade;
varying vec3 world;

void vertex() {
	float u = UV.x;
	float a = PI*turn;
	float c = cos(a);
	float s = sin(a);
	float len = .355*u;
	float k = -1.25*s/.355;
	vec2 p = abs(k) < .02 ? len*vec2(c,s)
		: vec2(sin(a+k*len)-s, c-cos(a+k*len))/k;
	float rest = .042+.033*(1.-exp(-u*16.))-.026*u*u+.003*u*UV.y;
	VERTEX = vec3(.006*c+p.x, p.y+mix(.046,rest,c*c)+lift, -(.03+.41*UV.y));
	shade = 1.-.30*s;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	bool left = turn > .5;
	vec2 at = vec2(left ? 1.-UV.x : UV.x, 1.-UV.y);
	vec3 ink = (left ? texture(verso,at) : texture(recto,at)).rgb;
	float fold = mix(.52,1.,smoothstep(-.02,.17,UV.x))*(1.-.10*smoothstep(.82,1.,UV.x));
	vec3 warm = night == MOON ? vec3(.82,.78,.72) : vec3(.93,.79,.60);
	ALBEDO = cabinet_linear(ink*warm*fold*shade*(.86+.10*UV.y)*wick_pulse(TIME,.7)*sqrt(cabinet_out(world)));
}
