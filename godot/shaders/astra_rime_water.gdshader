shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/astra/rime_labels.gdshaderinc"

uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
varying vec4 state; // speed, compression on brass, frozen fraction, remaining water
varying vec2 sheet;
varying vec2 dimensions;

void vertex() {
	sheet = VERTEX;
	state = COLOR;
	vec2 packed = floor((UV+8.0)/16.0);
	dimensions = packed*0.1;
	UV -= packed*16.0;
}

uniform sampler2D lace_map : filter_linear_mipmap, repeat_disable;

// Tiny air pockets in a curved lens. Offset the reflection from the
// dark underside and leave most of the water clear.
float bubbles(vec2 uv, float salt) {
	vec2 cell = floor(uv);
	vec3 h = fract(vec3(cell.xyx+salt)*vec3(0.173,0.138,0.197));
	h += dot(h,h.yzx+17.39);
	h = fract(h.xxy*h.yzz);
	vec2 p = fract(uv)-0.25-h.xy*0.5;
	float r = 0.063+0.11*h.z;
	float shell = 1.0-smoothstep(0.02,0.088,abs(length(p)-r));
	return shell*(0.39-3.8*p.y)*smoothstep(0.31,0.63,h.z);
}

void fragment() {
	vec2 unit = SCREEN_PIXEL_SIZE/max(fwidth(sheet),vec2(0.01));
	float r = max(0.2,dimensions.x);
	float speed = state.b > 0.0 ? 0.0 : state.r;
	float squash = state.g;
	float ice = state.b;
	float wake = -UV.y;
	float taper = smoothstep(0.0,1.56,wake);
	vec2 q = UV / vec2(0.96-0.14*speed+squash*0.74, (1.04+0.4*speed)*(1.0-squash*0.68));
	q.x += 0.047*sin(3.2*q.y+r);
	q.x *= 1.0 + taper*(0.09+0.61*speed);
	float body = length(q)-1.0;
	float bank = UV.x+0.084*sin(wake*2.08)*taper;
	float w = 0.42-0.20*taper+0.095*sin(4.7*wake+r);
	float tail = length(vec2(bank,max(0.0,max(-wake,wake-dimensions.y))))-w;
	float blend = smoothstep(-0.29,0.29,body-tail)*smoothstep(0.33,1.31,dimensions.y);
	float d = mix(body,tail,blend)-0.20*blend*(1.0-blend);
	if (d*r > 2.6) { discard; }

	// The wake is a bank of liquid, retracting into the head as it stops.
	vec2 lens = mix(q,vec2(bank/max(w,0.08),-0.32),blend);
	float edge = smoothstep(-0.31,0.01,d);
	vec2 offset = -lens*(0.60+0.72*edge)+vec2(0.08,-0.14);
	vec3 thru = textureLod(scene,SCREEN_UV+offset*unit*r,0.0).rgb;
	vec3 rgb = thru*(1.06-0.52*edge-0.25*smoothstep(-0.8,0.62,-lens.y));
	vec2 light = vec2(-0.49,-0.87);
	float facing = dot(lens,light);
	float arc = exp2(-12.0*abs(d+0.21))*smoothstep(0.14,0.84,-facing);
	float rim = exp2(-23.0*abs(d+0.086))*(0.21+0.40*abs(facing));
	vec2 z = (lens-light*0.64)*vec2(0.87,1.24);
	float glint = exp2(-48.0*dot(z,z));
	float window = exp2(-14.0*abs(d+0.24))*smoothstep(0.42,0.83,facing);
	rgb += vec3(0.82,0.91,1.0)*(0.071+0.081*edge+0.046*lens.y+arc*0.96+rim+0.51*window);
	rgb += vec3(1.0,0.99,0.95)*glint*1.42;
	if (ice > 0.0) {
		float a = 6.283185*state.r;
		vec2 axis = vec2(cos(a),sin(a));
		// In a puddle the pockets stay round, the cracks stay short.
		vec2 v = mix(q,UV*0.67,squash);
		vec2 u = vec2(dot(v,axis),dot(v,vec2(-axis.y,axis.x)));
		u *= 0.89+0.16*dot(q,q);
		float k = floor(state.r*19.0);
		vec2 tile = vec2(mod(k,2.0),mod(floor(k*0.5),2.0));
		vec2 patch = tile+clamp(0.5+0.48*u,vec2(0.015),vec2(0.985));
		vec3 split = textureLod(lace_map,vec2(0.0,0.5)+patch*vec2(0.125,0.25),0.34).rgb;
		vec2 uv = vec2(0.5,0.0)+fract(u*0.14+state.r)*vec2(0.5,1.0);
		float chips = textureLod(lace_map,uv,1.62).r;
		float fringe = smoothstep(-0.82,-0.05,body);
		float locked = smoothstep(-0.19,0.17,ice*1.29+body+chips*0.24)*smoothstep(0.0,0.23,ice);
		float milk = locked*(0.16+0.23*fringe+0.14*chips+0.09*lens.y);
		float glint_air = bubbles(v*3.1+state.r,23.0*state.r);
		float fissure = 0.48*split.r+0.19*split.b+0.18*chips;
		rgb = mix(rgb,vec3(0.82,0.86,0.90),milk);
		rgb += vec3(0.95,0.98,1.0)*locked*(fissure+0.52*glint_air)*(1.0-0.69*edge);
	}
	float solid = 1.0-smoothstep(-0.45,0.46,d*r);
	float shadow = 0.46*(1.0-smoothstep(0.0,2.52,d*r))*smoothstep(-0.85,0.2,-facing);
	float fade = state.a*(1.0-0.50*blend)*mix(1.0,unlettered(sheet),ice);
	COLOR = vec4(mix(vec3(0.014,0.017,0.022),rgb,solid),max(solid,shadow)*fade);
}
