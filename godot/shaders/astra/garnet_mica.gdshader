shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform vec4 shelf;
uniform vec4 cores[12];
uniform float phase;
uniform vec3 extinction;
varying vec3 site;
varying float contact;

void vertex() {
    site = strata*VERTEX;
    contact = 1.0;
    for (int i=0; i<12; ++i) {
        vec4 c = cores[i];
        if (c.w<=0.0) break;
        float reach = length(c.xyz-VERTEX)/c.w;
        contact = min(contact,smoothstep(0.66,1.22,reach));
    }
}

void fragment() {
    int kind = int(round(UV.x));
    float face = UV.y;
    vec2 p = vec2(site.x+0.38*site.z,site.y-0.84*site.z)+phase;
    vec3 plate = texture(stone,p*vec2(1.43,2.4)).rgb;
    float dust = texture(relief,p*2.7).g;
    float grain = (0.32+0.37*dust+plate.g*1.41)*COLOR.r;
    float ao = (0.17+0.83*contact)*(0.41+0.59*smoothstep(-0.49,-0.01,site.y));
    vec3 color;
    float shine;
    float metal;
    float gloss;
    vec3 emission = vec3(0);
    if (kind==0) {
        color = mix(vec3(0.018,0.023,0.036),vec3(0.12,0.078,0.049),COLOR.g);
        shine = 0.41;
        metal = 0.48;
        gloss = 0.33;
    } else if (kind==1) {
        color = mix(vec3(0.34,0.391,0.42),vec3(0.62,0.45,0.26),COLOR.g);
        shine = 0.42;
        metal = 0.54;
        gloss = 0.37;
    } else if (kind==2) {
        color = mix(vec3(0.42,0.395,0.34),vec3(0.77,0.71,0.58),COLOR.g);
        shine = 0.24;
        metal = 0.03;
        gloss = 0.62;
        emission = color*0.063*face;
    } else {
        vec3 n = normalize(NORMAL);
        float slant = clamp(dot(n,VIEW),0.0,1.0);
        float thickness = (0.69+COLOR.r*0.49+UV.y*5.0)*(0.59+slant*0.44);
        color = exp2(-extinction*thickness);
        float back = max(0.0,dot(n,vec3(-0.46,0.83,0.23)));
        emission = color*(0.058+0.29*back);
        shine = 0.38;
        metal = 0.17;
        gloss = 0.22;
        grain = 0.41;
        face = 1.0;
    }
    ALBEDO = color*(face*grain*ao);
    ROUGHNESS = clamp(gloss+0.19*(dust-0.5)+0.13*(1.0-face),0.14,0.86);
    METALLIC = metal;
    SPECULAR = shine*ao;
    EMISSION = emission*ao;
}
