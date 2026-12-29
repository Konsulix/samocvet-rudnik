shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/cinder.gdshaderinc"

varying float group;
varying float order;
varying float heat;
varying float shine;

void vertex() {
	float wing = UV2.x;
	float neck = smoothstep(58.0,113.0,VERTEX.y)*(1.0-smoothstep(26.0,68.0,abs(VERTEX.x)));
	VERTEX.x += 21.0*neck;
	float rank = UV2.y;
	float t = clock.x;
	float alive = phoenix();
	float spread = 0.21+0.79*alive;
	float a = abs(VERTEX.x);
	float flap = sin(t*3.25-0.7*rank-0.007*a);
	float u = UV.y;
	if (wing > 0.5 && wing < 4.5) {
		float wrist = smoothstep(13.0,150.0,a);
		float lift = flap * 0.48+0.56*contact.z;
		VERTEX.y += wrist*(32.0*lift-81.0*(1.0-spread));
		VERTEX.z += wrist*(32.0*flap+38.0*rank);
		VERTEX.x *= 1.0-0.06*flap*wrist;
		VERTEX.y += 3.67*u*sin(4.0*t+u*5.0+rank*7.0);
	} else if (wing < 0.5) {
		VERTEX.x += 23.0*u*sin(2.63*t+rank*3.6+u*7.0);
		VERTEX.y += 14.0*u*cos(1.7*t+u*3.6);
		VERTEX.z -= u*21.0;
	} else {
		VERTEX.y += 2.3*sin(2.2*t+1.6);
	}
	VERTEX.x *= 0.52+0.45*spread;
	VERTEX.y += -101.0*(1.0-alive)+7.3*sin(3.25*t);
	VERTEX.x += (summit.x-175.0)*(0.42-0.37*smoothstep(12.0,145.0,a));
	group = wing;
	order = rank;
	heat = alive;
	shine = flap;
}

void fragment() {
	float u = UV.y;
	float y = abs(UV.x);
	float x = u-0.087*y;
	float ribs = 0.5+0.5*sin(155.0*x+order*284.0);
	float filaments = 0.5+0.5*sin(y*22.0+u*17.0+clock.x*0.79);
	float edge = smoothstep(0.58,1.0,y);
	float cut = y+0.09*smoothstep(0.73,1.0,ribs);
	float vane = 0.59-0.49*u-0.36*edge+0.087*filaments+0.061*ribs;
	float fire = peak(y*6.8)+0.4*peak((y-0.96)*8.0);
	float ember = 0.16*sin(order*7.33+group*1.52+u*3.17-clock.x*1.46);
	float energy = vane+fire*0.4+ember+shine*0.05+contact.z*0.12;
	if (group<0.5) energy -= 0.19;
	vec3 tint = hearth(energy);
	tint += vec3(0.65,0.097,0.013)*smoothstep(0.65,1.0,u);
	if (group>4.5) {
		tint = hearth(0.51+0.14*filaments+0.16*y+0.07*shine);
		if (group>6.5) tint = vec3(1.0,0.35,0.026);
		if (group>7.5) tint = vec3(0.032,0.001,0.003);
		if (group>8.5) tint = vec3(3.0,2.4,1.4);
	}
	ALBEDO = tint;
	float fade = smoothstep(0.04,0.48,heat+0.086*vane-0.14*u);
	ALPHA = (1.0-smoothstep(0.84,1.05,cut))*fade*smoothstep(0.112,0.151,SCREEN_UV.y);
}
