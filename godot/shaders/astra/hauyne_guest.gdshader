shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform bool sheets;
uniform sampler2D veins : repeat_enable, filter_linear_mipmap;

void fragment() {
    vec4 texture_data = texture(veins,UV);
    vec4 slip = texture(veins,UV*vec2(4.5,0.41));
    float crack = texture_data.a;
    float strata = slip.b;
    vec3 n = normalize(NORMAL+vec3(texture_data.rg-0.5,0.0)*0.12);
    float facing = abs(dot(n,VIEW));
    if (sheets) {
        float open = smoothstep(0.01,0.83,UV2.x);
        vec3 amber = mix(vec3(0.121,0.051,0.019),vec3(0.42,0.23,0.072),COLOR.r);
        vec3 foil = amber*(0.78+0.38*texture_data.b+0.28*COLOR.g);
        float splits = smoothstep(0.49,0.99,UV2.y);
        float edge = 0.21+0.49*UV2.y+0.29*splits;
        ALBEDO = foil*(0.45+0.55*open)*mix(edge,1.0,COLOR.b)*(1.0-0.59*crack);
        METALLIC = mix(0.36,0.55,COLOR.b);
        ROUGHNESS = 0.35+0.27*(1.0-COLOR.b)+0.085*texture_data.g;
        SPECULAR = 0.26;
    } else {
        float rim = smoothstep(0.61,0.96,UV2.x);
        float growth = 0.72+0.35*strata+0.22*texture_data.b+0.15*rim;
        vec3 ivory = mix(vec3(0.35,0.261,0.161),vec3(0.62,0.594,0.501),COLOR.r);
        float age = 0.42+0.58*smoothstep(-0.74,0.76,UV2.x);
        ALBEDO = ivory*growth*age*(1.0-0.42*crack);
        EMISSION = vec3(0.066,0.057,0.045)*age*(0.73-facing*0.51);
        ROUGHNESS = 0.35+0.14*COLOR.b+0.14*strata;
        SPECULAR = 0.23;
    }
    NORMAL = n;
}
