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
uniform float bed_span;
uniform vec4 frames[32];
uniform int count;
uniform mat3 to_bed;
uniform int deposit = 0;
uniform int focal = 0;
uniform bool looped = false;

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
    int number = int(round(COLOR.a*255.));
    spin = CUSTOM1;
    if (number==251) {
        // Move the upper twist through the rock, keeping the roots and
        // the half-turn seam fixed. Rotate the optical frame with it.
        float arc = (CUSTOM0.y-2.)*1.57079633;
        float window = 1.-smoothstep(.19,1.29,abs(arc));
        float half_turn = .157*window*sin(1.07*arc-.47*TIME+phase*6.28);
        float s = sin(half_turn);
        float c = cos(half_turn);
        float z = CUSTOM0.z*UV2.x;
        vec3 local = vec3(CUSTOM0.x*UV.x+.237*z,0.,z);
        vec3 tangent = rotate_axis(spin,vec3(0,1,0));
        vec4 turn = vec4(tangent*s,c);
        NORMAL = rotate_axis(turn,NORMAL);
        VERTEX += rotate_axis(spin,rotate_axis(vec4(0.,s,0.,c),local)-local);
        spin = c*spin+s*vec4(-spin.z,spin.w,spin.x,-spin.y);
    }
    mat3 m = mat3(MODELVIEW_MATRIX);
    axes = mat3(normalize(m*rotate_axis(spin,vec3(1,0,0))),
                normalize(m*rotate_axis(spin,vec3(0,1,0))),
                normalize(m*rotate_axis(spin,vec3(0,0,1))));
    site = VERTEX;
    contact = ambient(site,number-1);
    if (number>=250) {
        float side = normalize(m[2]).z;
        float shadow = mix(CUSTOM0.w,UV2.y,smoothstep(-.43,.43,side));
        contact *= mix(.86,shadow,smoothstep(.04,.81,abs(side)));
    }
    cell = CUSTOM0.xyz;
    habit = vec4(UV,UV2.x,CUSTOM0.w);
    vec4 codes = mod(floor(UV2.y/vec4(262144.,4096.,64.,1.)),64.);
    snips = min(codes,vec4(47.))/128.+max(vec4(.0),codes-47.)/14.;
}

#include "res://shaders/astra/siderite_ray.gdshaderinc"
#include "res://shaders/astra/siderite_zones.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"

float panel(float distance_v, float radius, float blur) {
    return 1.0-smoothstep(radius,radius+blur,abs(distance_v));
}

// The banks of light have a soft rolloff. The smaller return is seen
// through the back facets as well as in the direct surface reflection.
vec3 studio(vec3 r, float rough) {
    float x = dot(r,vec3(.902,.376,-.207));
    float y = dot(r,vec3(-.386,.918,-.066));
    float spill = smoothstep(-.46,.32,r.z+.24*r.y);
    float lit = smoothstep(-.24,.23,y);
    float w = .082+.24*rough;
    float key = panel(y-.69,.014,1.52*w)*panel(x+.11,.29,.38)*spill;
    float edge = panel(x+.65,.014,w)*spill*lit;
    float bounce = panel(y+.58,.016,w)*smoothstep(-.32,.42,x)*spill;
    float rim = panel(x-.61,.024,1.1*w)*smoothstep(-.43,.31,y)*smoothstep(-.19,.47,r.z-.21*y);
    float back = panel(y-.34,.075,1.4*w)*smoothstep(.15,.83,-r.z);
    vec3 fill = vec3(.014,.014,.021)+vec3(.147,.202,.26)*smoothstep(.13,.96,r.y);
    vec3 box = vec3(1.,.865,.712)*(key*2.41+edge*3.24+bounce*.84);
    vec3 cool = vec3(.63,.82,1.)*(rim*2.12+back*1.64);
    return fill+(box+cool)*(1.0-.67*rough);
}

