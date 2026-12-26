shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform bool sheets;
uniform sampler2D veins : repeat_enable, filter_linear_mipmap;

void fragment() {
    vec4 texture_data = texture(veins,UV);
    vec4 slip = texture(veins,UV*vec2(4.5,0.41));
    float crack = texture_data.a;
    float strata = slip.b;
    vec3 n = normalize(NORMAL+vec3(texture_data.rg-0.5,0.0)*0.224);
    float facing = abs(dot(n,VIEW));
    if (sheets) {
        float open = smoothstep(0.01,0.83,UV2.x);
        vec3 amber = mix(vec3(0.075,0.039,0.015),vec3(0.27,0.159,0.064),COLOR.r);
        float patina = smoothstep(0.19,0.79,texture_data.b+0.41*(strata-0.49));
        vec3 foil = amber*(0.34+0.91*patina+0.46*COLOR.g);
        float splits = smoothstep(0.49,0.99,UV2.y);
        float edge = 0.21+0.49*UV2.y+0.29*splits;
        ALBEDO = foil*(0.37+0.63*open)*mix(edge,1.0,COLOR.b)*(1.0-0.67*crack);
        METALLIC = mix(0.18,0.39,COLOR.b);
        ROUGHNESS = 0.46+0.13*(1.0-COLOR.b)+0.12*texture_data.g;
        SPECULAR = 0.16;
    } else {
        float rim = smoothstep(0.61,0.96,UV2.x);
        float growth = 0.37+0.56*strata+0.48*texture_data.b+0.062*rim;
        vec3 ivory = mix(vec3(0.24,0.163,0.093),vec3(0.43,0.394,0.318),COLOR.r);
        float age = 0.27+0.73*smoothstep(-0.60,0.69,UV2.x);
        float stain = smoothstep(0.15,0.74,0.59-UV2.x*0.38-strata+0.42*crack);
        ALBEDO = mix(ivory,vec3(0.153,0.074,0.041),stain)*growth*age*(1.0-0.64*crack);
        EMISSION = vec3(0.042,0.032,0.021)*age*(0.73-facing*0.51);
        ROUGHNESS = 0.35+0.14*COLOR.b+0.14*strata;
        SPECULAR = 0.23;
    }
    NORMAL = n;
}
