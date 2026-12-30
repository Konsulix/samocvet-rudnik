uniform sampler2D mosaic : repeat_enable, filter_linear_mipmap;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap;
uniform int body;
uniform int pattern;
uniform vec4 salt;
uniform float slope;
uniform float grain = 1.0;
uniform float wear;
uniform vec3 radii = vec3(1);
uniform vec4 cleavage[12];
uniform bool bedded;
uniform sampler2D relief : repeat_disable, filter_linear;
uniform mat3 to_rock;
uniform vec3 seat;
uniform float rock_span;
uniform bool irregular;
uniform bool valves;
uniform bool breaker;
uniform bool on_bone = false;
uniform int cast_kind = 0;
uniform vec3 rostrum;
uniform bool geode = false;
uniform sampler2D thickness : repeat_disable, filter_linear;

varying vec3 site;
varying flat mat3 frame;

#include "res://shaders/astra/opal_fire.gdshaderinc"
#include "res://shaders/astra/opal_swell.gdshaderinc"
#ifdef OPAL_ABYSS
#include "res://shaders/astra/opal_abyss.gdshaderinc"
#endif
#include "res://shaders/astra/opal_eclipse.gdshaderinc"
#include "res://shaders/astra/opal_ground.gdshaderinc"


void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = VERTEX;
    if (breaker) {
        float cycle=surf_clock(TIME);
        vec3 u=normalize(cross(NORMAL,abs(NORMAL.z)>0.88 ? vec3(0,1,0) : vec3(0,0,1)));
        vec3 v=cross(NORMAL,u);
        VERTEX=lift_crest(site,cycle);
        NORMAL=normalize(cross(lift_crest(site+u*0.002,cycle)-VERTEX,
            lift_crest(site+v*0.002,cycle)-VERTEX));
    }
    // The skull branch batches nodules. CUSTOM0 is the point before
    // stamping, CUSTOM1 its unit quaternion in the common surface.
    if (on_bone) {
        site = CUSTOM0.xyz;
        vec4 q = CUSTOM1;
        mat3 cross_q = mat3(vec3(0.0,q.z,-q.y),vec3(-q.z,0.0,q.x),vec3(q.y,-q.x,0.0));
        frame *= mat3(1.0)+2.0*(q.w*cross_q+cross_q*cross_q);
    }
#ifdef OPAL_BLOOM
    int j = int(COLOR.a*255.0+0.5);
    cup_frame = mat3(cup_x[j].xyz,cup_y[j].xyz,cup_z[j].xyz);
    cup_centre = vec3(cup_x[j].w,cup_y[j].w,cup_z[j].w);
    cell = vec2(float(j%4),float(j/4));
#endif
}

vec2 depths(vec3 p) {
#ifdef OPAL_BLOOM
    vec2 address = clamp(p.xy/cup_span+0.5,vec2(0.005),vec2(0.995));
    vec2 h = textureLod(thickness,(cell+address)*0.25,0.0).rg;
#else
    vec2 h = textureLod(thickness,p.xy/rock_span+0.5,0.0).rg;
#endif
    return h+vec2(-p.z,p.z);
}

float inside_at(vec3 p) {
    vec2 h = depths(p);
    return clamp(min(h.x,h.y),-0.18,0.18);
}

// For concave outlines, walk only as far as the first crossed side.
// The projected envelope is made from the specimen's own triangles.
float freeform_wall(vec3 p, vec3 ray) {
    float hi = 0.045;
    float lo = 0.0;
    float below = 0.01;
    float above = 0.0;
    for (int i=0;i<8;i++) {
        above=inside_at(p+hi*ray);
        if (above<0.0) break;
        lo=hi;
        below=above;
        hi=hi*1.52+0.035;
    }
    for (int i=0;i<4;i++) {
        float mid = 0.5*(lo+hi);
        float delta = inside_at(p+mid*ray);
        if (delta<0.0) { hi=mid; above=delta; }
        else { lo=mid; below=delta; }
    }
    return mix(lo,hi,below/max(0.000001,below-above));
}

