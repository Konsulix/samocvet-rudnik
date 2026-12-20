shader_type spatial;
render_mode cull_disabled;

uniform float softness;
uniform float lamp = 0.0;

void fragment() {
    float rise = smoothstep(0.02,0.86,UV.x);
    vec3 silk = pow(COLOR.rgb,vec3(2.2));
    float light = 0.39+0.61*UV.y;
    float rim = 1.0-abs(dot(NORMAL,VIEW));
    vec3 tip = mix(silk,sqrt(silk),0.42*rise);
    tip *= mix(vec3(1.0),vec3(1.14,0.83,0.72),lamp);
    ALBEDO = tip*light*mix(0.09,1.0,rise);
    ROUGHNESS = 0.22+0.43*softness+0.08*UV.y;
    SPECULAR = 0.19+0.24*rise;
    METALLIC = 0.36*(1.0-softness);
    EMISSION = tip*rise*(0.055+0.11*softness+0.17*rim*rim);
}
