shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform vec4 shelf;
uniform vec4 cores[8];
uniform float phase;
uniform bool limonite;
uniform vec3 reflected_glass;
varying vec3 site;
varying float contact;
varying vec3 neighbour;
varying flat vec3 u;
varying flat vec3 v;

void vertex() {
    site = strata*VERTEX;
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    u = normalize(m*vec3(1.0,0.0,0.38));
    v = normalize(m*vec3(0.0,1.0,-0.84));
    contact = 1.0;
    neighbour = vec3(0.0);
    float nearest = 5.0;
    for (int i=0; i<8; ++i) {
        vec4 c = cores[i];
        if (c.w<=0.0) break;
        float reach = length(c.xyz-VERTEX)/c.w;
        contact = min(contact,smoothstep(0.66,1.22,reach));
        if (UV.x>6.5 && reach<nearest) {
            nearest = reach;
            neighbour = (c.xyz-VERTEX)/c.w;
        }
    }
    if (UV.x>6.5) {
        neighbour = mat3(MODELVIEW_MATRIX)*neighbour/length(MODELVIEW_MATRIX[0].xyz);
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
        // Native silver. Each curved ridge reflects the same warm key,
        // blue rim and roof as the garnet. Dark gaps between the lights
        // travel along the threads when the specimen turns.
        float wire = step(0.94,face);
        vec2 pits = texture(relief,p*5.17).rg;
        float oxide = 0.34*COLOR.g+0.24*dust+plate.g*0.46+0.25*pits.y+0.18*(grit.x-0.5);
        float bare = smoothstep(0.067,0.83,COLOR.a+0.17*COLOR.b-0.29*oxide);
        float polish = bare*(1.0-0.64*smoothstep(0.51,0.87,oxide));
        vec3 dent = u*(grit.x-0.5)+v*(grit.y-0.5);
        rough = 0.39-0.23*polish;
        dent += 0.79*(u*(pits.y-0.5)+v*(pits.x-0.5));
        vec3 n = normalize(NORMAL+(dent-NORMAL*dot(dent,NORMAL))*rough);
        vec3 r = reflect(-VIEW,n);
        float blur = 0.14+0.16*(1.0-polish)+0.05*wire;
        float key = smoothstep(0.83-blur,0.94,dot(r,vec3(-0.68,0.62,0.39)))
                  * (1.0-smoothstep(0.11,0.11+blur,abs(0.497*r.x+0.867*r.z)));
        float rim = smoothstep(0.73-blur,0.93,dot(r,vec3(0.92,0.30,-0.25)))
                  * (1.0-smoothstep(0.08,0.08+blur,abs(0.262*r.x+0.965*r.z)));
        float roof = smoothstep(0.69-blur,0.96,dot(r,vec3(0.08,0.93,-0.36)));
        float card = smoothstep(0.77-blur,0.98,dot(r,vec3(0.73,-0.22,0.647)));
        float horizon = 1.0-smoothstep(0.035,0.055+blur,abs(r.y+0.16*r.x+0.14));
        vec3 lamps = vec3(1.0,0.93,0.79)*(key*2.67+card*0.38)
                   + vec3(0.72,0.87,1.0)*(rim*1.39+roof*0.63+horizon*0.21);
        vec3 sky = vec3(0.021,0.026,0.038)*(0.69+5.9*smoothstep(0.12,0.81,r.y));
        // A broad dark band where the nearest garnet interrupts the
        // sky. The vector is in units of that crystal's outer radius.
        float along = dot(neighbour,r);
        vec3 miss = neighbour-r*along;
        float glass = (1.0-smoothstep(0.23,0.81,dot(miss,miss)))*smoothstep(0.27,0.77,along);
        vec3 bounce = reflected_glass*(0.12+0.31*polish)+vec3(0.021,0.016,0.02);
        vec3 reflection = mix(lamps+sky,bounce,glass*0.91);
        vec3 silver = mix(vec3(0.29,0.16,0.088),vec3(1.0,0.979,0.93),polish);
        color = silver*(0.084+0.15*polish)*(1.0-0.31*glass);
        grain = 0.69+0.26*COLOR.r;
        ao = 0.57+0.43*contact;
        shine = 0.48;
        gloss = 0.46-0.28*polish;
        metal = 1.0;
        emission = silver*reflection*(0.052+polish*(0.94-0.26*wire));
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