vec3 exit_normal(vec3 at, vec3 ray) {
    vec2 delta = vec2(0.018,0.0);
    vec2 h = depths(at);
    float dx = inside_at(at-delta.xyy)-inside_at(at+delta.xyy);
    float dy = inside_at(at-delta.yxy)-inside_at(at+delta.yxy);
    float dz = clamp(h.y-h.x,-2.0*delta.x,2.0*delta.x);
    return normalize(vec3(dx,dy,dz)+0.00001*ray);
}

// Positive root of the transmitted chord, clipped to the worn nodule.
vec4 far_wall(vec3 p, vec3 ray) {
    vec3 a = p/radii;
    vec3 b = ray/radii;
    float aa = dot(b,b);
    float ab = dot(a,b);
    float furthest = (sqrt(max(0.0,ab*ab-aa*(dot(a,a)-1.0)))-ab)/aa;
    vec3 n = (a+b*furthest)/radii;
    for (int i=0;i<12;i++) {
        vec4 cut = cleavage[i];
        float f = dot(cut.xyz,b);
        if (f>0.0001) {
            float t = (cut.w-dot(cut.xyz,a))/f;
            if (t>0.0 && t<furthest) {
                furthest=t;
                n=cut.xyz/radii;
            }
        }
    }
    return vec4(normalize(n),max(0.003,furthest));
}

float pane(vec3 r, vec3 axis, vec3 right, vec2 extent, float blur) {
    vec2 gap = abs(vec2(dot(r,right),dot(r,cross(right,axis))));
    vec2 lit = 1.0-smoothstep(extent,extent+blur,gap);
    return lit.x*lit.y*smoothstep(0.2,0.82,dot(axis,r));
}

// The banks have finite width. Rough places broaden the footprint of
// each one, and dark flags between them leave room for the play of colour.
vec3 studio(vec3 r, float grit) {
    float wide = 0.026+grit*0.37;
    float key = pane(r,vec3(-0.49,0.73,0.476),vec3(0.826,0.14,0.546),vec2(0.218,0.063),wide);
    float left = pane(r,vec3(-0.789,0.12,0.60),vec3(0.607,0,0.795),vec2(0.027,0.31),wide);
    float rim = pane(r,vec3(0.873,0.31,0.375),vec3(0.396,0,-0.919),vec2(0.046,0.34),wide);
    float ceiling = pane(r,vec3(-0.14,0.876,-0.46),vec3(0.98,0.15,0),vec2(0.49,0.123),wide);
    float soft = smoothstep(0.34,0.95,r.y-0.18*r.x);
    vec3 diffuse = vec3(0.146,0.187,0.274)*(0.16+2.74*soft+2.18*smoothstep(0.51,0.97,-r.z));
    vec3 banks = vec3(1.0,0.96,0.89)*(key*38.0+left*10.1)+vec3(0.70,0.90,1.0)*(rim*11.1+ceiling*8.9);
    // A broad graduated strip and the thin leading edge of its flag.
    // At low incidence it crosses the face before the overhead bank does.
    vec2 span = vec2(0.96*r.x+0.28*r.y,0.96*r.y-0.28*r.x);
    float top = 1.0-smoothstep(0.37,0.38+wide,span.y);
    float falloff = smoothstep(-0.04,0.418,span.y)*smoothstep(0.28,0.94,r.z);
    float strip = top*falloff*(1.0-smoothstep(0.25,0.61,abs(span.x+0.21)));
    banks+=vec3(0.79,0.92,1.0)*strip*(2.71+7.86*smoothstep(0.314,0.42,span.y));
    return diffuse+banks/(1.0+grit*5.2);
}

