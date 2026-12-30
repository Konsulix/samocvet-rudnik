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

// Fold the six sectors onto the positive x axis. Each arm splits twice.
// The heart crystallises before the forks, inside the refracting lens.
float star(vec2 u, float ice) {
	vec2 q = abs(u);
	if (q.y > 0.57735*q.x) {
		q = vec2(dot(q,vec2(0.5,0.866)),abs(dot(q,vec2(0.866,-0.5))));
	}
	float arm = max(q.y-0.049, q.x-0.85);
	float forks = min(abs(q.x-0.39-0.58*q.y),abs(q.x-0.63-0.58*q.y));
	float fork = max(forks-0.041,q.y-0.23+0.21*(q.x-0.4));
	float d = min(arm,fork);
	return (1.0-smoothstep(-0.02,0.046,d))*smoothstep(length(u)-0.02,length(u)+0.23,ice*1.16);
}

void fragment() {
	vec2 unit = SCREEN_PIXEL_SIZE/max(fwidth(sheet),vec2(0.01));
	float r = max(0.2,dimensions.x);
	float speed = state.r;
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
		float milk = ice*(0.25+0.32*edge+0.09*lens.y);
		float a = r*1.3;
		vec2 axis = vec2(cos(a),sin(a));
		vec2 u = vec2(dot(q,axis),dot(q,vec2(-axis.y,axis.x)));
		rgb = mix(rgb,vec3(0.87,0.92,0.96),milk);
		rgb += vec3(0.94,0.98,1.0)*star(u,ice);
	}
	float solid = 1.0-smoothstep(-0.45,0.46,d*r);
	float shadow = 0.46*(1.0-smoothstep(0.0,2.52,d*r))*smoothstep(-0.85,0.2,-facing);
	float fade = state.a*(1.0-0.50*blend)*mix(1.0,unlettered(sheet),ice);
	COLOR = vec4(mix(vec3(0.014,0.017,0.022),rgb,solid),max(solid,shadow)*fade);
}
