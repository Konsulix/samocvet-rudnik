shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/astra/skull_coat.gdshaderinc"

// Packed periodic sediment, cell distance, pores and domain id.
uniform sampler2D pattern : filter_linear_mipmap, repeat_enable;
uniform int kind;
uniform bool partial;
uniform vec3 offset;
uniform float age;
uniform vec3 fault;
uniform bool smoked;
uniform bool brass;
uniform vec3 ore_colour = vec3(0.11,0.047,0.16);
uniform vec4 orbit;
uniform mat3 to_scan;
uniform int echo;
uniform vec3 heart;
varying vec3 local_eye;
varying vec3 site;
varying vec3 axis;

void vertex() {
    site = VERTEX;
    axis = NORMAL;
    local_eye = transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.);
}

vec4 veins(vec3 p, vec3 w) {
    return texture(pattern,p.yz)*w.x + texture(pattern,p.zx)*w.y + texture(pattern,p.xy)*w.z;
}

float panel(vec3 r, vec3 center, vec3 wide, vec2 half_size, float blur) {
    vec2 d = abs(vec2(dot(r,wide),dot(r,cross(center,wide))));
    vec2 f = 1.0-smoothstep(half_size,half_size+blur,d);
    return f.x*f.y*smoothstep(0.1,0.68,dot(r,center));
}

vec3 studio(vec3 r, float rough) {
    float sky = smoothstep(-0.15,0.96,r.y);
    float band = abs(r.y+0.12*r.x+0.15);
    float floor_light = smoothstep(0.2,0.95,-r.y);
    float bounce = 1.0-smoothstep(0.01,rough+0.065,band);
    float key = panel(r,vec3(-0.69,0.46,0.56),vec3(0.63,0.0,0.78),vec2(0.10,0.46),rough);
    float fill = panel(r,vec3(0.92,0.28,-0.27),vec3(-0.28,0.0,-0.96),vec2(0.055,0.6),rough);
    float roof = panel(r,vec3(0.08,0.9,-0.42),vec3(0.98,0.0,0.19),vec2(0.59,0.11),rough);
    float slit = panel(r,vec3(0.37,-0.16,0.92),vec3(0.93,0.0,-0.37),vec2(0.03,0.37),rough);
    return vec3(0.034,0.025,0.026)+sky*vec3(0.67,0.72,0.84)+floor_light*vec3(0.31,0.22,0.20)
        + vec3(1.0,0.92,0.8)*(3.1*key+0.72*slit+0.24*bounce)
        + vec3(0.74,0.83,1.0)*(2.1*fill+1.66*roof);
}