vec3 distant(vec3 exit_point, vec3 d) {
    vec3 r = normalize(frame*(d+0.46*exit_point));
    float bounce = smoothstep(-0.37,0.89,r.y-0.18*r.x);
    float side = smoothstep(0.6,0.95,abs(r.x));
    vec3 fill = vec3(0.004,0.012,0.018)+vec3(0.41,0.57,0.73)*(0.10*bounce+0.09*side);
    float roof = smoothstep(0.54,0.92,r.y-0.29*r.z);
    float lamp = smoothstep(0.45,0.72,abs(r.x))*(1.0-smoothstep(0.78,0.85,abs(r.x)));
    return fill+vec3(0.26,0.35,0.45)*roof*roof+vec3(0.51,0.56,0.67)*lamp*smoothstep(-0.41,0.35,r.y);
}

float separation(vec3 point) {
    vec2 h = textureLod(relief,point.xy/rock_span+0.5,0.0).rg;
#ifdef OPAL_SEAM
    return min(point.z-h.x,-point.z-h.y);
#else
    return max(point.z-h.x,-point.z-h.y);
#endif
}

// Bracket and refine the first contact along the bent light ray. A
// transparent nodule can reveal a shelf well to the side of its entry.
float stop_at_rock(vec3 p, vec3 d, float reach, float gap) {
    vec3 a = to_rock*p+seat;
    vec3 b = to_rock*d;
    float step_t = reach*0.25;
    float hi = step_t;
    float below = max(0.0,gap);
    float above = 0.0;
    for (int i=0;i<4;i++) {
        above=separation(a+hi*b);
        if (above<0.0) break;
        below=above;
        hi+=step_t;
    }
    if (above>=0.0) return reach;
    float lo = hi-step_t;
    for (int i=0;i<3;i++) {
        float mid = 0.5*(lo+hi);
        float delta = separation(a+mid*b);
        if (delta<0.0) { hi=mid; above=delta; }
        else { lo=mid; below=delta; }
    }
    return mix(lo,hi,below/max(0.000001,below-above));
}

vec3 beneath(vec3 hit, float lod) {
    vec3 place = strata*hit;
    vec3 p = place*0.328+rock_shift;
#ifdef OPAL_SEAM
    vec2 uv = p.xz;
    vec2 uv_fine = p.xz;
#else
    vec2 uv = p.xy;
    vec2 uv_fine = p.yx;
#endif
    vec3 rock = textureLod(boulder,uv,lod).rgb;
    vec3 grain_rgb = textureLod(boulder,2.85*uv_fine,lod+1.5).rgb;
    vec4 dust = textureLod(silt,(place.xy+place.z*vec2(-0.49,0.84))*0.73+rock_shift.yz,lod+1.08);
    float stain = smoothstep(0.31,0.75,dust.r+0.43*rock.g-0.32*grain_rgb.r);
    vec3 colour = mix(fresh,heart,0.32+0.61*stain);
    colour = mix(colour,crust,smoothstep(0.22,0.81,dust.r+0.43*(rock.r-0.24))*0.64);
    float flux = 0.74*rock.r+0.85*grain_rgb.g+0.37*dust.b;
    return colour*clamp(2.12*flux-0.054,0.22,1.53)*smoothstep(-0.07,0.2,rock.g+0.12*grain_rgb.b);
}

#ifdef OPAL_THUNDER
#include "res://shaders/astra/opal_thunder.gdshaderinc"
#endif

