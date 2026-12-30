shader_type canvas_item;
// Horizontal section of card_tilt. No reflection of a lamp in the dark.
uniform float tilt;
uniform float persp;
uniform vec2 grow;

void fragment() {
	vec2 q = (UV-0.5)*(1.0+2.0*grow);
	float cs = max(0.0001,cos(tilt));
	float denom = cs-persp*q.x*sin(tilt);
	if (denom<=0.0001) discard;
	vec2 at = q*vec2(1.0,cs)/denom+0.5;
	if (any(greaterThan(abs(at-0.5),vec2(0.5)))) discard;
	vec2 dx = dFdx(at)*0.25;
	vec2 dy = dFdy(at)*0.25;
	vec4 c = texture(TEXTURE,at);
	if (abs(tilt)>0.08) {
		c = (texture(TEXTURE,at+dx+dy)+texture(TEXTURE,at-dx+dy)
			+texture(TEXTURE,at+dx-dy)+texture(TEXTURE,at-dx-dy))*0.25;
	}
	c.rgb *= 1.0-clamp((at.x-0.5)*sin(tilt)*1.6,-0.12,0.12);
	COLOR = c;
}
