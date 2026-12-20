shader_type spatial;
render_mode cull_disabled;

uniform float softness;

void fragment() {
    float rise = smoothstep(0.02,0.86,UV.x);
    vec3 silk = pow(COLOR.rgb,vec3(2.2));
    float light = 0.68+0.32*UV.y;
    float rim = 1.0-abs(dot(NORMAL,VIEW));
    vec3 tip = mix(silk,sqrt(silk),0.42*rise);
    ALBEDO = tip*light*mix(0.19,1.0,rise);
    ROUGHNESS = 0.22+0.43*softness+0.08*UV.y;
    METALLIC = 0.36*(1.0-softness);
    EMISSION = tip*rise*(0.064+0.14*softness+0.24*rim*rim);
}