// A coherent bend at entry and exit, with an internal reflection beyond
// the critical angle. The amount of coloured absorption follows distance.
vec3 interior(vec3 p, vec3 d, vec3 v, float key, float pixel, float worn, float gap) {
    float lod = log2(max(1.0,pixel*310.0));
    vec4 wall = vec4(-v,0.0);
#ifdef OPAL_BLOOM
    vec3 local_p = transpose(cup_frame)*(p-cup_centre);
    vec3 local_d = transpose(cup_frame)*d;
    wall.w=freeform_wall(local_p,local_d);
#else
    if (irregular) wall.w=freeform_wall(p,d);
    else wall=far_wall(p,d);
#endif
    float length_in = wall.w;
    if (bedded) length_in=stop_at_rock(p,d,wall.w,gap);
    vec3 rear = p+d*length_in;
    vec3 env;
    float trapped = 0.0;
    if (length_in<wall.w) {
        vec3 hit = to_rock*rear+seat;
#ifdef OPAL_SEAM
        hit=rear;
#endif
        float bounce = body==0 ? 0.084 : (body==2 ? 0.34 : 0.67);
        // The socket receives less light towards its floor.
        env = beneath(hit,lod)*bounce*(1.0-0.73*smoothstep(0.024,0.4,length_in));
        if (body==3) {
            // The sandstone bed is visible at the refracted hit, not a
            // multiply of the colour at the outer surface.
            env=beneath(hit,max(0.0,lod-0.65))*(0.93-0.25*smoothstep(0.03,0.74,length_in));
        }
        wall.xyz=d;
    } else {
#ifdef OPAL_BLOOM
        wall.xyz=cup_frame*exit_normal(local_p+length_in*local_d,local_d);
#else
        if (irregular) wall.xyz=exit_normal(rear,d);
#endif
        vec3 outside = refract(d,-wall.xyz,1.45);
        trapped = 1.0-smoothstep(0.715,0.765,dot(d,wall.xyz));
        vec3 turn = reflect(d,wall.xyz);
        if (dot(outside,outside)<0.001) outside=turn;
        env = mix(distant(rear,outside),distant(rear,turn)*0.83,trapped);
        if (body==3 || cast_kind==4) {
            // Tin-bright planes on the far side: evaluated at the exit,
            // so that rotation displaces them relative to the entry face.
            vec3 back_n=frame*wall.xyz;
            float rim=1.0-smoothstep(0.0,0.17,abs(dot(d,wall.xyz)-0.728));
            float sky=smoothstep(-0.49,0.62,back_n.y-0.37*back_n.x);
            vec3 return_beam=studio(normalize(frame*(turn+rear*0.13)),0.29);
            env=env*vec3(0.76,1.08,1.21)+return_beam*(0.091+0.17*trapped);
            env+=vec3(0.29,0.54,0.73)*(0.35*sky*sky+0.61*rim);
            if (!irregular) {
                vec3 back=rear/radii;
                float edge=1.0;
                for (int j=0;j<12;j++) {
                    vec4 cut=cleavage[j];
                    float dist=abs(cut.w-dot(cut.xyz,back));
                    if (dist>0.0007) edge=min(edge,dist);
                }
                env+=vec3(0.147,0.27,0.36)*(1.0-smoothstep(0.0,0.014+1.05*pixel,edge));
            }
        }
    }
    float chord = length_in*(1.0+0.68*trapped);
    vec3 middle = p+d*min(0.29,length_in*0.41);
    vec2 sheet = (middle.xy+middle.z*vec2(-0.63,0.32))*0.277+salt.yz;
    vec4 mist = textureLod(silt,sheet,lod);
    vec4 veil = textureLod(silt,(rear.xy-rear.z*0.63)*0.33-salt.zw,lod+0.85);
    float haze = smoothstep(0.24,0.88,0.53*mist.g+0.29*mist.r+0.18*veil.r);
    float deep = chord*(0.66+0.47*haze+0.35*mist.r);
    vec3 light = vec3(0.28,0.39,0.52);
    vec3 absorb = vec3(3.9,3.8,3.1);
    float strength = 1.0;
    if (body==0) {
        light = mix(vec3(0.006,0.005,0.017),vec3(0.021,0.064,0.128),haze);
        absorb=vec3(10.0,6.6,5.5);
    } else if (body==1) {
        light = mix(vec3(0.47,0.60,0.79),vec3(1.37,1.139,0.87),haze);
        absorb=vec3(3.05,3.23,3.81);
        strength=1.68;
    } else if (body==2) {
        light = mix(vec3(0.17,0.021,0.001),vec3(1.19,0.292,0.026),haze);
        absorb=vec3(1.025,2.76,6.71);
        strength=1.24;
    } else {
        light = mix(vec3(0.017,0.064,0.163),vec3(0.14,0.29,0.42),haze);
        absorb=vec3(0.23,0.119,0.081)*(0.48+0.62*haze);
    }
    if (cast_kind==4) {
        absorb*=body==3 ? 1.0 : (body==0 ? 0.183 : 0.34);
        strength*=0.83;
    }
    vec3 pass = exp2(-deep*absorb);
    float backlight = smoothstep(-0.94,0.79,(frame*wall.xyz).y);
    float texture_light = 0.68+0.39*mist.b+0.21*veil.r;
    vec3 scatter = light*(0.12+0.64*key*key+0.15*backlight)*texture_light;
    if (body==2) {
        // Warm light entering through the opposite fracture. The blue
        // component dies out well before a ray reaches the middle.
        float shaft = smoothstep(0.43,0.954,dot(frame*wall.xyz,vec3(0.57,-0.73,-0.39)));
        float shadow = 1.0-smoothstep(0.1,1.51,deep);
        env*=vec3(0.6,0.37,0.22);
        env+=vec3(1.28,0.54,0.093)*(0.006+0.21*shadow*shadow+0.75*shaft*shaft)*(0.09+1.24*veil.g);
        scatter*=0.51+0.49*key;
    }
    if (body==1) scatter+=vec3(0.078,0.076,0.062)*(0.41+backlight);
    if (breaker && body!=2) {
        if (body==1) scatter*=vec3(0.72,0.89,0.98);
        scatter += vec3(0.003,0.074,0.132)*(0.16+key)*(mist.r+0.13);
        strength*=1.1;
    }
#ifdef OPAL_BLOOM
    // Light has passed through more than one lip by the time it
    // reaches the roots. Long paths into the cups deepen the shadows.
    float cup = smoothstep(0.03,0.46,p.z);
    pass = exp2(-deep*absorb*1.48);
    env *= vec3(0.53,0.55,0.61)*(0.56+0.44*key);
    if (body==1) scatter*=vec3(1.13,1.22,1.36);
    if (body==2) scatter*=vec3(1.18,0.91,0.73);
    if (body==0 || body==3) {
        scatter+=vec3(0.019,0.052,0.103)*(0.17+key*key+0.52*mist.r+0.35*cup);
        strength*=0.83+0.068*cup;
    }
    strength*=0.84+0.32*cup;
#endif
    vec3 base = scatter*(1.0-pass)+env*pass;
    if (cast_kind==4) {
        // A rostrum grows around its displaced apical line. Find the
        // closest interior point of the ray to this axis, then light
        // thin nested cones there, behind the external polish.
        float h=clamp(0.5-p.y/rostrum.x,0.0,1.0);
        vec2 axis=vec2(rostrum.y*h*h,0.042*sin(3.141593*h));
        vec2 u=p.xz-axis;
        float t=clamp(-dot(u,d.xz)/max(0.01,dot(d.xz,d.xz)),0.0,length_in);
        vec3 sample_at=p+t*d;
        h=clamp(0.5-sample_at.y/rostrum.x,0.0,1.0);
        axis=vec2(rostrum.y*h*h,0.042*sin(3.141593*h));
        float radial=length(sample_at.xz-axis);
        float centre=1.0-smoothstep(0.002,0.014+pixel,radial);
        float root=radial/max(0.02,rostrum.z);
        float shell=0.5+0.5*cos(62.0*(root+0.53*h)+1.2*mist.g);
        base+=vec3(0.54,0.72,0.83)*(0.41*centre+0.13*shell*shell)*exp2(-2.2*t);
    }
    vec3 play = diffraction(p,d,v,length_in,pixel,mist);
    float show = (0.18+0.81*key)*smoothstep(0.001,0.23,chord)*(1.0-0.32*worn);
    vec3 ordered = play*show*strength;
    float lit = smoothstep(0.023,0.64,max(ordered.r,max(ordered.g,ordered.b)));
    base *= 1.0-(body==1 ? 0.79 : (body==3 ? 0.47 : 0.82))*lit;
#ifdef OPAL_ABYSS
    return infill(p,d,v,length_in,pixel,base,ordered);
#elif defined(OPAL_THUNDER)
    return discharge(p,d,length_in,pixel,base,ordered);
#else
    if (sun.w>0.0) return transit(p,d,length_in,pixel,base,ordered);
    return base+ordered;
#endif
}

