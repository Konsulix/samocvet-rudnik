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
	vec2 p = vec2(uv.x*15.,uv.y*5. - t*1.57);
	p.x += .57*sin(p.y*1.3+t*2.35);
	vec2 cell = floor(p);
	float n = hash(cell);
	vec2 d = fract(p) - (.15+.7*vec2(hash(cell-4.9),n));
	d.x *= 1.46;
	float sparks = 1.-smoothstep(.0,.0082,dot(d,d));
	return sparks*smoothstep(.62,.95,n)*smoothstep(.15,.43,uv.y)*(1.-smoothstep(.61,.98,uv.y));
}

void fragment() {
	float t = TIME*(night == STORM ? 1.239 : 1.) + layer*3.79;
	vec2 p = vec2(UV.x*2.-1.,1.-UV.y);
	float y = p.y;
	vec3 billow = texture(draught, vec2(p.x*.357,y*.345-t*.42)).rgb-.5;
	float x = p.x + (billow.r*.31+.083*sin(t*4.2-y*5.7)) * (y+.36);
	vec2 lift = vec2(x*1.24,y*.534-t*.607);
	vec3 curl = texture(draught, lift + billow.gb*.272).rgb-.5;
	float heat = texture(draught, lift*2.69 + vec2(curl.y*.33,t*.476)).r-.5;
	// Each tongue tightens and bends as it rises out of the embers.
	float tongues = cos(x*20.73-1.91*billow.g+2.16*curl.r+.85*sin(t*5.4-y*2.7));
	float body = .895 - 1.07*abs(x) - y*1.29;
	if (night == STORM) body += .146-.115*y;
	// Fresh wood: a fuller root, long torn tongues, blue where the gas burns.
	body += stir*(.17-.05*y);
	float field = body + .67*billow.g+.592*curl.r+.213*heat + (.107+.185*y)*tongues;
	field += .52*(hearth_pulse(TIME)-1.);
	// The tips tear off and rise by themselves.
	float torn = texture(draught,vec2(x*.83+.31,y*.92-t*1.13)).g-.5;
	field -= stir*smoothstep(.34,.92,y)*(.20+1.15*max(0.,torn));
	float flame = smoothstep(-.064,.047,field);
	float rim = exp(-19.0*abs(field));
	float hot = smoothstep(.011,.394,field);
	vec3 color = mix(vec3(.979,.144,.006),vec3(1.,.758,.153),hot);
	color += vec3(.12,.22,.33)*smoothstep(.35,.68,field);
	color += vec3(.30,.17,.03)*stir*smoothstep(.16,.52,field);
	color = mix(color,vec3(.10,.23,.62),.30*min(1.,stir)*(1.-smoothstep(.03,.15,y))*(1.-hot));
	color *= flame + .21*rim;
	color += vec3(.13,.027,.0017)*max(0.,1.+body)*.57;
	color *= smoothstep(.0,.087,y)*(1.-smoothstep(.77,1.,y))*(1.-smoothstep(.72,1.,abs(p.x)));
	if (layer < .5) color += vec3(1.,.407,.032)*cinders(vec2(UV.x,y),t);
	if (night == STORM) {
		color *= vec3(1.12,1.067,1.06);
		if (layer < 1.5) color += vec3(1.,.493,.126)*cinders(vec2(1.-UV.x,y),t*1.29+.47);
	}
	if (stir > .02) color += vec3(1.,.45,.07)*min(1.,stir)*(cinders(vec2(UV.x+.13*layer,y*.93),t*1.13+2.7*layer)+.7*cinders(vec2(1.-UV.x,y*.8),t*.87+5.1));
	ALBEDO = color;
	ALPHA = layer < .5 ? .85 : (layer < 1.5 ? .96 : .57);
}
