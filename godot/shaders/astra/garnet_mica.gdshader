shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform vec4 shelf;
uniform vec4 cores[8];
uniform float phase;
uniform bool limonite;
varying vec3 site;
varying float contact;
varying flat vec3 u;
varying flat vec3 v;

void vertex() {
    site = strata*VERTEX;
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    u = normalize(m*vec3(1.0,0.0,0.38));
    v = normalize(m*vec3(0.0,1.0,-0.84));
    contact = 1.0;
    for (int i=0; i<8; ++i) {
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
    float grain = clamp(0.06+0.48*dust+plate.g*1.94+0.72*(grit.x-0.5),0.12,1.79)*COLOR.r;
    float rough = 0.67;
    float ao = (0.17+0.83*contact)*(0.41+0.59*smoothstep(-0.49,-0.01,site.y));
    vec3 color;
    float shine;
    float metal;
    float gloss;
    vec3 emission = vec3(0);
    if (kind==0) {
        color = mix(vec3(0.018,0.023,0.036),vec3(0.12,0.078,0.049),COLOR.g);
        shine = 0.13;
        metal = 0.16;
        gloss = 0.43;
    } else if (kind==1) {
        color = mix(vec3(0.156,0.179,0.203),vec3(0.295,0.217,0.127),COLOR.g);
        shine = 0.17;
        metal = 0.23;
        gloss = 0.48;
    } else if (kind==2) {
        color = mix(vec3(0.14,0.153,0.17),vec3(0.36,0.32,0.26),COLOR.g);
        shine = 0.14;
        metal = 0.03;
        gloss = 0.62;
        emission = color*0.063*face;
    } else if (kind==6) {
        // Cold quartz terminations over smoky bases. Only the faces
        // turned toward a studio window catch the white reflection.
        vec3 r = reflect(-VIEW,NORMAL);
        float sky = smoothstep(0.52,0.94,r.y-0.35*r.x);
        vec3 foot = mix(vec3(0.041,0.019,0.014),vec3(0.087,0.079,0.072),COLOR.g);
        vec3 cap = mix(vec3(0.208,0.169,0.104),vec3(0.494,0.503,0.53),COLOR.b);
        color = mix(foot,cap,face*COLOR.r);
        grain = 0.34+COLOR.r*0.53;
        ao = 0.74;
        rough = 0.066;
        shine = 0.41;
        gloss = 0.25;
        metal = 0.13;
        emission = color*(0.094+0.78*sky)*face;
    } else if (kind==7) {
        vec3 r = reflect(-VIEW,NORMAL);
        float sky = smoothstep(-0.49,0.87,r.y-0.42*r.x);
        float patina = smoothstep(0.31,0.82,COLOR.g*0.53+0.29*dust+plate.r*0.29);
        float wire = smoothstep(0.77,0.99,face);
        float window = smoothstep(0.81,0.97,dot(r,vec3(-0.68,0.62,0.39)));
        float tarnish = smoothstep(0.12,0.87,abs(dot(NORMAL,VIEW))+0.17*(dust-0.5));
        color = mix(vec3(0.85,0.89,0.98),vec3(0.33,0.244,0.17),patina*0.73);
        color *= 0.38+0.57*tarnish+0.19*wire;
        grain = 0.72+0.68*COLOR.r;
        ao = 0.67+0.26*contact;
        rough = 0.21;
        shine = 0.64;
        gloss = 0.20+0.17*patina;
        metal = 0.89;
        emission = color*(0.049+0.51*sky+window*0.98+wire*0.19)*(0.51+0.68*COLOR.b);
    } else {
        float height = COLOR.b;
        float side = COLOR.g;
        float core = smoothstep(0.0,0.44,min(side,1.0-side));
        // Striae run parallel to a blade, across the cleavage of a rose.
        vec2 cleavage = kind==4 ? vec2(height,side) : vec2(side,height);
        vec2 coords = cleavage*vec2(0.066,0.009)+COLOR.r;
        float streak = texture(stone,coords).r;
        vec2 furrow = texture(relief,coords*1.61).rg;
        float line = clamp(0.29+streak*1.81+0.54*(furrow.x-0.5),0.21,1.44);
        grit = mix(grit,furrow,0.74);
        rough = 0.29;
        ao = (0.21+0.79*contact)*smoothstep(-0.10,0.78,height);
        grain = 0.17+0.39*line+0.41*plate.g;
        if (kind==3) {
            vec3 indigo = mix(vec3(0.011,0.024,0.067),vec3(0.036,0.12,0.21),COLOR.r);
            vec3 edge = vec3(0.12,0.23,0.32)*(0.36+0.54*height);
            color = mix(edge,indigo,0.37+0.62*core)*line;
            color += vec3(0.065,0.091,0.11)*smoothstep(0.79,1.0,height)*line;
            shine = 0.32;
            metal = 0.16;
            gloss = 0.27;
            emission = color*(0.12+height*0.29);
        } else if (kind==4) {
            vec3 shade = mix(vec3(0.099,0.044,0.014),vec3(0.38,0.25,0.13),COLOR.r);
            color = mix(shade,vec3(0.43,0.33,0.19),smoothstep(0.81,0.95,height+0.06*furrow.y)*0.66);
            color *= (0.17+0.69*height+0.31*dust+0.21*line)*(0.48+0.72*line);
            shine = 0.21;
            metal = 0.40;
            gloss = 0.34;
            emission = color*0.125;
        } else {
            vec3 root = vec3(0.069,0.037,0.015);
            color = mix(root,vec3(0.125,0.16,0.18),smoothstep(0.02,0.62,height));
            color = mix(color,vec3(0.506,0.448,0.382),smoothstep(0.47,1.0,height)*COLOR.r);
            shine = 0.26;
            metal = 0.03;
            gloss = 0.31;
            emission = color*height*(0.10+0.17*line);
        }
    }
    vec3 scratch = u*(grit.x-0.5)+v*(grit.y-0.5);
    if (limonite && kind<3) {
        float iron = (1.0-smoothstep(0.05,0.96,contact))*smoothstep(0.13,0.53,plate.g+0.39*dust);
        color = mix(color,vec3(0.31,0.068,0.014),0.75*iron);
        emission += vec3(0.044,0.009,0.002)*iron;
    }
    NORMAL = normalize(NORMAL+(scratch-dot(scratch,NORMAL)*NORMAL)*rough);
    ALBEDO = color*(face*grain*ao)*0.64;
    ROUGHNESS = clamp(gloss+0.19*(dust-0.5)+0.13*(1.0-face),0.14,0.86);
    METALLIC = metal;
    SPECULAR = shine*ao;
    EMISSION = emission*ao;
}