vec3 shade_bone(vec3 n, vec3 pos, vec3 eye, vec4 attr, vec2 uv, float front) {
    // A deeply recessed back wall sees only the warm indirect light.
    if (attr.r < 0.045) return vec3(0.005,0.003,0.004);
    // A lateral view can see through both orbits on thin bird scans.
    // Recess the opposite wall in shadow, switching sides with the viewer.
    float socket_shadow = 0.0;
    if (orbit.w>0.0) {
        vec3 q = to_scan*site;
        vec3 look = to_scan*normalize(local_eye);
        float side = look.x;
        float depth = orbit.x-sign(side)*q.x;
        vec2 mouth = q.yz+look.yz*max(0.0,depth)/max(0.22,abs(side));
        float radius = min(length(mouth-orbit.yz),length(q.yz-orbit.yz))/orbit.w;
        float rim_depth = orbit.x>0.15 ? 0.61 : 1.0;
        float near_wall = smoothstep(0.74,1.59,sign(side)*q.x/(orbit.x*rim_depth));
        float cavity = (1.0-smoothstep(1.13,1.57,radius))*(1.0-near_wall)*smoothstep(0.23,0.67,abs(side));
        // Suppress light on the inward-facing rim as well, even when
        // the eye is shallow relative to the width of the casque.
        float inward = 1.0-smoothstep(-0.15,0.42,sign(side)*(to_scan*axis).x);
        cavity = max(cavity,inward*(1.0-smoothstep(0.94,1.36,radius))*smoothstep(0.33,0.76,abs(side)));
        socket_shadow = cavity;
        if (cavity>0.97) return vec3(0.009,0.006,0.014)*(0.4+attr.r);
        attr.r *= 1.0-0.96*cavity;
    }
    float sky = attr.r;
    float ridge = attr.g;
    float root = attr.b;
    float chip = attr.a;
    vec3 p = site+offset;
    vec3 w = axis*axis;
    w *= w;
    w /= max(0.0001,dot(w,vec3(1.0)));
    vec4 stone = veins(p*0.49,w);
    vec4 grain = veins(p*1.76,w);
    vec4 fine = veins(p*4.84,w);
    float ore = mix(stone.r,grain.r,0.29);
    float pit = smoothstep(0.69,0.91,grain.b);
    float scar = smoothstep(0.1,0.51,chip+0.20*(fine.r-0.5));
    float tooth = uv.y;
    float rim = smoothstep(0.52,0.84,ridge);
    float dirt = clamp((1.0-sky)*0.82+(0.5-ridge)*0.48+(ore-0.42)*0.92+age*0.19,0.0,1.0);
    float fracture = 1.0-smoothstep(0.025,0.065+0.8*fwidth(stone.g),stone.g);
    // A hairline starting on the brow, then a branching failure across
    // the cheek. Project in 3D so it can also enter a tooth or the jaw.
    float split = 0.0;
    if (age>=0.4) {
        float seam = site.x - (offset.z-0.5)*0.43 + 0.32*site.y
                   + 0.12*(stone.r-0.5)+0.066*(grain.r-0.5)+0.013*(fine.b-0.5);
        float fork = seam+0.72*(site.y-0.23)+0.078*(grain.a-0.5);
        float width = 0.001+age*age*0.008;
        float taper = smoothstep(0.10-age,0.34-age,site.y);
        float main_line = 1.0-smoothstep(width,width+0.65*fwidth(seam),abs(seam));
        float branch = 1.0-smoothstep(width*0.51,width+0.63*fwidth(fork),abs(fork));
        split = taper*max(main_line,branch*smoothstep(0.28,0.72,age)*(1.0-smoothstep(0.16,0.27,site.y)));
    }
    float damage = clamp(fracture*smoothstep(0.46,0.71,grain.r+age*0.25)*age+scar,0.0,1.0);
    float border = root+0.52*(grain.r-0.5)+0.13*(fine.a-0.5);
    float bed = smoothstep(0.21,0.60,border)*smoothstep(0.0,0.23,root);
    float lip = smoothstep(0.13,0.28,border)*(1.0-smoothstep(0.28,0.46,border))*smoothstep(0.01,0.21,root);
    float height = 0.075*stone.r + 0.050*grain.r + 0.014*grain.b + 0.011*fine.r - 0.02*damage + lip*0.066 - bed*0.09;
    // The scan supplies the broad front. Individual cells in the same
    // sediment that shades the ivory decide where it breaks into islands.
    float coat = kind==0 ? 0.0 : 1.0;
    if (partial) {
        float reach = front + 0.125*(stone.r-0.5) + 0.076*(grain.r-0.5);
        if (kind>=9 || kind==2 || kind==3) {
            reach += 0.103*fracture + 0.047*split - 0.008;
            reach += 0.024*(fine.b-0.5);
        } else {
            reach += (kind==6 || kind==7 ? 0.127 : 0.071)*(grain.a-0.5);
            reach += 0.049*(fine.a-0.5);
        }
        float aa = clamp(0.52*fwidth(reach),0.008,0.030);
        coat = smoothstep(-aa,aa,reach);
        height += coat*(0.012+0.009*grain.r);
    }
    vec3 cross_x = cross(dFdy(pos),n);
    vec3 cross_y = cross(n,dFdx(pos));
    float det = dot(dFdx(pos),cross_x);
    vec3 grad = (dFdx(height)*cross_x+dFdy(height)*cross_y)*sign(det)/max(1e-8,abs(det));
    n = normalize(n-clamp(grad,vec3(-2.),vec3(2.))*(0.050+0.104*scar+0.064*bed));
    float facing = clamp(dot(n,eye),0.0,1.0);
    float luster = pow(1.0-facing,3.0);
    vec3 r = reflect(-eye,n);
    float key = max(0.0,dot(n,vec3(-0.54,0.67,0.51)));
    float fill = max(0.0,dot(n,vec3(0.84,0.23,0.49)));
    float edge = max(0.0,dot(n,vec3(0.47,0.6,-0.64)));
    vec3 light = vec3(0.10,0.092,0.106)+vec3(1.01,0.91,0.79)*key
        +vec3(0.26,0.32,0.46)*fill+vec3(0.48,0.57,0.83)*edge;
    float occlusion = 0.035+0.965*pow(sky,1.54);
    vec3 bone = mix(vec3(0.78,0.66,0.48),vec3(0.12,0.043,0.015),smoothstep(0.06,0.91,dirt));
    bone = mix(bone,vec3(0.92,0.81,0.69),0.28*tooth+rim*0.19);
    vec3 metal = vec3(0.99,0.53,0.125);
    float cast = 0.0;
    float gloss = 0.043+0.07*tooth;
    float rough = 0.17;
    vec3 body = bone;

    // Common ivory never samples a second optical layer. Each other mineral
    // uses just its own branch and feeds the same contact / occlusion pass.
    int layer = coat>0.0 ? kind : 0;
    if (layer==1) {
        float colorplay = 1.8*ore+0.25*grain.r+0.66*facing+0.8*site.y;
        vec3 spectrum = 0.5+0.5*cos(6.28318*(colorplay+vec3(0.0,0.34,0.67)));
        body = vec3(0.40,0.46,0.52)+spectrum*0.30;
        gloss = 0.34;
        rough = 0.096;
    } else if (layer==2) {
        body = vec3(0.036,0.031,0.047)*(0.48+grain.r);
        // Leaf clings to high spots on the dark ground, even on the
        // shaded side of the skull where the main sheet has worn away.
        float foil = site.x+0.37*site.y+0.41*(grain.r-0.5);
        float flecks = smoothstep(0.64,0.75,ore+0.16*rim+0.11*(grain.a-0.5));
        cast = max(smoothstep(-0.023,0.023,foil),flecks);
        rough = 0.076;
    } else if (layer==3) {
        body = vec3(0.011,0.036,0.047)*(0.21+1.6*ore);
        // Folds through all three projections keep the repairs continuous.
        vec3 line = abs(fract(vec3(dot(p,vec3(2.07,0.75,-0.86)),
            dot(p,vec3(-1.32,2.38,1.04)),dot(p,vec3(0.78,1.06,2.53)))
            +0.21*stone.r+0.095*grain.r)-0.5);
        float weld = min(line.x,min(line.y,line.z));
        cast = 1.0-smoothstep(0.008,0.019+0.66*fwidth(weld),weld);
        metal = vec3(1.0,0.60,0.13)*1.6;
        gloss = 0.16;
        rough = 0.078;
    } else if (layer==4) {
        vec3 inner = reflect(eye,normalize(n+0.41*axis));
        body = mix(vec3(0.014,0.058,0.077),vec3(0.35,0.76,0.85),pow(facing,4.0));
        body *= 0.25+studio(inner,0.095);
        gloss = 0.26+0.61*luster;
        rough = 0.046;
    } else if (layer==5) {
        float t = 40.0*length(site*vec3(0.54,1.0,0.62)+0.25*offset)+4.2*stone.r+grain.r;
        float line = smoothstep(0.67,0.91,sin(t+0.69*sin(t*0.61)))+0.24*sin(4.0*t);
        body = mix(vec3(0.079,0.018,0.008),vec3(0.58,0.16,0.049),0.48+0.44*sin(t*0.41));
        body = mix(body,vec3(0.99,0.72,0.51),clamp(line,0.0,1.0));
        gloss = 0.21;
        rough = 0.066;
    } else if (layer==6) {
        vec3 fire = 0.5+0.5*cos(6.28318*(1.3*stone.a+grain.a*0.64+0.38*facing+vec3(0.,0.33,0.67)));
        body = vec3(0.014,0.064,0.124)+(fire*fire*vec3(0.54,0.67,0.72)+vec3(0.023,0.107,0.156))*smoothstep(0.46,0.72,ore);
        gloss = 0.19;
        rough = 0.086;
    } else if (layer==7) {
        float facets = grain.a+0.37*fine.a;
        metal = vec3(0.80,0.62,0.32)*(0.44+facets);
        r = normalize(r+vec3(grain.a-0.5,fine.a-0.5,grain.r-0.5)*0.59);
        cast = 1.0;
        rough = 0.092;
    } else if (layer==8) {
        float druzy = smoothstep(0.48,0.59,ore+root*0.37);
        body = mix(vec3(0.051,0.039,0.066),ore_colour*vec3(1.264,0.532,1.938)*(0.03+1.7*fine.a),druzy);
        body += 0.37*smoothstep(0.42,0.48,ore)*(1.0-druzy);
        gloss = 0.055+druzy*0.20;
        r = normalize(r+vec3(fine.a-0.5,grain.a-0.5,0.0)*druzy);
    } else if (layer>=9) {
        cast = 1.0;
        rough = 0.064+0.10*dirt;
        if (layer==9) metal = vec3(0.92,0.31,0.15);
        if (layer==10) metal = vec3(0.57,0.62,0.71);
    }
    if (partial && coat<1.0) {
        body = mix(bone,body,coat);
        cast *= coat;
        gloss = mix(0.043+0.07*tooth,gloss,coat);
        rough = mix(0.17,rough,coat);
        r = mix(reflect(-eye,n),r,coat);
    }
    if (uv.x>=0.0) {
        float ring = 0.92+0.08*cos(224.0*uv.x+14.0*grain.r);
        vec3 tip = mix(vec3(0.068,0.026,0.012),vec3(0.74,0.53,0.30),smoothstep(0.06,0.94,uv.x+0.20*ore));
        body = mix(body,tip*ring,1.0-0.68*coat);
        cast = max(cast,smoothstep(0.72,0.75,uv.x+0.16*(grain.r-0.5)));
    }
    vec3 reflections = studio(r,rough);
    vec3 diffuse = body*light+gloss*(0.43+0.72*luster)*reflections+vec3(0.15,0.17,0.22)*luster;
    diffuse *= 0.74+0.29*grain.b+0.24*grain.r-0.47*pit;
    diffuse = mix(diffuse,body*light*vec3(0.46,0.30,0.24),damage*0.89);
    vec3 color = diffuse;
    if (cast>0.0) {
        vec3 patina = kind==9 ? vec3(0.048,0.27,0.21) : vec3(0.058,0.026,0.015);
        vec3 gold = metal*(reflections+(kind==3 ? 0.62 : 0.13)*light)*(0.77+0.38*grain.r)+0.20*luster;
        float oxide = smoothstep(0.56,0.90,dirt+damage*0.44+0.11*pit);
        color = mix(color,mix(gold,patina*light,oxide),cast);
    }
    if (smoked) color *= mix(vec3(0.19,0.10,0.065),vec3(1.0),smoothstep(0.32,0.96,sky-0.18*root));
    if (root>0.01) {
        vec3 ore_body = ore_colour*(0.08+fine.a*1.3)*light;
        if (brass) {
            float groove = sin(493.0*dot(site,vec3(0.61,0.43,-0.73))+4.0*grain.g);
            vec3 rind = vec3(0.82,0.62,0.28)*(reflections+light*0.26);
            float striae = 0.76+0.14*groove+0.35*fine.a;
            ore_body = mix(ore_body,rind*striae,smoothstep(0.21,0.68,grain.r+root*0.23));
        }
        color = mix(color,ore_body+0.09*reflections*pit,bed);
        // A major split runs around the foot, smaller cracks wander
        // outwards along the boundary of the coarser mineral grains.
        float crack = abs(border-0.43);
        float split_rim = 1.0-smoothstep(0.019,0.046+0.44*fwidth(border),crack);
        float veins_out = (1.0-smoothstep(0.027,0.077+0.5*fwidth(stone.g),stone.g));
        float fissure = max(split_rim,veins_out)*smoothstep(0.01,0.17,root);
        float grit = smoothstep(0.39,0.84,fine.a+0.23*grain.b);
        color += lip*grit*(vec3(0.29,0.22,0.20)*light+0.35*reflections);
        color = mix(color,vec3(0.082,0.016,0.108)*light,0.43*lip);
        // Frayed, split ivory between the dark contact and the mantle.
        if (uv.x < -1.5) {
            float flakes = smoothstep(0.03,0.16,root)*(1.0-smoothstep(0.21,0.38,border));
            color = mix(color,vec3(0.96,0.79,0.62)*light*(0.6+0.66*grit),flakes);
        }
        color *= (1.0-0.60*root)*(1.0-0.91*fissure);
    }
    vec3 reach = site-fault;
    float extent = length(reach);
    if (extent<0.56) {
        float seam = reach.x + sign(fault.x)*(-0.49*reach.z+0.21*reach.y)
                   + 0.19*(stone.r-0.5)+0.089*(grain.r-0.5)+0.015*(fine.b-0.5);
        float taper = 1.0-smoothstep(0.23,0.56,extent);
        float line = 1.0-smoothstep(0.005*taper,0.009*taper+0.52*fwidth(seam),abs(seam));
        color = mix(color,vec3(0.026,0.007,0.032),line*taper);
    }
    // Fine: a narrow fresh cut on a visible patch of the scan, with
    // a glancing bright facet on just one side of the groove.
    if (age>0.0 && age<0.4) {
        vec3 q = site-heart;
        float range_fade = 1.0-smoothstep(0.10,0.28,length(q));
        float nick = q.x+0.46*q.y+0.074*(grain.r-0.5)+0.027*(fine.b-0.5)+0.047*(stone.a-0.5);
        float fork = nick-1.11*q.y;
        float aa = max(fwidth(nick)*0.58,0.001);
        float scratch = 1.0-smoothstep(0.003,0.005+aa,abs(nick));
        float spur = 1.0-smoothstep(0.001,0.002+aa,abs(fork));
        split = range_fade*max(scratch,spur*0.94*smoothstep(-0.02,0.02,q.y));
        color += (1.0-smoothstep(0.001,0.004+aa,abs(nick-0.009)))*range_fade*0.61;
        color = mix(color,vec3(0.029,0.009,0.004)*light,split*0.96);
    } else if (age>=0.4) {
        // Cast metal dents and tarnishes, brittle replacements split.
        vec3 core = mix(vec3(0.038,0.016,0.012),vec3(0.115,0.062,0.036),cast);
        color = mix(color,core*light,split*(0.83-0.5*cast));
    }
    color *= occlusion;
    if (echo==0 || root>0.72) return color;
    // The light lives under a shell. Its path is rooted in local space,
    // a tilted view shifts the deep layer more than the shallow one.
    vec3 ray = refract(-normalize(local_eye),normalize(axis),0.66);
    float depth = 0.045+0.085*ore;
    vec3 inner = site + depth*ray;
    float dist = length(inner-heart);
    float skin = (1.0-socket_shadow)*(1.0-smoothstep(0.16,0.70,root))*(1.0-0.60*tooth);
    float transmission = skin*(0.46+0.54*sky)*(1.0-0.46*pit);
    if (echo==1) {
        // The second, weaker beat follows the first out of the marrow.
        float t = fract(TIME*0.49-0.85*dist+offset.x);
        float beat = exp(-79.0*(t-0.26)*(t-0.26))+0.60*exp(-99.0*(t-0.49)*(t-0.49));
        float blood = veins(inner*0.54+offset,w).g;
        float capillary = 1.0-smoothstep(0.035,0.14+fwidth(blood)*0.50,blood);
        float warmth = exp(-4.4*blood)+0.29*(1.0-smoothstep(0.0,0.65,dist));
        float embers = transmission*(0.55+1.23*beat);
        color *= 1.0-0.56*skin*smoothstep(0.12,0.76,warmth+capillary);
        color += embers*(vec3(1.34,0.083,0.009)*warmth+vec3(1.8,0.67,0.093)*capillary);
    } else {
        // A trapped sea. Two wave fronts refract across one another
        // inside the moving waterline. The outside keeps its speculars.
        float tide = sin(1.32*TIME+offset.y*6.28);
        float level = heart.y-0.085+0.105*tide+0.36*ray.x;
        float d = inner.y-level+0.10*(stone.r-0.5)+0.042*sin(16.0*inner.x+TIME);
        float wet = (1.0-smoothstep(-0.035,0.068,d))*skin;
        float foam = 1.0-smoothstep(0.004,0.021+0.50*fwidth(d),abs(d));
        vec3 flow = inner*0.74+0.018*TIME*vec3(0.64,-0.41,0.32);
        float a = veins(flow,w).g;
        float b = veins(flow+ray*0.11+vec3(0.012*TIME,0.,0.),w).g;
        float caustic = exp(-6.0*min(a,b));
        color = mix(color,color*vec3(0.087,0.32,0.55)+vec3(0.002,0.045,0.13)*sky,wet*0.91);
        color += transmission*(wet*vec3(0.035,0.83,1.22)*caustic
                +vec3(0.26,1.16,1.5)*(foam+0.23*exp(-13.0*abs(d))));
    }
    return color;
}

void fragment() {
    vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
    vec4 feathers = vec4(0.0);
    if (UV.x < -1.5) {
        feathers = cover(to_coat*site,n,VIEW,COLOR.r,COLOR.b,UV.x < -2.5,mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX));
    }
    if (feathers.a>0.995) ALBEDO = feathers.rgb;
    else ALBEDO = mix(shade_bone(n,VERTEX,VIEW,COLOR,UV,UV2.x),feathers.rgb,feathers.a);
}