// Ferrous carbonate. The pale blonde, oxide-red and olive-bronze
// varieties differ in transmitted light, not just in the surface tint.
vec3 absorption(float iron) {
    float bronze = smoothstep(.44,.55,iron)*(1.-smoothstep(.66,.83,iron))*(1.-smoothstep(.18,.47,red));
    vec3 k = mix(vec3(.956,1.917,4.27),vec3(3.91,6.54,9.12),iron*iron);
    k += vec3(-.25,.875,.84)*red;
    k += vec3(.32,-.53,.58)*bronze;
    return k;
}

// A buried break catches light through its short path to a side. This
// is evaluated on the incident ray, before any front-face reflection.
vec3 cleft(vec3 p, vec3 r, float travel, float density, vec3 k, vec3 sun, float salt, vec3 dust) {
    float slope = r.z-.37*r.x+.28*r.y;
    float origin = p.z+habit.w*bend(p.xy)-.37*p.x+.28*p.y;
    float t = (.56*salt-.31-origin)*sign(slope)/max(abs(slope),.0001);
    if (t<=.0 || t>=travel) return vec3(0.);
    vec2 uv = p.xy+t*r.xy;
    vec2 sides = (1.-sign(sun.xy)*uv)/max(abs(sun.xy),vec2(.0001));
    float limb = max(.0,min(sides.x,sides.y));
    vec3 pass = exp(-k*(.84*t+limb*1.34)*density);
    float bright = smoothstep(.25,.87,dust.r+.41*dust.g);
    float support = smoothstep(.0,.21,min(t,travel-t)/habit.z);
    return pass*vec3(.96,.63,.291)*(.16+.51*bright)*support;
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
    float density = richness*radix*(.789+.38*mist+.23*etch*(dust.g-.28));
    bool plume = deposit==3 && owner==focal;
    if (plume) density *= .92;
    float path = depth*density;
    float kernel = central_layer(p,r,.68+.13*seed,far.w);
    path += kernel*density*(.26+.762*iron);
    vec3 k = absorption(iron);
    vec3 filter_v = exp(-k*path);
    float light = clamp(.43+.32*back_face.y-.18*back_face.x+.19*mirror.y+.17*mist,0.,1.);
    vec3 exit_ray = refract(outgoing,-back_face,1.69);
    float reflected = 1.0-smoothstep(.01,.12,dot(exit_ray,exit_ray));
    vec3 look = mix(exit_ray,reflect(outgoing,back_face),reflected);
    float sky = clamp(.53+.53*look.y-.23*look.x,0.,1.);
    vec3 behind = vec3(1.,.856,.693)*(.096+.91*sky*sky+.23*light);
    behind += studio(look,.23)*(.141+.18*tir);
    behind *= 1.0-.71*reflected;
    if (!plume && filter_v.r>.015 && habit.y>.124) {
        vec3 probe = site+rotate_axis(spin,(ray*far.w+mirror*turn)*axes);
        vec3 air = rotate_axis(spin,look*axes);
        vec4 wall = beyond(probe,air,owner);
        behind = mix(behind,wall.rgb,wall.a*(1.-reflected));
    }
    vec3 base = mix(vec3(.87,.488,.144),vec3(.123,.038,.019),iron);
    base *= vec3(1.,1.-.53*red,1.-.34*red);
    float inside = 1.0-exp(-3.1*path);
    float fleck = smoothstep(.47,.81,threads.g+.27*etch+.24*dust.g);
    vec3 fog = base*(.019+.19*light*light)*(.30+.92*mist);
    fog += vec3(.28,.155,.069)*fleck*etch*(.032+.21*light);
    vec3 body = behind*filter_v+fog*inside;
    vec3 sun = rates(normalize(vec3(-.72,.81,-.43)));
    body += cleft(p,r,far.w,density,k,sun,seed,dust);
    // At a critical angle the far cleavage lights up from within.
    float grazing = 1.-smoothstep(.0,.163,abs(dot(ray,far.xyz)-.81));
    vec3 bevel = exp(-k*density*far.w);
    body += bevel*vec3(.93,.63,.289)*(.09+.65*grazing*grazing)*(.42+.68*light)*inside;
    vec3 attenuation = exp(-fault.y*density*k);
    vec3 silt_color = vec3(.49,.206,.047)*attenuation;
    body = mix(body,silt_color*(.15+1.64*threads.r),.87*fault.x);
    vec2 normal_xy = vec2(-.67,-.15)/habit.xy;
    vec3 plane = normalize(vec3(normal_xy,1./habit.z-dot(normal_xy,vec2(.31,-.29))));
    body = parting(body,attenuation,fault.z,ray,axes*plane,etch);
    if (deposit==2 && habit.y>.145) {
        body = banded(body,p,r,far.w,seed,density,mist,light,false,k);
    } else if (plume) {
        body = iron_fan(body,p,r,far.w,seed,lod,density,k,reflect(-v,n));
    } else if (deposit==4 && habit.y>.152) {
        body = zoned_color(body,p,r,far.w,seed,dust,path,false);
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
    vec3 core_uv = fold_map(old);
    vec3 exit_uv = fold_map(q);
    vec2 uv = vec2(core_uv.x*habit.x*.873,core_uv.y*.75);
    vec3 salt = textureLod(silt,uv+.076*core_uv.z+seed,1.22).rgb;
    vec3 dust = textureLod(silt,vec2(exit_uv.x*habit.x*1.74,exit_uv.y)+exit_uv.z*.113-seed,.96).rgb;
    float path = (reach+.69*second)/(.063+.693*habit.x);
    float border = abs(old.x+.087*(salt.r-.5));
    float depth = path*(.647+.58*salt.r+.392*dust.r)*(1.53-.59*smoothstep(.57,.74,border));
    vec3 k = absorption(iron)*vec3(1.09,1.,1.04);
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
    vec3 core = mix(vec3(.317,.139,.043),vec3(.087,.028,.014),iron);
    float light = clamp(.5+.47*n.y-.31*n.x,.05,1.);
    vec3 fog = core*(.093+.497*light*light)*(.27+.77*dust.r+.44*salt.g);
    vec3 result = back_light*amber + fog*(1.-exp(-3.7*depth));
    result += vec3(.60,.358,.116)*exp(-k*(.13+3.12*(1.-abs(old.x))))*light;
    // The thin returning edge faces the other way after one lap.
    // A clear, subsurface growth band makes it possible to follow it.
    float edge = smoothstep(.737,.823,border)*(1.-smoothstep(.854,.935,border));
    result += vec3(.49,.334,.138)*edge*sqrt(amber)*(.46+.77*light);
    // Intersect a tilted sheet in the plate. The second coordinate
    // is transported along the bend, so a change of view gives parallax.
    float speed = rate.y+.31*rate.x;
    float slope = looped ? cos(.78539816*cell.y) : 1.;
    float t = (.53*(seed-.5)*slope-cell.z-.31*cell.x)*sign(speed)/max(abs(speed),.0001);
    vec3 sheet = fold_map(cell+vec3(rate.x,1.76*d.y,rate.y)*t);
    float hit = smoothstep(.0,.072,min(t,reach-t)/habit.z);
    vec4 print_v = textureLod(silt,vec2(sheet.x*habit.x*1.52,sheet.y)+seed,lod);
    vec3 beer = exp(-k*(t*hit*richness)/(.063+.693*habit.x));
    result += vec3(.273,.172,.074)*print_v.b*etch*hit*beer;
    vec3 plane = normalize(vec3(.31/habit.x,.0,1./habit.z-.07347/habit.x));
    result = parting(result,beer,hit*2.*(print_v.a-.50196),incoming,axes*plane,etch);
    if (deposit==2) {
        result = banded(result,vec3(cell.x,0.,cell.z),vec3(rate.x,0.,rate.y),reach,seed,
                1./(.063+.693*habit.x),salt.r,light,true,k);
    } else if (deposit==4) {
        result = zoned_color(result,cell,vec3(rate.x,0.,rate.y),reach,seed,dust,depth,true);
    }
    return result;
}

void fragment() {
    if (grow_on>.5 && (grow_h < -999. || site.y>grow_h)) discard;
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
        vec3 coords = fold_map(cell);
        uv = vec2((wall ? coords.z*habit.z : coords.x*habit.x),coords.y);
        field = vec2(uv.x*1.48+.5*uv.y,uv.y*1.25-.23*uv.x)+vec2(seed,phase);
        if (looped) uv.y=sin(uv.y*1.57079633);
    }
    vec3 rough = texture(steps,field).rgb;
    vec3 grit = texture(steps,field.yx*2.07+.19).rgb;
    float lod = clamp(log2(.44*1024.*max(length(dFdx(cell.xy)),length(dFdy(cell.xy)))),0.,4.7);
    float frost = smoothstep(.173,.49,.69*rough.b+.31*grit.b+.12*wear);
    float iron = COLOR.r;
    float etch = clamp(wear*(.63+.42*frost)+.093*rough.b,.04,1.);
    vec2 slope = (rough.rg-.5)+.18*(grit.gr-.5);
    vec3 perturb = axes*vec3(slope.x-slope.y,slope.x+slope.y,.34*slope.x);
    vec3 surface = normalize(n+perturb*(.009+.046*etch));
    float nv = clamp(dot(v,surface),0.,1.);
    vec3 refraction_normal = normalize(n+.17*(surface-n));
    vec3 body;
    if (habit.y<.122) {
        // The small opaque buds account for most primitives. No exit
        // search, second bounce or inclusion work on these fragments.
        float side = max(abs(cell.x),abs(cell.y));
        float depth = mix(.91,.26,side)*richness;
        body = exp(-absorption(iron)*depth)*vec3(.52,.38,.243)*(.73+.34*rough.b);
    } else if (folded) {
        float scale_v = max(length(dFdx(uv)),length(dFdy(uv)));
        body = folded_body(v,refraction_normal,iron,etch,seed,clamp(log2(1024.*scale_v),.0,4.7));
    } else {
        body = carbonate(v,refraction_normal,iron,etch,seed,lod,int(round(COLOR.a*255.))-1);
    }
    vec3 refl = reflect(-v,surface);
    vec3 lights = studio(refl,.094+.45*etch);
    float f = .052+.47*pow(1.0-nv,4.7);
    vec3 pearl = mix(vec3(1.,.976,.921),vec3(1.09,.886,.621),.28+.62*etch);
    float face = clamp(.41+.49*surface.y-.34*surface.x,0.,1.);
    float prism = wall ? .0 : smoothstep(.42,.876,g.z);
    float split_face = mix(.55+.16*grit.b+.14*face,1.,prism);
    vec3 gloss = lights*pearl*f*mix(.74,1.,prism);
    gloss /= 1.+1.86*max(gloss.r,max(gloss.g,gloss.b));
    float foil = panel(dot(refl,vec3(.817,.575,.047))-.834,.012,.057+.08*etch);
    gloss += vec3(.057,.066,.081)*foil*smoothstep(-.32,.37,refl.z);
    if (deposit==1 && (habit.y>.131 || folded)) {
        gloss = tarnish(gloss,rough,refl,nv,seed,etch,body,uv);
    }
    // Retain the amber in a nearly pathless blade tip when it faces
    // the white panel. Roll off luminance while keeping hue ratios.
    float peak = max(body.r,max(body.g,body.b));
    body /= 1.+.68*max(.0,peak-.62);
    vec3 color = body*(1.0-f)*split_face+gloss;
    color += vec3(.038,.027,.015)*etch*frost*(.12+face*face);
    vec3 local = to_bed*site;
    vec4 foot = bed_span>.0 ? textureLod(host,.5+local.xz/bed_span,.6) : vec4(.0);
    float level = (foot.r/max(foot.a,.01)-.53)/.63;
    float shade = mix(1.,.276+.724*smoothstep(-.04,.23,local.y-level),foot.a);
    float scale_v = smoothstep(.042,.32,habit.y);
    float roof = (foot.b/max(foot.a,.01)-.34)/.43;
    float cover = foot.a*smoothstep(.028,.22,roof-local.y);
    vec3 mix_v = mix((color*.76+vec3(.052,.031,.013)*(.37+.64*face))*(1.-.36*cover),color,scale_v);
    ALBEDO = max(mix_v,vec3(0.))*mix(.33+.67*contact,contact,scale_v)*mix(.34+.66*shade,shade,scale_v);
    if (grow_on>.5) ALBEDO += sprout_light(site,(1.-nv)*(1.-nv),VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
}
