shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform float phase;
uniform vec3 hue;
void fragment() {
    vec2 p = UV*2.0-1.0;
    float r = length(p);
    float d = r-(0.13+0.83*phase*(1.78-0.78*phase));
    float thread = exp2(-95.0*abs(d));
    float dust = pow(abs(sin(atan(p.y,p.x+0.00001)*17.0+phase*3.0)),18.0);
    ALBEDO = (hue+0.52)*thread*1.65+hue*(0.39*exp2(-14.0*abs(d))+dust*exp2(-18.0*abs(d+0.07)));
    ALPHA = (1.0-smoothstep(0.94,1.0,r))*(1.0-smoothstep(0.33,1.0,phase))*smoothstep(0.0,0.08,phase);
}
