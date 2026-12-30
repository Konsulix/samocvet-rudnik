shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D calc : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D breccia : repeat_enable, filter_linear_mipmap;
uniform vec4 flake : source_color;
uniform vec4 patina : source_color;
uniform float seam_seed;
uniform vec4 joints[2];
varying vec3 site;
varying vec3 facet;

void vertex() {
    site = VERTEX;
    facet = NORMAL;
}

vec3 grains(sampler2D source, vec3 p, vec3 a) {
    return texture(source,p.zy).rgb*a.x+texture(source,p.xz).rgb*a.y+texture(source,p.xy).rgb*a.z;
}

void fragment() {
    vec3 n = normalize(facet);
    vec3 a = n*n;
    a *= a;
    a /= dot(a,vec3(1));
    vec3 p = site*1.17+seam_seed;
    vec3 sand = grains(calc,p,a);
    vec3 blocks = grains(breccia,p.yzx*0.69-seam_seed*0.31,a.yzx);
    float rock = clamp(0.35*sand.r+0.65*sand.g,0.0,1.0);
    float age = COLOR.r;
    float crust = smoothstep(0.13,0.81,COLOR.b*0.75+0.63*(1.0-age)+1.62*(rock-0.42)-0.07);
    vec3 tint = mix(flake.rgb,patina.rgb,0.22+0.69*crust);
    float chalk = smoothstep(0.46,0.76,blocks.g+0.38*(rock-0.43));
    tint = mix(tint,flake.rgb,0.61*chalk);
    tint *= clamp(0.76+2.10*(rock-0.36)+2.05*(blocks.g-0.45),0.29,1.42);
    // Two faults in the shell continue through the matrix. Uplifted lips
    // are pale limestone, the split itself collects a darker deposit.
    float dent = (sand.g-0.42)*0.084+(blocks.g-0.47)*0.037;
    vec2 fault = vec2(dot(site,joints[0].xyz)-joints[0].w,dot(site,joints[1].xyz)-joints[1].w)+dent;
    float healed = 1.0-smoothstep(0.34,0.58,rock+0.09*COLOR.b);
    float split = min(abs(fault.x-0.032*dent),abs(fault.y-0.08*(COLOR.b-0.5))+healed*0.036);
    float aa = min(0.019,0.56*fwidth(split));
    float rim = (1.0-smoothstep(0.007,0.026+aa,abs(split-0.056)))*smoothstep(0.35,0.63,blocks.r);
    float cut = 1.0-smoothstep(0.003,0.018+aa,split);
    tint = mix(tint,flake.rgb*0.92,rim*0.54)*(1.0-0.63*cut*(0.39+0.61*smoothstep(0.26,0.58,blocks.g)));
    float band = dot(site,vec3(0.21,0.79,-0.23))+0.084*rock+0.22*COLOR.b+seam_seed;
    float vein = (1.0-smoothstep(0.001,0.011+fwidth(band),abs(fract(band)-0.35)));
    tint = mix(tint,flake.rgb*vec3(1.02,0.94,0.84),0.58*vein*(0.39+chalk));
    // A cold inner layer and a porous, pale seam exposed by the break.
    // Carry pores and cracks through the seam instead of hiding the rock.
    if (COLOR.a>0.0) {
        float grain = clamp(0.96+2.01*(rock-0.44)+2.64*(blocks.g-0.46),0.29,1.34);
        float rim_depth = COLOR.a+0.73*(rock-0.46)+0.87*(blocks.g-0.48);
        float banding = smoothstep(0.36,0.77,rim_depth)*(1.0-0.27*smoothstep(0.77,0.88,rim_depth));
        vec3 interior = vec3(0.074,0.118,0.184)*(0.81+0.53*chalk);
        vec3 seam = mix(vec3(0.28,0.18,0.118),vec3(0.66,0.60,0.48),smoothstep(0.49,0.87,rim_depth));
        vec3 calcite = mix(interior,seam,banding)*grain*(1.0-0.48*cut);
        tint = mix(tint,calcite,0.84*smoothstep(0.04,0.29,COLOR.a));
    }
    vec2 x = texture(relief,p.zy).rg-0.5;
    vec2 y = texture(relief,p.xz).rg-0.5;
    vec2 z = texture(relief,p.xy).rg-0.5;
    vec3 grit = vec3(0,x.y,x.x)*a.x+vec3(y.x,0,y.y)*a.y+vec3(z,0)*a.z;
    vec3 bump = normalize(n+grit*(1.14-0.32*age));
    NORMAL = normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*bump);
    ALBEDO = tint*COLOR.g*0.78;
    SPECULAR = 0.14*COLOR.g;
    ROUGHNESS = 0.84+0.14*crust;
    AO = 0.42+0.58*COLOR.g;
}
