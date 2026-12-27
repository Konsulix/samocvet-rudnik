shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform sampler2D steps : repeat_enable, filter_linear_mipmap;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap;
uniform float phase;
uniform float richness = 1.0;
uniform float red = 0.0;
uniform sampler2D ore : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D host : repeat_disable, filter_linear_mipmap;
uniform vec3 fresh;
uniform vec3 crust;
uniform float span;
uniform vec4 frames[32];
uniform int count;
uniform mat3 to_bed;
uniform int deposit = 0;
uniform int focal = 0;

varying mat3 axes;
varying vec4 habit;
varying flat vec4 snips;
varying vec3 site;
varying vec3 cell;
varying flat vec4 spin;
varying float contact;

vec3 rotate_axis(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

float bend(vec2 p) {
    return .85*p.x*p.y+.23*(dot(p,p)-1.);
}

vec3 lattice(vec3 p,int i) {
    vec4 h = vec4(p,1.);
    return vec3(dot(frames[4*i],h),dot(frames[4*i+1],h),dot(frames[4*i+2],h));
}

float ambient(vec3 p, int owner) {
    float reach = .26;
    for (int i=0;i<8;i++) {
        if (i>=count) break;
        if (i==owner) continue;
        vec3 q = lattice(p,i);
        vec4 m = frames[4*i+3];
        q.z -= m.x*bend(q.xy);
        vec3 gap = (abs(q)-1.)*vec3(.69*m.y,.69*m.y,m.z);
        reach = min(reach,max(gap.z,max(gap.x,gap.y)));
    }
    return .27+.73*smoothstep(-.032,.17,reach);
}

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    axes = mat3(normalize(m*rotate_axis(CUSTOM1,vec3(1,0,0))),
                normalize(m*rotate_axis(CUSTOM1,vec3(0,1,0))),
                normalize(m*rotate_axis(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    spin = CUSTOM1;
    int number = int(round(COLOR.a*255.));
    contact = ambient(site,number-1);
    if (number==250) {
        float side = normalize(m[2]).z;
        float shadow = mix(CUSTOM0.w,UV2.y,smoothstep(-.43,.43,side));
        contact *= mix(.86,shadow,smoothstep(.04,.81,abs(side)));
    }
    cell = CUSTOM0.xyz;
    habit = vec4(UV,UV2.x,CUSTOM0.w);
    snips = mod(floor(UV2.y/vec4(262144.,4096.,64.,1.)),64.)/128.;
}

#include "res://shaders/astra/siderite_ray.gdshaderinc"
#include "res://shaders/astra/siderite_zones.gdshaderinc"

float panel(float distance_v, float radius, float blur) {
    return 1.0-smoothstep(radius,radius+blur,abs(distance_v));
}

// Reflections of the same high key, narrow foil and cold rim as the card.
// Their widths open out on the satin patches. No view-independent sparkles.
vec3 studio(vec3 r, float rough) {
    float x = dot(r,vec3(.902,.376,-.207));
    float y = dot(r,vec3(-.386,.918,-.066));
    float spill = smoothstep(-.46,.32,r.z+.24*r.y);
    float lit = smoothstep(-.24,.23,y);
    float w = .011+.19*rough;
    float key = panel(y-.66,.083,1.71*w)*panel(x+.115,.49,.21)*spill;
    float gap = panel(y-.583,.008,.5*w);
    float edge = panel(x+.67,.047,w)*spill*lit;
    float bounce = panel(y+.58,.052,w)*smoothstep(-.32,.42,x)*spill;
    float rim = panel(x-.59,.067,w)*smoothstep(-.53,.24,y)*smoothstep(-.19,.47,r.z-.21*y);
    float bar = panel(x-.755,.011,w)*lit*spill;
    float back = panel(y-.31,.14,w)*smoothstep(.15,.83,-r.z);
    vec3 fill = vec3(.019,.017,.024)+vec3(.19,.245,.31)*smoothstep(.18,.96,r.y);
    vec3 box = vec3(1.0,.925,.824)*(key*(1.0-.71*gap)*3.76+edge*6.4+bounce*1.35);
    vec3 cool = vec3(.75,.875,1.0)*(rim*3.93+bar*1.16+back*2.35);
    return fill+(box+cool)*(1.0-.76*rough);
}

vec3 carbonate(vec3 v, vec3 n, float iron, float etch, float seed, float lod, int owner) {
    vec3 p = cell*.99991;
    vec3 ray = refract(-v,n,.5917);
    vec3 r = rates(ray);
    vec4 far = exit_point(p,r);
    vec3 first = at_length(p,r,far.w);
    vec3 mirror = reflect(ray,far.xyz);
    float tir = 1.0-smoothstep(.789,.825,dot(ray,far.xyz));
    vec3 last = first;
    vec3 outgoing = ray;
    vec3 back_face = far.xyz;
    float turn = 0.0;
    if (tir>.001) {
        vec3 dr = rates(mirror);
        vec4 back = exit_point(first*.99988,dr);
        last = at_length(first*.99988,dr,back.w);
        turn = back.w*tir;
        outgoing = normalize(mix(ray,mirror,tir));
        back_face = normalize(mix(far.xyz,back.xyz,tir));
    }
    vec3 mid = at_length(p,r,far.w*.53);
    vec3 dust = coating(mid,seed);
    vec3 underside = coating(last,seed+.19);
    vec3 threads = coating(at_length(p,r,far.w*.23),seed+.37);
    vec3 fault = silt_fault(p,r,far.w,seed,lod);
    float mist = .56*dust.r+.29*threads.r+.15*underside.g;
    float depth = far.w+.79*turn;
    float radix = 1.0/(.111+.911*max(habit.x,habit.y));
    float density = richness*radix*(.65+.65*mist+.47*etch*(dust.g-.24));
    bool plume = deposit==3 && owner==focal;
    if (plume) density *= .774;
    float path = depth*density;
    float kernel = central_layer(p,r,.68+.13*seed,far.w);
    path += kernel*density*(.28+1.14*iron);
    vec3 k = mix(vec3(.93,2.36,5.68),vec3(4.61,7.58,12.76),pow(iron,1.27));
    k += vec3(-.27,.64,.41)*red;
    vec3 filter_v = exp(-k*path);
    float light = clamp(.43+.32*back_face.y-.18*back_face.x+.19*mirror.y+.17*mist,0.,1.);
    vec3 exit_ray = refract(outgoing,-back_face,1.69);
    float reflected = 1.0-smoothstep(.01,.12,dot(exit_ray,exit_ray));
    vec3 look = mix(exit_ray,reflect(outgoing,back_face),reflected);
    float sky = clamp(.53+.53*look.y-.23*look.x,0.,1.);
    vec3 behind = vec3(1.0,.855,.665)*(.112+.97*sky*sky+.27*light);
    behind += studio(look,.31)*(.065+.13*tir);
    behind *= 1.0-.76*reflected;
    if (filter_v.r>.015 && habit.y>.124) {
        vec3 probe = site+rotate_axis(spin,(ray*far.w+mirror*turn)*axes);
        vec3 air = rotate_axis(spin,look*axes);
        vec4 wall = beyond(probe,air,owner);
        behind = mix(behind,wall.rgb,wall.a*(1.-reflected));
    }
    vec3 base = mix(vec3(.89,.362,.084),vec3(.107,.027,.009),iron);
    base *= vec3(1.,1.-.46*red,1.-.31*red);
    float inside = 1.0-exp(-3.1*path);
    float fleck = smoothstep(.47,.81,threads.g+.27*etch+.24*dust.g);
    vec3 fog = base*(.012+.154*light*light)*(.31+.94*mist);
    fog += vec3(.29,.169,.08)*fleck*etch*(.043+.35*light);
    vec3 body = behind*filter_v+fog*inside;
    vec3 sun = rates(normalize(vec3(-.72,.81,-.43)));
    vec2 breadth = (1.-p.xy*sign(sun.xy))/max(abs(sun.xy),vec2(.0001));
    float limb = max(.0,min(breadth.x,breadth.y));
    vec3 honey = exp(-k*(.025+limb*1.98)*density);
    body += vec3(.75,.386,.092)*honey*(.28+.47*dust.r)*inside;
    vec3 attenuation = exp(-fault.y*density*k);
    vec3 silt_color = vec3(.49,.206,.047)*attenuation;
    body = mix(body,silt_color*(.15+1.64*threads.r),.87*fault.x);
    vec2 normal_xy = vec2(-.67,-.15)/habit.xy;
    vec3 plane = normalize(vec3(normal_xy,1./habit.z-dot(normal_xy,vec2(.31,-.29))));
    body = parting(body,attenuation,fault.z,ray,axes*plane,etch);
    if (deposit==2 && habit.y>.145) {
        body = banded(body,p,r,far.w,seed,density,mist,light,false);
    } else if (plume) {
        body = iron_fan(body,p,r,far.w,seed,lod,density,k,reflect(-v,n));
    }
    return body;
}

// A bent plate is locally a skew slab. At the two edges a ray can
// leave early or be internally reflected across the thickness. The
// long axis follows the transported frame of each individual station.
vec3 folded_body(vec3 v, vec3 n, float iron, float etch, float seed, float lod) {
    vec3 incoming = refract(-v,n,.5917);
    vec3 d = incoming*axes;
    vec2 rate = vec2((d.x-.237*d.z)/habit.x,d.z/habit.z);
    vec2 stop_v = (1.-sign(rate)*cell.xz*.9997)/max(abs(rate),vec2(.0001));
    float reach = min(stop_v.x,stop_v.y);
    vec3 side = stop_v.x<stop_v.y ? normalize(vec3(1.,0.,-.237))*sign(rate.x) : vec3(0.,0.,sign(rate.y));
    vec3 q = cell+vec3(rate.x,d.y*1.76,rate.y)*reach;
    vec3 bounce = reflect(d,side);
    vec2 br = vec2((bounce.x-.237*bounce.z)/habit.x,bounce.z/habit.z);
    vec2 next = (1.-sign(br)*q.xz*.9997)/max(abs(br),vec2(.0001));
    float total = 1.-smoothstep(.76,.826,dot(d,side));
    float second = total*min(next.x,next.y);
    vec3 old = (cell+q)*.5;
    vec2 uv = vec2(old.x*habit.x,old.y)*vec2(1.47,1.24);
    vec3 salt = textureLod(silt,uv+.076*old.z+seed,1.22).rgb;
    vec3 dust = textureLod(silt,vec2(q.x*habit.x,q.y)*vec2(2.34,1.48)+q.z*.113-seed,.96).rgb;
    float path = (reach+.69*second)/(.063+.693*habit.x);
    float border = abs(old.x+.087*(salt.r-.5));
    float depth = path*(.415+.84*salt.r+.547*dust.r)*(1.46-.56*smoothstep(.57,.74,border));
    vec3 k = mix(vec3(1.11,2.18,5.16),vec3(3.94,6.09,11.38),iron);
    k.g += red*.67;
    k *= 1.-.118*iron;
    vec3 amber = exp(-k*depth*richness);
    vec3 sky = axes*mix(d,bounce,total);
    float radiance = clamp(.64+.46*sky.y-.43*sky.x+.31*salt.r,.17,1.6);
    vec3 back_light = vec3(.83,.667,.536)*(.31+.86*radiance*radiance);
    back_light += .071*studio(axes*bounce,.38);
    // Where a thin part of the bent plate opens onto the wall or
    // the lower saddles, transmit their distorted silhouettes as well.
    if (amber.r>.045 && total<.999) {
        vec3 air = refract(d,-side,1.69);
        if (dot(air,air)>.01) {
            vec3 probe = site+rotate_axis(spin,d*reach);
            vec4 wall = beyond(probe,rotate_axis(spin,air),-1);
            float weight = .74*wall.a*(1.-total)*smoothstep(.045,.15,amber.r);
            back_light = mix(back_light,wall.rgb,weight);
        }
    }
    vec3 core = mix(vec3(.285,.109,.024),vec3(.069,.019,.005),iron);
    float light = clamp(.5+.47*n.y-.31*n.x,.05,1.);
    vec3 fog = core*(.139+.654*light*light)*(.16+.96*dust.r+.51*salt.g);
    vec3 result = back_light*amber + fog*(1.-exp(-3.7*depth));
    result += vec3(.64,.319,.082)*exp(-k*(.109+3.68*(1.-abs(cell.x))))*light;
    // Intersect a tilted sheet in the plate. The second coordinate
    // is transported along the bend, so a change of view gives parallax.
    float speed = rate.y+.31*rate.x;
    float t = (.53*(seed-.5)-cell.z-.31*cell.x)*sign(speed)/max(abs(speed),.0001);
    vec2 sheet = cell.xy+vec2(rate.x,1.76*d.y)*t;
    float hit = smoothstep(.0,.072,min(t,reach-t)/habit.z);
    vec4 print_v = textureLod(silt,vec2(sheet.x*habit.x*1.52,sheet.y*.93)+seed,lod);
    vec3 beer = exp(-k*(t*hit*richness)/(.063+.693*habit.x));
    result += vec3(.273,.172,.074)*print_v.b*etch*hit*beer;
    vec3 plane = normalize(vec3(.31/habit.x,.0,1./habit.z-.07347/habit.x));
    result = parting(result,beer,hit*2.*(print_v.a-.50196),incoming,axes*plane,etch);
    if (deposit==2) {
        result = banded(result,vec3(cell.x,0.,0.),vec3(rate.x,0.,0.),reach,seed,
                1./(.063+.693*habit.x),salt.r,light,true);
    }
    return result;
}

void fragment() {
    vec3 v = normalize(VIEW);
    vec3 n = normalize(NORMAL);
    float seed = COLOR.b;
    float wear = COLOR.g;
    vec3 g = abs(n*axes);
    vec2 uv = cell.xy;
    bool folded = COLOR.a>.944;
    vec3 projection = abs(cross(dFdx(cell),dFdy(cell)));
    bool wall = projection.z<max(projection.x,projection.y);
    if (wall) uv = vec2(projection.x>projection.y ? cell.y : cell.x,.69*cell.z);
    vec2 field = .396*uv+vec2(seed*.73,phase+seed);
    if (folded) {
        uv = vec2((wall ? cell.z*habit.z : cell.x*habit.x),cell.y);
        field = vec2(uv.x*1.48+.38*uv.y,uv.y*1.13-.23*uv.x)+vec2(seed,phase);
    }
    vec3 rough = texture(steps,field).rgb;
    vec3 grit = texture(steps,field.yx*2.07+.19).rgb;
    float lod = clamp(log2(.44*1024.*max(length(dFdx(cell.xy)),length(dFdy(cell.xy)))),0.,4.7);
    float frost = smoothstep(.173,.49,.69*rough.b+.31*grit.b+.12*wear);
    float iron = COLOR.r;
    if (deposit==3 && int(round(COLOR.a*255.))-1==focal) iron *= .293;
    float etch = clamp(wear*(.45+.91*frost)+.13*rough.b,.04,1.);
    vec2 slope = (rough.rg-.5)+.39*(grit.gr-.5);
    vec3 perturb = axes*vec3(slope.x-slope.y,slope.x+slope.y,.34*slope.x);
    vec3 surface = normalize(n+perturb*(.035+.277*etch));
    float nv = clamp(dot(v,surface),0.,1.);
    vec3 refraction_normal = normalize(n+.17*(surface-n));
    vec3 body;
    if (folded) {
        float scale_v = max(length(dFdx(uv)),length(dFdy(uv)));
        body = folded_body(v,refraction_normal,iron,etch,seed,clamp(log2(1024.*scale_v),.0,4.7));
    } else {
        body = carbonate(v,refraction_normal,iron,etch,seed,lod,int(round(COLOR.a*255.))-1);
    }
    vec3 refl = reflect(-v,surface);
    vec3 lights = studio(refl,.055+.61*etch);
    float f = .048+.653*pow(1.0-nv,4.7);
    vec3 pearl = mix(vec3(1.),vec3(1.26,.893,.571),.25+.64*etch);
    float face = clamp(.41+.49*surface.y-.34*surface.x,0.,1.);
    float prism = wall ? .0 : smoothstep(.42,.876,g.z);
    float ribs = .5+.5*sin(.74*seed+cell.z*124.+rough.g*.83);
    float split_face = mix(.53+grit.r*.29+.08*ribs,1.,prism);
    vec3 gloss = lights*pearl*f*mix(.72,1.,prism);
    if (deposit==1 && (habit.y>.131 || folded)) {
        gloss = tarnish(gloss,rough,refl,nv,seed,etch,body,uv);
    }
    vec3 color = body*(1.0-f)*split_face+gloss;
    color += vec3(.068,.041,.018)*etch*frost*(.09+face*face);
    vec3 local = to_bed*site;
    vec4 foot = textureLod(host,.5+local.xz/span,.6);
    float level = (foot.r/max(foot.a,.01)-.53)/.63;
    float shade = mix(1.,.276+.724*smoothstep(-.04,.23,local.y-level),foot.a);
    float scale_v = smoothstep(.042,.32,habit.y);
    float roof = (foot.b/max(foot.a,.01)-.34)/.43;
    float cover = foot.a*smoothstep(.028,.22,roof-local.y);
    vec3 mix_v = mix((color*.76+vec3(.052,.031,.013)*(.37+.64*face))*(1.-.36*cover),color,scale_v);
    ALBEDO = max(mix_v,vec3(0.))*mix(.33+.67*contact,contact,scale_v)*mix(.34+.66*shade,shade,scale_v);
}
