shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/cabinet.gdshaderinc"

// Antique cabinet glazing. Reflect the bay, its bars and the ceiling
// lantern in room space. Glints move across the glass with the eye.
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform bool lens = false;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 view = mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 normal = mat3(INV_VIEW_MATRIX)*NORMAL;
	vec3 wave = texture(ripples,UV*.638).rgb-.5;
	vec3 n = cabinet_dir(normal+.021*wave);
	vec3 r = reflect(-view,n);
	float rim = 1.-clamp(abs(dot(n,view)),0.,1.);
	float t = (6.15-world.z)/max(r.z,.12);
	vec3 p = world+t*r;
	vec2 q = p.xy-vec2(0.,1.764);
	float inside = (1.-smoothstep(1.49,1.61,abs(q.x)))*(1.-smoothstep(.95,1.14,abs(q.y)));
	float bars = min(abs(fract(q.x*1.55+.5)-.5),abs(fract(q.y*.727+.5)-.5));
	float blue = inside*smoothstep(.02,.115,bars)*(.55+.35*q.y);
	vec3 lamp = vec3(0.,3.451,0.)-world;
	float warm = 1./(1.+153.*(1.-clamp(dot(r,cabinet_dir(lamp)),0.,1.)));
	vec2 edge = min(UV,1.-UV)*vec2(.64,1.);
	float cut = 1.-smoothstep(.0,.008,min(edge.x,edge.y));
	float streak = abs(UV.x-.76*UV.y+.65*r.x+.19);
	float scratch = (1.-smoothstep(.054,.096,streak))*.4;
	float f = .012+.068*rim*rim+.088*blue+.162*warm*warm+.056*cut+.084*scratch;
	if (lens) f = .135 + rim*rim*.18 + .147*(1.-smoothstep(.0,.154,streak));
	vec3 hue = mix(vec3(.371,.559,.827),vec3(1.,.658,.222),warm);
	ALBEDO = cabinet_linear(hue);
	ALPHA = clamp(f*(.92+wave.x*.59),.0,.38);
}
