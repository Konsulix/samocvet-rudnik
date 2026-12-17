shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform vec3 water;
uniform vec3 rim;
varying vec3 site;

void vertex() {
    site = VERTEX;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 r = reflect(-VIEW,n);
    float bright = smoothstep(0.15,0.56,r.y) + 0.72*smoothstep(0.74,0.82,-r.x);
    float facing = max(0.0,dot(n,VIEW));
    vec3 dust = texture(veils,site.xy*1.14+site.z*vec2(0.25,1.39)).rgb;
    float shade = COLOR.g*(0.39+0.69*COLOR.r)*(0.64+0.36*COLOR.b);
    float hue = UV.y;
    int kind = int(round(UV.x));
    ROUGHNESS = 0.28;
    METALLIC = 0.08;
    SPECULAR = 0.29;
    vec3 tint;
    vec3 light;
    if (kind==0) {
        tint = mix(vec3(0.15,0.11,0.083),vec3(0.35,0.33,0.29),hue);
        light = vec3(0.056,0.060,0.074)*(0.24+bright);
    } else if (kind==1 || kind==3) {
        vec3 metal = mix(vec3(0.12,0.095,0.106),vec3(0.28,0.29,0.36),hue);
        if (kind==3) metal = mix(vec3(0.68,0.31,0.064),vec3(0.89,0.58,0.21),hue);
        tint = metal;
        light = metal*(0.015+0.42*bright);
        ROUGHNESS = 0.29+0.14*dust.g;
        METALLIC = 0.93;
    } else {
        vec3 glass = mix(rim,water,0.12+0.79*hue);
        tint = glass*0.13;
        light = glass*(0.056+0.19*bright+0.18*facing*dust.g)
            + vec3(0.21,0.25,0.29)*(bright*0.21+0.29*(1.0-facing));
        ROUGHNESS = 0.17;
    }
    ALBEDO = tint * shade * (0.32+0.70*dust.r);
    EMISSION = light * shade;
}
