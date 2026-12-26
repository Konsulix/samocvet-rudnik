shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

// Back flame, main sheet and the low tongues in front of the logs.
// These intersections and the iron bars supply the occlusion.
uniform sampler2D draught : filter_linear_mipmap, repeat_enable;
uniform float layer = 0.0;

float hash(vec2 p) {
	return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}

float cinders(vec2 uv, float t) {
	vec2 p = vec2(uv.x*12.,uv.y*4. - t*1.7);
	p.x += .57*sin(p.y*1.3+t*2.35);
	vec2 cell = floor(p);
	float n = hash(cell);
	vec2 d = fract(p) - (.15+.7*vec2(hash(cell-4.9),n));
	d.x *= 1.67;
	float sparks = 1.-smoothstep(.0,.017,dot(d,d));
	return sparks*smoothstep(.70,.96,n)*smoothstep(.15,.43,uv.y)*(1.-smoothstep(.59,.98,uv.y));
}

void fragment() {
	float t = TIME + layer*3.79;
	vec2 p = vec2(UV.x*2.-1.,1.-UV.y);
	float y = p.y;
	vec3 billow = texture(draught, vec2(p.x*.357,y*.345-t*.42)).rgb-.5;
	float x = p.x + (billow.r*.32+.071*sin(t*4.7+y*5.2)) * (y+.33);
	vec2 lift = vec2(x*.83,y*.663-t*.826);
	vec3 curl = texture(draught, lift + billow.gb*.272).rgb-.5;
	float heat = texture(draught, lift*2.69 + vec2(curl.y*.33,t*.476)).r-.5;
	float tongues = .25*cos(x*14.75-1.6*billow.g+2.6*curl.r+.75*sin(t*6.4));
	float body = .93 - 1.13*abs(x) - y*1.33;
	float field = body + .72*billow.g+.57*curl.r+.266*heat + tongues*.53;
	field += .52*(hearth_pulse(TIME)-1.);
	float flame = smoothstep(-.108,.059,field);
	float rim = exp(-14.0*abs(field));
	float hot = smoothstep(.016,.41,field);
	vec3 color = mix(vec3(1.,.112,.004),vec3(1.,.72,.094),hot);
	color += vec3(.12,.27,.39)*smoothstep(.35,.68,field);
	color *= flame + .36*rim;
	color += vec3(.17,.032,.0017)*max(0.,1.+body)*.54;
	color *= smoothstep(.0,.087,y)*(1.-smoothstep(.77,1.,y))*(1.-smoothstep(.72,1.,abs(p.x)));
	if (layer < .5) color += vec3(1.,.407,.032)*cinders(vec2(UV.x,y),t);
	ALBEDO = color;
	ALPHA = layer < .5 ? .82 : (layer < 1.5 ? .93 : .61);
}
