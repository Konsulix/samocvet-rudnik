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
    } else if (kind==2) {
        vec3 glass = mix(rim,water,0.12+0.79*hue);
        tint = glass*0.13;
        light = glass*(0.056+0.19*bright+0.18*facing*dust.g)
            + vec3(0.21,0.25,0.29)*(bright*0.21+0.29*(1.0-facing));
        ROUGHNESS = 0.17;
    } else {
        float s = COLOR.b;
        float ac = COLOR.g;
        float flank = abs(ac-0.5)*2.0;
        float stroke = texture(veils,vec2(ac*0.48+COLOR.r, s*0.039)).g;
        float bloom = smoothstep(0.06,0.87,s);
        shade = (0.32+0.72*bloom)*(0.55+0.61*COLOR.r);
        if (kind==4) {
            vec3 tip = mix(vec3(0.36,0.52,0.71),vec3(0.84,0.62,0.38),COLOR.r);
            tint = mix(vec3(0.115,0.068,0.14),tip,bloom)*(0.36+stroke*0.81);
            float band = smoothstep(0.53,0.85,dust.r+0.5*(s-0.65));
            light = tip*((0.041+0.088*bright)+0.21*flank*flank+0.13*hue+0.21*band);
            ROUGHNESS = 0.28+0.14*stroke;
        } else if (kind==5) {
            vec3 red = mix(vec3(0.082,0.0007,0.0001),vec3(0.87,0.029,0.001),s);
            tint = red*(0.31+0.74*stroke);
            light = red*(0.18+0.45*stroke+0.22*bright);
            light += vec3(1.0,0.22,0.004)*(0.75*hue*hue+0.096*flank*flank+0.29*stroke*stroke);
            ROUGHNESS = 0.16;
            SPECULAR = 0.18;
        } else {
            vec3 alloy = mix(vec3(0.67,0.19,0.011),vec3(1.0,0.61,0.14),COLOR.r);
            float window = 1.0-smoothstep(0.12,0.23,abs(r.x+0.43));
            tint = alloy;
            shade = 0.94;
            light = alloy*(0.059+0.47*bright+0.96*window)*(0.62+dust.g);
            METALLIC = 0.92;
            ROUGHNESS = 0.19;
        }
    }
    ALBEDO = tint * shade * (0.32+0.70*dust.r);
    EMISSION = light * shade;
}
