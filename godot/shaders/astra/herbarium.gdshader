shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D pigment : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_disable, filter_linear_mipmap;
uniform int tissue;

void fragment() {
    vec3 surface = texture(pigment,UV).rgb;
    float soil = smoothstep(0.01,0.37,COLOR.r);
    float shade = mix(0.20,0.94,soil);
    if (tissue == 1) {
        surface *= vec3(0.96,1.03,0.86);
        ROUGHNESS = 0.91;
    } else {
        NORMAL_MAP = texture(relief,UV).rgb;
        NORMAL_MAP_DEPTH = 0.81;
        ROUGHNESS = 0.78;
    }
    vec3 green = mix(vec3(0.71,0.88,0.93),vec3(0.95,0.97,0.77),COLOR.g);
    if (tissue == 0) {
        surface *= vec3(0.45,0.61,0.78);
        shade *= mix(0.68,0.98,COLOR.r);
        shade += 0.13*(1.0-smoothstep(0.05,0.18,surface.g));
    }
    if (tissue == 2) {
        green = mix(vec3(0.75,0.68,0.71),vec3(0.90,0.84,0.84),COLOR.g);
        // Darkened base and under-cap shadow, satin sheen on the cuticle.
        float pale = dot(surface,vec3(0.25,0.62,0.13));
        surface *= vec3(0.68,0.62,0.61)/(1.0+1.08*pale);
        shade *= 0.74+0.21*smoothstep(0.66,0.94,COLOR.r);
        ROUGHNESS = 0.84-0.32*smoothstep(0.74,0.99,COLOR.r);
    }
    ALBEDO = surface*shade*green;
    if (tissue == 2) EMISSION = 0.064*ALBEDO;
    BACKLIGHT = 0.13*ALBEDO;
    SPECULAR = (tissue == 2) ? 0.21 : 0.12;
    RIM = 0.08;
    RIM_TINT = 0.90;
}