void fragment() {
    vec3 v = normalize(transpose(frame)*VIEW);
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 p = site;
    float pixel = max(length(dFdx(p)),length(dFdy(p)));
    vec2 uv = (p.xy+p.z*vec2(0.51,0.82))*0.59+salt.xz;
    float lod = max(0.0,log2(max(1.0,pixel*394.0)));
    vec4 field = textureLod(silt,uv,lod);
    vec3 light = vec3(0);
    float rind = smoothstep(-0.039,0.13,UV.x+0.26*(field.g-0.5)+0.11*(field.b-0.5));
    float gap = bedded ? separation(to_rock*p+seat) : 1.0;
#ifdef OPAL_SEAM
    float boundary = gap+0.045*(field.g-0.5)+0.022*(field.b-0.5);
    float blend = smoothstep(-0.003,0.003,boundary);
    rind = (1.0-smoothstep(0.001,0.021,boundary))*field.r;
    if (blend>0.0) {
#endif
    float occlusion = 1.0;
    if (valves) {
        float margin = UV.y+(field.b-0.5)*0.0043+field.g*0.008;
        float line = abs(sin(57.0*margin+salt.z*12.0+sin(28.0*margin)));
        float doublet = abs(sin(117.0*margin+salt.w*35.0));
        float scales = 1.0-smoothstep(0.03,0.26,line);
        scales += 0.34*(1.0-smoothstep(0.02,0.28,doublet));
        scales *= smoothstep(0.19,0.66,field.r+0.12*field.b);
        float comb = smoothstep(0.13,0.76,1.0-COLOR.a);
        float tarnish = comb*smoothstep(0.44,0.74,field.r+0.12*scales);
        rind = max(rind,0.41*tarnish+0.22*scales);
        occlusion = 1.0-0.31*scales-0.16*comb;
    }
    if (bedded) {
        occlusion = 0.42+0.58*smoothstep(-0.005,0.082,gap);
        float lining = 1.0-smoothstep(0.004,0.046,gap+0.067*(field.g-0.5)+0.05*(field.b-0.5));
        rind = max(rind,lining*0.55);
    }
    if (body==3) rind*=0.72;
    float worn = clamp(0.12*wear+0.53*COLOR.g+0.28*COLOR.b+0.46*rind,0.0,1.0);
    float pit = smoothstep(0.53,0.84,1.0-field.a);
    float grit = clamp(0.031+worn*worn*0.48+0.38*pit+0.68*rind,0.0,1.0);
    if (body==3) grit*=0.68;
    vec2 du = vec2(0.0019*exp2(lod),0.0);
    vec2 gradient = field.aa-vec2(textureLod(silt,uv+du,lod).a,textureLod(silt,uv+du.yx,lod).a);
    n = normalize(n+vec3(gradient,dot(gradient,vec2(0.51,0.82)))*(0.014+grit*0.31));
    vec3 facing = frame*n;
    float key = smoothstep(-0.46,1.0,dot(facing,vec3(-0.468,0.69,0.548)));
    float incidence = clamp(dot(v,n),0.0,1.0);
    vec3 ray = refract(-v,n,1.0/1.45);
    vec3 inside = interior(p,ray,v,key,pixel,worn,gap);
    float potch = clamp(rind+0.56*pit*worn,0.0,1.0);
    vec3 patina = mix(vec3(0.129,0.066,0.035),vec3(0.91,0.756,0.561),field.g);
    if (breaker) {
        patina = mix(vec3(0.17,0.36,0.43),vec3(1.23,1.27,1.34),field.g);
        potch = max(potch,COLOR.b*smoothstep(0.12,0.76,field.b));
    }
    if (cast_kind==1) {
        float collar=1.0-smoothstep(0.012,0.024,abs(UV.y-0.68));
        float pores=smoothstep(0.13,0.91,0.49*field.g+0.18*field.r+0.33*field.b);
        vec3 dentine=mix(vec3(0.084,0.053,0.042),vec3(0.52,0.37,0.225),pores);
        patina=mix(dentine,vec3(0.09,0.05,0.02),collar);
        potch=max(potch,COLOR.b*(0.67+0.27*field.g));
        inside+=vec3(0.31,0.43,0.49)*COLOR.a*0.33;
    } else if (cast_kind==2) {
        float teeth=clamp(UV.y,0.0,1.0);
        vec3 ivory=mix(vec3(0.38,0.25,0.115),vec3(1.0,0.91,0.71),field.g);
        float trace=smoothstep(0.11,0.68,teeth);
        // Paired pore rows and a thin axial rib follow the actual test.
        inside=mix(inside,inside*0.66+ivory*(body==1 ? 0.035 : (0.13+0.23*key)),COLOR.a);
        inside=mix(inside,ivory*(0.36+0.71*key),trace);
        inside*=1.0-0.91*COLOR.b;
    }
    if (geode) {
        float h=UV.y+0.006*field.g;
        float bands=abs(sin(h*61.0+1.71*field.b));
        float thin=1.0-smoothstep(0.017,0.25+clamp(fwidth(h)*39.0,0.0,0.74),bands);
        thin*=1.0-smoothstep(0.008,0.036,fwidth(h));
        float edge=smoothstep(0.77,0.98,h);
        float lace=thin*(0.04+edge*0.43);
        inside=mix(inside,vec3(0.79,0.77,0.68)*(0.28+0.57*key),lace);
        inside*=0.74+0.53*smoothstep(0.48,0.69,h);
    }
    patina *= (0.32+0.68*key)*(cast_kind==1 ? (0.55+0.81*field.g) : (0.14+1.53*field.b));
    inside = mix(inside,patina,potch);
    vec3 reflected = normalize(frame*(reflect(-v,n)+p*0.126));
    float fresnel = 0.043+0.78*pow(1.0-incidence,4.2);
    // At the edge of the lapped window the older frost scatters the
    // narrow strip. Keep the lamp's sharp core on the polished plane.
    if (sun.w>0.0) grit=min(1.0,grit+0.156*(1.0-smoothstep(0.76,0.97,abs(n.z))));
    vec3 gloss = studio(reflected,grit)*fresnel*(1.0-0.92*potch);
    if (valves) gloss *= 0.53+0.18*COLOR.a;
    if (cast_kind==2 || geode) gloss*=0.61;
#ifdef OPAL_BLOOM
    float hackle = abs(sin(72.0*UV.y+3.1*field.g));
    float line = 1.0-smoothstep(0.0,0.42,hackle);
    gloss *= 0.51+0.17*line;
    occlusion *= 1.0-0.14*line*smoothstep(0.32,0.74,field.r);
    float lip = smoothstep(0.76,1.03,UV.y+0.094*(field.g-0.5));
    float frost = 0.49*lip*lip+0.38*pow(1.0-incidence,2.1);
    vec3 pearl = body==2 ? vec3(0.98,0.67,0.39) : vec3(0.42,0.69,0.98);
    inside += pearl*frost*(0.13+0.67*key)*(0.23+0.96*field.b);
#endif
    light = (inside*(1.0-fresnel)+gloss)*COLOR.r*occlusion;
    light = light/(1.0+0.18*light);
#ifdef OPAL_SEAM
    }
    vec3 bed = vec3(0);
    if (blend<1.0) {
        vec3 rough = NORMAL;
        bed = ground(strata*p,strata*n,COLOR,vec2(1.0,-boundary),true,rough);
        NORMAL = mix(rough,NORMAL,blend);
    }
    ALBEDO = bed*(1.0-blend);
    EMISSION = light*blend;
    ROUGHNESS = 0.92;
    SPECULAR = 0.11*(1.0-blend);
#else
    ALBEDO = light;
#endif
}
