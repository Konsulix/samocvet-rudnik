shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform vec3 sugar_tint;
varying vec3 site;

void vertex() {
    site = VERTEX;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 r = reflect(-VIEW,n);
    float bright = smoothstep(0.15,0.56,r.y) + 0.72*smoothstep(0.74,0.82,-r.x);
    vec3 dust = texture(veils,site.xy*1.14+site.z*vec2(0.25,1.39)).rgb;
    float shade = COLOR.g*(0.39+0.69*COLOR.r)*(0.64+0.36*COLOR.b);
    float hue = UV.y;
    int kind = int(round(UV.x));
    ROUGHNESS = 0.28;
    METALLIC = 0.08;
    SPECULAR = 0.29;
    vec3 tint;
    vec3 light;
    if (kind==7) {
        // Tiny facets enter and leave the light banks as the stone turns.
        float glint = smoothstep(0.93,0.995,dot(r,normalize(vec3(-0.5,0.65,0.52))));
        glint += 0.77*smoothstep(0.92,1.0,dot(r,normalize(vec3(0.8,0.22,0.75))));
        float skim = smoothstep(0.66,0.98,r.y)*hue;
        tint = mix(sugar_tint*0.49,vec3(0.69,0.78,0.96),0.23+0.54*COLOR.r);
        shade = (0.18+0.54*COLOR.g+0.29*COLOR.r)*COLOR.b;
        light = tint*(0.08+0.22*skim)+vec3(1.0,0.97,0.89)*(4.1*glint+0.11*bright*hue);
        ROUGHNESS = 0.17;
        SPECULAR = 0.47;
    } else if (kind==0) {
        tint = mix(vec3(0.147,0.108,0.072),vec3(0.41,0.37,0.31),hue);
        light = vec3(0.041,0.037,0.029)*(0.17+bright);
        ROUGHNESS = 0.39+0.19*dust.g;
    } else if (kind==1 || kind==3) {
        vec3 metal = mix(vec3(0.056,0.043,0.034),vec3(0.133,0.14,0.15),hue);
        if (kind==3) metal = mix(vec3(0.21,0.125,0.049),vec3(0.47,0.34,0.15),hue);
        tint = metal;
        light = metal*(0.05+0.18*bright);
        ROUGHNESS = 0.48+0.17*dust.g;
        METALLIC = 0.58;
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
            vec3 red = mix(vec3(0.069,0.006,0.001),vec3(0.53,0.052,0.009),s);
            tint = red*(0.29+0.73*stroke);
            light = red*(0.11+0.37*stroke+0.19*bright);
            light += vec3(0.78,0.19,0.012)*(0.46*hue*hue+0.061*flank*flank+0.21*stroke*stroke);
            ROUGHNESS = 0.21;
            SPECULAR = 0.18;
        } else {
            vec3 alloy = mix(vec3(0.67,0.19,0.011),vec3(1.0,0.61,0.14),COLOR.r);
            float window = 1.0-smoothstep(0.12,0.23,abs(r.x+0.43));
            tint = alloy;
            shade = 0.94;
            light = alloy*(0.047+0.32*bright+0.75*window)*(0.56+dust.g);
            METALLIC = 0.92;
            ROUGHNESS = 0.19;
        }
    }
    ALBEDO = tint * shade * (0.32+0.70*dust.r);
    EMISSION = light * shade;
}
