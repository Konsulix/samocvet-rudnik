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
    vec3 plate = texture(stone,p*vec2(1.07,1.93)).rgb;
    vec2 grit = texture(relief,p*1.68).rg;
    float dust = grit.y;
    float grain = clamp(0.11+0.53*dust+plate.g*1.71+0.56*(grit.x-0.5),0.17,1.79)*COLOR.r;
    float ao = (0.17+0.83*contact)*(0.41+0.59*smoothstep(-0.49,-0.01,site.y));
    vec3 color;
    float shine;
    float metal;
    float gloss;
    vec3 emission = vec3(0);
    if (kind==0) {
        color = mix(vec3(0.018,0.023,0.036),vec3(0.12,0.078,0.049),COLOR.g);
        shine = 0.18;
        metal = 0.22;
        gloss = 0.39;
    } else if (kind==1) {
        color = mix(vec3(0.156,0.179,0.203),vec3(0.295,0.217,0.127),COLOR.g);
        shine = 0.20;
        metal = 0.35;
        gloss = 0.44;
    } else if (kind==2) {
        color = mix(vec3(0.14,0.153,0.17),vec3(0.36,0.32,0.26),COLOR.g);
        shine = 0.14;
        metal = 0.03;
        gloss = 0.62;
        emission = color*0.063*face;
    } else if (kind==3) {
        vec3 n = normalize(NORMAL);
        float slant = clamp(dot(n,VIEW),0.0,1.0);
        float thickness = (0.93+COLOR.r*0.65+UV.y*7.0)*(0.63+slant*0.48);
        color = exp2(-extinction*thickness);
        float back = max(0.0,dot(n,vec3(-0.46,0.83,0.23)));
        emission = color*(0.026+0.16*back);
        shine = 0.23;
        metal = 0.09;
        gloss = 0.27;
        grain = 0.19;
        face = 1.0;
    } else {
        float height = COLOR.b;
        float side = COLOR.g;
        float core = smoothstep(0.0,0.44,min(side,1.0-side));
        float streak = texture(stone,vec2(side*0.83,height*0.042)+COLOR.r).r;
        float line = 0.55+streak*1.25+0.12*grit.y;
        ao = (0.32+0.68*contact)*smoothstep(-0.19,0.62,height);
        grain = 0.36+0.47*line+0.22*plate.g;
        if (kind==4) {
            vec3 indigo = mix(vec3(0.008,0.047,0.098),vec3(0.046,0.19,0.32),COLOR.r);
            vec3 edge = vec3(0.16,0.31,0.42)*(0.42+0.46*height);
            color = mix(edge,indigo,0.37+0.62*core)*line;
            color += vec3(0.065,0.091,0.11)*smoothstep(0.79,1.0,height)*line;
            shine = 0.32;
            metal = 0.16;
            gloss = 0.27;
            emission = color*(0.14+height*0.34);
        } else if (kind==5) {
            vec3 shade = mix(vec3(0.19,0.081,0.032),vec3(0.48,0.35,0.19),COLOR.r);
            color = mix(shade,vec3(0.57,0.49,0.33),smoothstep(0.81,0.95,height)*0.82);
            color *= 0.21+0.71*height+0.19*dust;
            shine = 0.29;
            metal = 0.52;
            gloss = 0.29;
            emission = color*0.081;
        } else {
            vec3 root = vec3(0.15,0.092,0.047);
            color = mix(root,vec3(0.286,0.34,0.39),smoothstep(0.02,0.42,height));
            color = mix(color,vec3(0.64,0.59,0.51),smoothstep(0.44,0.93,height)*COLOR.r);
            shine = 0.26;
            metal = 0.03;
            gloss = 0.31;
            emission = color*height*(0.14+0.18*line);
        }
    }
    vec3 scratch = vec3(grit-0.5,0.0);
    NORMAL = normalize(NORMAL+(scratch-dot(scratch,NORMAL)*NORMAL)*(kind>=3 ? 0.06 : 0.63));
    ALBEDO = color*(face*grain*ao)*(kind==3 ? 1.0 : 0.64);
    ROUGHNESS = clamp(gloss+0.19*(dust-0.5)+0.13*(1.0-face),0.14,0.86);
    METALLIC = metal;
    SPECULAR = shine*ao;
    EMISSION = emission*ao;
}
