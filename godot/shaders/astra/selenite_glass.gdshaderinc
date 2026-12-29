#include "res://shaders/astra/common/zoned.gdshaderinc"
uniform sampler2D tissue : repeat_enable, filter_linear_mipmap;
uniform float haze_level;
uniform float wear;
uniform bool hourglass;
uniform bool living;
#include "res://shaders/astra/common/rainbow.gdshaderinc"
varying vec2 rainbow_fan;
uniform int inclusion;
uniform sampler2D stone : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrain : repeat_disable, filter_linear;
uniform vec3 core;
uniform vec3 crust;
uniform vec4 bed;
uniform float shift;
uniform bool on_bone = false;
uniform bool free_body = false;
uniform vec3 dye;
uniform vec4 roots[12];
uniform vec4 turns[12];
uniform vec4 forms[12];
uniform int count;

// Each bent leaf carries a continuous tangent frame. Straight blades use
// flat interpolation so their ray and highlights remain exactly planar.
#ifdef SELENITE_CURVE
uniform float cleft_span;
#include "res://shaders/astra/selenite_bend.gdshaderinc"
varying vec4 spin;
varying mat3 frame;
#else
varying flat vec4 spin;
varying flat mat3 frame;
#endif
varying flat vec4 tab;
varying flat vec4 lot;
varying flat vec4 bevel;
varying flat float taper;
varying vec4 local;
varying vec3 site;
varying vec3 plate_normal;

#include "res://shaders/astra/selenite_ray.gdshaderinc"
#include "res://shaders/astra/selenite_sand.gdshaderinc"
#include "res://shaders/astra/selenite_cleft.gdshaderinc"
#ifdef SELENITE_BRINE
#include "res://shaders/astra/selenite_water.gdshaderinc"
#endif
#ifdef SELENITE_FALL
#include "res://shaders/astra/selenite_joint.gdshaderinc"
#endif

void vertex() {
#ifdef SELENITE_CURVE
    mat3 axes;
    unfurl(CUSTOM1,VERTEX,NORMAL,axes);
    bent = axes;
    spin = vec4(0,0,0,1);
#else
    spin = CUSTOM1;
#endif
    local = CUSTOM0;
    tab = vec4(UV,UV2);
    rainbow_fan = vec2(0);
    if (irid_area>0.0 && irid_area<0.9999) {
        rainbow_fan = vec2(floor(tab.z*0.5),fract(tab.w)*2.0);
        tab.z -= 2.0*rainbow_fan.x;
        tab.w = floor(tab.w);
    }
    // The alpha byte is a habit index, independent of the RGB fields.
    lot = vec4(COLOR.rgb,round(COLOR.a*255.0));
    bevel = vec4(0.13+0.39*lot.r,0.52-0.36*lot.r,0.43+0.51*lot.r,1.02-0.43*lot.r)*tab.x;
    taper = tab.x*0.11*(1.0-2.0*lot.r)/local.w;
    site = VERTEX;
    plate_normal = in_blade(NORMAL);
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*to_stone(vec3(1,0,0))),
                 normalize(m*to_stone(vec3(0,1,0))),
                 normalize(m*to_stone(vec3(0,0,1))));
}

// The fibrous light moves across the grain when the specimen turns.
// A sheet contributes only if the internal segment actually crosses it.
vec4 lamina(vec3 origin,vec3 direction,float limit,float z,float seed,float lod,float pixel) {
    vec3 n = vec3(0.071*(seed-0.5),0.021*(0.5-lot.r),1.0);
    float slope = dot(direction,n);
    float t = (tab.x*z-dot(origin,n))/(abs(slope)>0.0001 ? slope : 0.0001);
    vec3 p = origin+direction*clamp(t,0.0,limit);
    vec4 ply = textureLod(tissue,p.xy*vec2(0.345,0.138)+vec2(seed,lot.r+z),lod);
    float band = p.x*0.54+direction.x*2.23+z*0.23+seed*0.45-0.23+0.24*(ply.g-0.5);
    float lobe = exp2(-30.0*band*band);
    float cloud = smoothstep(0.41,0.86,ply.g+0.18*ply.a);
    float silk = ply.r*ply.r*(0.18+3.46*lobe)*(0.43+0.89*cloud);
    float chip = smoothstep(0.68,0.99,ply.a)*cloud;
    // The thin bright lip of a buried cleavage, with a second, fainter
    // terrace beyond it. Both break up before they reach the other edge.
    float slip = p.y-local.w*(0.27+0.55*seed)-p.x*(0.46*tab.y+0.31*z);
    slip += 0.13*(ply.g-0.5)+0.029*(ply.b-0.5);
    float width = 0.011+0.77*pixel;
    float break_line = 1.0-smoothstep(0.0,width,abs(slip));
    break_line += 0.46*(1.0-smoothstep(0.0,width,abs(slip+0.054+0.03*ply.b)));
    float sheet = smoothstep(-0.02,0.16,slip)*smoothstep(0.18,0.72,ply.r+0.41*ply.g);
    float glint = (break_line+0.08*sheet)*smoothstep(0.41,0.82,ply.g+0.29*ply.a)
                  *smoothstep(0.08,0.72,fract(7.84*seed));
    float inside = smoothstep(0.0,0.052,min(t,limit-t))*smoothstep(0.05,0.23,abs(slope));
    return vec4(silk,cloud,chip,glint)*inside;
}

// Sand grains trapped between growth layers make the rose translucent.
// Its light samples a short chord, without the distant cluster search.
vec3 rose_light(vec3 p,vec3 d,vec3 v,vec3 n,vec4 hit,vec4 skin,float lod) {
    vec3 m = p+d*(0.39*hit.w);
    vec3 end = p+d*hit.w;
    float level = clamp(m.y/local.w,0.0,1.0);
    float seed = lot.r;
    vec3 norm = frame*n;
    vec4 dust = textureLod(tissue,(m.xy+m.z*vec2(0.47,-0.73))*0.48+seed,lod+0.12);
    vec4 frost = textureLod(tissue,(end.xy-end.z*0.75)*vec2(0.22,0.43)-seed,lod);
    vec3 gravel = textureLod(stone,(m.xy+m.z*vec2(0.49,-0.20))*0.36+seed,lod).rgb;
    float grains = smoothstep(0.33,0.71,0.34*dust.a+0.41*dust.g+0.29*gravel.g);
    float contour = length(vec2(m.x,1.92*(level-0.40)));
    float lip = smoothstep(0.64,1.0,contour+0.22*(frost.g-0.41)+0.23*(dust.b-0.54));
    float sand = clamp(0.13+0.56*grains+0.34*lip,0.08,0.96);
    float key = max(0.0,dot(norm,vec3(-0.54,0.74,0.394)));
    float fill = max(0.0,dot(norm,vec3(0.82,0.38,0.423)));
    float sun = 0.21+0.83*key+0.47*fill;
    vec3 dye_sand = mix(dye,vec3(0.39,0.93,1.45),0.23);
    float distance_inside = min(hit.w,2.4)*(0.72+0.87*tab.z);
    vec3 tr = exp2(-dye_sand*distance_inside*1.36);
    vec3 clay = mix(core,vec3(0.78,0.47,0.23),0.23+0.68*dust.b);
    vec3 fleck = mix(clay,vec3(0.87,0.70,0.54),0.22*lip)*tr;
    fleck *= mix(0.49,1.63,smoothstep(0.26,0.61,gravel.g));
    float band = abs(d.x*2.35+m.x*0.56+0.28*(dust.r-0.5));
    float glow = (0.50+0.65*frost.r)*exp2(-22.0*band*band);
    vec3 crystal = tr*(0.041+0.145*frost.r+0.21*glow+0.12*sun);
    vec3 reflection = gallery(frame*reflect(-v,n),0.14);
    float edge = 1.0-abs(dot(v,n));
    float angle = 0.047+0.39*edge*edge*edge;
    float thickness = 1.0-exp2(-distance_inside*5.7);
    vec3 color = mix(crystal,sqrt(tr)*fleck*sun,sand*thickness);
    color += reflection*angle*(1.0-0.92*sand);
    float frost_rim = (1.0-smoothstep(0.0,0.09,abs(1.0-contour)))*skin.a;
    color += vec3(0.95,0.85,0.69)*(0.16*frost_rim+0.14*lip*grains*skin.r);
    float ground = textureLod(terrain,site.xz/vec2(3.2,2.4)+0.5,0.0).r;
    float ao = mix(0.33,1.0,smoothstep(0.14,0.79,level+0.063*dust.g));
    return color*ao*mix(0.36,1.0,smoothstep(0.0,0.14,site.y-ground));
}

// A seedling still bends the light into the rock at its foot. Its
// narrow faces get a single chord and no search for more distant blades.
vec3 small_blade(vec3 p,vec3 d,vec3 v,vec3 n,vec4 hit,vec4 skin,float pixel) {
    vec3 end = p+d*hit.w;
    vec3 at = site+to_stone(end-p)*tab.z;
    vec3 out_ray = refract(d,-hit.xyz,INDEX);
    if (dot(out_ray,out_ray)<0.001) out_ray = reflect(d,hit.xyz);
    vec3 travel = to_stone(out_ray);
    vec3 tr = exp2(-dye*min(4.0,hit.w)*(0.37+0.32*skin.g));
    float ground = textureLod(terrain,site.xz/vec2(3.2,2.4)+0.5,0.0).r;
    float t = clamp((at.y-ground)/max(0.001,-travel.y),0.0,0.48);
    vec3 rock = at+travel*t;
    float height = textureLod(terrain,rock.xz/vec2(3.2,2.4)+0.5,0.0).r;
    float soil = (1.0-smoothstep(0.015,0.124,rock.y-height))*smoothstep(-0.20,0.22,-travel.y);
    vec3 earth = textureLod(stone,(rock.xz+vec2(shift,-shift*0.3))*vec2(0.61,0.72),2.3).rgb;
    vec3 studio = PEARL*0.046+gallery(frame*out_ray,0.11)*0.109;
    vec3 light = mix(studio,core*earth*2.15,soil);
    float lit = clamp(dot(frame*n,vec3(-0.57,0.65,0.51))*0.54+0.51,0.0,1.0);
    vec3 mist = PEARL*(0.092+0.23*lit+0.19*skin.r);
    light = mix(light*tr,mist*sqrt(tr),0.19+0.36*lot.g);
    float rim = min(abs(edge_distance(p)),abs(edge_distance(end)));
    light += PEARL*sqrt(tr)*(0.082+0.32*lit)*(1.0-smoothstep(0.0,0.045+min(0.16,pixel),rim));
    float fresnel = 0.045+0.21*pow(1.0-clamp(dot(v,n),0.0,1.0),4.0);
    light = mix(light,gallery(frame*reflect(-v,n),0.12),fresnel);
    float heel = smoothstep(0.06,0.67,p.y/local.w);
    return light*(0.49+0.51*heel)*mix(0.27,1.0,smoothstep(0.0,0.041,site.y-ground));
}

// A smaller foreground blade can cover the mineralised crystal. Refract
// at the second entry and intersect its internal feature once. If two
// blades overlap, the new chord already starts inside the other one.
#ifdef SELENITE_BRINE
vec4 buried(vec3 p,vec3 travel,float lod,int id,vec3 back) {
    vec4 lead = forms[id];
    vec3 d = rotate_q(turns[id],travel);
#else
vec4 buried(vec3 p,vec3 travel,float lod) {
    vec4 lead = forms[0];
    vec3 d = rotate_q(turns[0],travel);
#endif
    vec3 o = vec3(p.x,p.z,p.y-p.x*lead.z);
    vec3 lower = vec3(-1.0,-lead.y,free_body ? 0.0 : -0.19);
    vec3 upper = vec3(1.0,lead.y,lead.x-abs(lead.z));
    vec3 gap = min(upper-o,o-lower);
    if (min(gap.x,min(gap.y,gap.z))<0.0002) {
        vec3 n = gap.x<gap.y ? vec3(sign(o.x),0,0) : vec3(0,0,sign(o.y));
        if (gap.z<min(gap.x,gap.y)) {
            n = normalize(vec3(-lead.z,1,0))*(o.z>0.5*upper.z ? 1.0 : -1.0);
        }
        if (dot(n,d)<0.0) d = refract(d,n,1.0/INDEX);
    }
    vec3 u = vec3(d.x,d.z,d.y-lead.z*d.x);
    vec3 far_v = mix(o-lower,upper-o,step(vec3(0.0),u))/max(abs(u),vec3(0.00001));
    float dist = min(far_v.x,min(far_v.y,far_v.z));
    if (dist<0.002) return vec4(0.0);
#ifdef SELENITE_BRINE
    return brine(p,d,dist,id,lod,back);
#else
    if (hourglass) {
        vec4 sand = ochre(p,d,dist,lod,0.62);
        sand.rgb *= exp2(-dye*dist*roots[0].w*0.65);
        return sand;
    }
    return cleft(p,d,dist,lod,0.19);
#endif
}

vec3 illuminate(vec3 v,float pixel) {
    vec3 p = local.xyz;
    float lod = clamp(log2(225.0*pixel),0.14,5.9);
    float seed = lot.r;
    float age = min(1.0,lot.b+wear*0.14);
    vec3 n = normalize(plate_normal);
    vec2 uv = vec2(p.x+0.60*p.z,p.y-0.4*p.z)*vec2(0.36,0.144)+vec2(seed,seed*6.28);
    vec4 skin = textureLod(tissue,uv,lod);
    vec4 tooth = textureLod(tissue,uv+vec2(0.0025+0.24*pixel,0.0),lod);
    vec2 slope = vec2(0.17*(skin.b-tooth.b)+0.021*(skin.r-0.5),0.034*(skin.g-0.5));
    slope += vec2(p.x,(p.y/local.w-0.5))*0.022*(seed-0.24);
    vec3 polish = normalize(n+vec3(slope,0.0)*(0.28+age));
    if (dot(polish,v)<0.004) polish = n;
    vec3 d = refract(-v,polish,1.0/INDEX);
    vec4 hit = escape(p,d);
    if (lot.a==PETAL) return rose_light(p,d,v,polish,hit,skin,lod);
    if (lot.a==SEEDLING) return small_blade(p,d,v,polish,hit,skin,pixel);
    vec3 end = p+d*hit.w;
    vec3 mid = p+d*(hit.w*0.5);
    float level = mid.y/local.w;
    vec4 cloud = textureLod(tissue,(mid.xy+mid.z*vec2(0.63,-0.41))*vec2(0.37,0.22)+seed,lod+0.47);
    vec3 r = reflect(d,hit.xyz);
    float incidence = dot(d,hit.xyz);
    float tir = 1.0-smoothstep(0.735,0.80,incidence);
    vec3 exit_site = end;
    float reach = hit.w;
    vec3 exit_n = hit.xyz;
    vec3 last = d;
    if (tir>0.0) {
        vec4 again = escape(end-hit.xyz*0.0002,r);
        reach += again.w*tir;
        exit_site += r*again.w*tir;
        exit_n = again.xyz;
        last = r;
    }
    vec3 out_ray = refract(last,-exit_n,INDEX);
    bool trapped = dot(out_ray,out_ray)<0.001;
    if (trapped) out_ray = reflect(last,exit_n);
    vec3 at = site+to_stone(exit_site-p)*tab.z;
    vec4 behind = vec4(0.0);
    if (tab.z>0.087 && !trapped) {
        vec4 primary;
        vec3 travel = to_stone(out_ray);
#ifdef SELENITE_CURVE
        behind = through_cluster(at,travel,-1,primary);
#else
        behind = through_cluster(at,travel,int(tab.w+0.5),primary);
#endif
#ifdef SELENITE_BRINE
        int id = primary.w<0.0 ? 1 : 0;
        if (primary.w!=0.0) {
            float detail = max(0.75,lod+log2(tab.z/roots[id].w)+0.68);
            vec4 mark = buried(primary.xyz,travel,detail,id,behind.rgb);
#else
        if (primary.w>0.0 && (inclusion!=0 || hourglass)) {
            float detail = max(0.75,lod+log2(tab.z/roots[0].w)+0.68);
            vec4 mark = buried(primary.xyz,travel,detail);
#endif
            behind.rgb = mix(behind.rgb,mark.rgb,mark.a*0.86);
        }
    }
    float near_bed = 1.0;
#ifdef SELENITE_FALL
    // The down-growing blade is entirely outside the matrix footprint.
    if (lot.a!=4.0) {
#else
    if (on_bone) {
        near_bed = 0.39*max(0.0,mid.y/local.w-0.09);
    } else if (!free_body) {
#endif
        vec3 travel = to_stone(out_ray);
        near_bed = site.y-textureLod(terrain,site.xz/vec2(3.2,2.4)+0.5,0.0).r;
        float drop = at.y-textureLod(terrain,at.xz/vec2(3.2,2.4)+0.5,0.0).r;
        float t = clamp((dot(at,vec3(-bed.z,1.0,bed.w))-0.09)/max(0.001,-travel.y),0.0,2.6);
        vec3 rock = at+travel*t;
        float ground = textureLod(terrain,rock.xz/vec2(3.2,2.4)+0.5,0.0).r;
        t = clamp((at.y-ground)/max(0.001,-travel.y),0.0,2.6);
        rock = at+travel*t;
        float burial = smoothstep(-0.49,-0.23,ground)*smoothstep(0.0,0.11,-travel.y)
            * (1.0-smoothstep(0.05,0.21,rock.y-textureLod(terrain,rock.xz/vec2(3.2,2.4)+0.5,0.0).r));
        if (drop<0.0) {
            float factor = max(0.0,near_bed)/max(0.001,near_bed-drop);
            rock = mix(site,at,factor);
            reach *= mix(0.18,1.0,factor);
            t = 0.0;
            burial = 1.0;
        }
        if (burial>0.0) {
            vec3 earth = textureLod(stone,(rock.xz+vec2(shift,-shift*0.3))*vec2(0.61,0.72),1.85).rgb;
            vec3 diffuse = mix(crust,core,smoothstep(0.32,0.58,earth.g))*earth*2.15;
            behind = mix(behind,vec4(diffuse,1.0),burial*(1.0-behind.a*smoothstep(0.0,0.42,t)));
        }
    }
    vec3 offset = (frame*(in_blade(site)))*0.26;
    vec3 sky = normalize(frame*out_ray+offset);
    vec3 ray = normalize(frame*r+offset);
    vec3 shine = normalize(frame*reflect(-v,polish)+offset*vec3(1.48,1.08,1.0));
    vec3 warm = vec3(1.0,0.924,0.78);
    float rear = 0.5+0.5*dot(frame*hit.xyz,vec3(-0.49,0.68,-0.54));
    float vault = smoothstep(-0.69,0.86,sky.y-0.21*sky.x);
    vec3 room = vec3(0.036,0.053,0.077)*(0.19+vault+0.56*rear);
    room += gallery(sky,0.125)*(0.126+0.18*tir);
    room += gallery(ray,0.11)*(0.043+0.17*tir);
    if (trapped) room *= 0.39+0.43*rear;
    vec3 light = mix(room,behind.rgb,behind.w*0.91);
    float heel = max(1.0-smoothstep(0.0,0.12,near_bed),1.0-smoothstep(0.07,0.39,level+0.11*(cloud.g-0.5)));
    if (free_body) heel = 0.0;
#ifdef SELENITE_FALL
    if (lot.a==4.0) heel = 0.0;
#endif
    // Distinguish water-clear and satin-grown lamellae without burning
    // out the edge or erasing an earlier crystal behind the first one.
    float nap = clamp(0.75*haze_level+0.25*lot.g+0.052*wear,0.0,1.0);
    float water = min(8.0,reach)*(0.51+2.12*tab.z)*(0.58+0.89*cloud.g);
    water *= 0.79+0.33*nap;
    light = mix(light,room,0.13*nap);
#ifdef SELENITE_CURVE
    // At either weld the leaves are in optical contact. Light travels
    // through a thicker stack, even on a face-on view of its outer skin.
    // Measure both ends in the parent sword, including on short steps.
    float height = (mid.y*tab.z+tab.w)/cleft_span;
    float bonded = 1.0-smoothstep(0.0,0.24,min(height,1.0-height));
    water *= 1.22+1.31*bonded;
    light *= 0.76+0.26*cloud.g;
#endif
    vec3 trans = exp2(-dye*water);
    vec3 body = trans*light;
    float edge = edge_distance(end);
    float trace = 1.0-smoothstep(0.0,0.026+pixel,abs(edge));
    body += sqrt(trans)*PEARL*(0.10+0.44*rear)*trace*(0.24+cloud.a);
    vec4 front_ply = lamina(p,d,hit.w,0.61,fract(seed+0.74),lod,pixel);
    vec4 sheets = lamina(p,d,hit.w,-0.56,seed,lod,pixel)
                + lamina(p,d,hit.w,0.027,fract(seed+0.48),lod,pixel)+front_ply;
    float mist = (0.006+nap*nap*0.47+heel*0.54)*(0.25+0.56*cloud.g+0.30*sheets.y);
    float opacity = 1.0-exp2(-water*mist);
    float lustre = (0.019+0.212*nap)*sheets.x + (0.003+0.013*nap)*sheets.y
                 + (0.051+0.094*nap)*sheets.z;
    if (living) {
        // A front travels along the fibre axes. Offsets arise from the
        // stepped cleavage, so a passing silver flash is never planar.
        float phase = fract(TIME*0.205+0.098*seed);
        float crest = level-(-0.49+1.94*phase)+0.085*mid.x+0.061*(cloud.r-0.5);
        float wave = exp2(-101.0*crest*crest)+0.36*exp2(-202.0*(crest+0.18)*(crest+0.18));
        float bundle = (0.31+1.84*skin.r*skin.r)*(0.51+0.63*front_ply.x+0.36*cloud.a);
        body += vec3(0.81,0.96,1.21)*wave*bundle*sqrt(trans)*smoothstep(0.0,0.36,hit.w);
    }
    float tint = smoothstep(0.0,0.44,hit.w);
    vec3 silk = mix(PEARL,warm,0.17+0.55*cloud.g);
    body = mix(body,mix(sqrt(trans),trans,0.55)*silk*(0.13+rear*0.54),opacity);
    body += silk*sqrt(trans)*(lustre*tint+cloud.r*0.09*opacity);
    body += silk*sqrt(trans)*sheets.w*(0.028+0.18*age)*(0.22+cloud.r);
    if (wear>0.0) {
        float scuffed = smoothstep(0.53,0.77,skin.a+0.21*cloud.g+0.12*wear);
        float high = smoothstep(0.43,0.84,level+0.154*skin.b);
        vec3 frost = vec3(0.61,0.66,0.72)*sqrt(trans)*(0.33+0.81*skin.g);
        body = mix(body,frost,scuffed*wear*(0.035+0.137*high));
    }
    body += (1.0-trans)*sqrt(trans)*silk*(0.064+0.073*rear);
    float rim = 1.0-smoothstep(0.0,0.013+pixel*0.73,abs(edge_distance(p)));
    float facing = clamp(dot(v,polish),0.0,1.0);
    float fresnel = 0.047+0.83*pow(1.0-facing,4.7);
    // The thin side facets stay glossy. The large cleavage planes are
    // striated and scatter the peak of a reflected window as it crosses.
    float plane_face = smoothstep(0.82,0.99,abs(n.z));
    float scuff = plane_face*(0.39+0.36*age+0.47*skin.g);
    vec3 reflection = windows(shine,0.037+0.063*age,1.0-0.64*plane_face);
    reflection /= 1.0+(0.078+0.259*scuff)*max(reflection.x,max(reflection.y,reflection.z));
#ifdef SELENITE_CURVE
    reflection *= 1.0-plane_face*(0.62-0.48*skin.r);
    float peak = max(reflection.r,max(reflection.g,reflection.b));
    reflection /= 1.0+fresnel*peak*(0.15+0.24*scuff);
    body += silk*sqrt(trans)*(0.47+0.67*age)*tint*(0.19*sheets.w+0.24*sheets.x);
#endif
    float lit = clamp(0.43+0.40*dot(frame*n,vec3(-0.68,0.56,0.47))+0.18*skin.r,0.0,1.0);
#ifdef SELENITE_FALL
    if (lot.a==4.0 || tab.w<0.5) {
        // The aligned fibres survive for some distance into the tip.
        // Their ends sit on different internal laminae in the glass.
        float hair = clamp(0.54*skin.r+0.21*sheets.x+0.31*cloud.g,0.0,1.0);
        float join = lot.a==4.0 ? level : 1.0-level+tab.y*mid.x/local.w-abs(tab.y)/local.w;
        float lengthwise = join+0.18*(cloud.g-0.5)+0.29*(hair-0.51);
        float pack = 1.0-smoothstep(0.01,lot.a==4.0 ? 0.44 : 0.27,lengthwise);
        vec3 spar = exp2(-dye*0.42)*silk*(0.091+0.38*lit+0.13*rear);
        body = mix(body,spar*(0.36+1.23*hair),pack*0.62);
        // The returning sword is the fifth principal blade. Its small
        // shoulders have scattered fibres but no roots of their own.
        if ((tab.w==0.0 || tab.w==4.0) && (join<0.58 || tir>0.0)) {
            int base = tab.w==0.0 ? 0 : 8;
            if (tir>0.0) {
                vec4 inside = joint(end,r,length(exit_site-end),base,lod);
                body = mix(body,inside.rgb*sqrt(trans),tir*inside.a);
            }
            vec4 inside = joint(p,d,hit.w,base,lod);
            body = mix(body,inside.rgb,inside.a);
        }
        reflection *= 1.0-0.54*pack;
    }
#endif
    if (inclusion!=0 && tab.w<0.5) {
        vec3 fibre_light = silk*sqrt(trans)*tint*((0.076+0.17*lot.g)*front_ply.x
                +0.011*front_ply.y+0.13*front_ply.z+0.058*front_ply.w);
        vec3 veil = max(vec3(0),body-fibre_light);
        if (tir>0.0) {
            vec4 folded = cleft(end,r,length(exit_site-end),lod,0.19);
            veil = mix(veil,folded.rgb*sqrt(trans),tir*folded.a);
        }
        if (inclusion==1) {
            vec4 distant = cleft(p,d,hit.w,lod,-0.36);
            veil = mix(veil,distant.rgb,distant.a*0.46);
        }
        vec4 cut = cleft(p,d,hit.w,lod,0.19);
        body = mix(veil,cut.rgb,cut.a)+fibre_light;
    }
    if (hourglass && tab.w<0.5) {
        vec4 sand = ochre(p,d,hit.w,lod,lit);
        body = mix(body,sand.rgb*sqrt(trans),sand.a);
    }
#ifdef SELENITE_BRINE
    if (tab.w<1.5) {
        int arm = int(tab.w+0.5);
        vec3 gauze = silk*sqrt(trans)*tint*(0.11*front_ply.x+0.08*front_ply.z+0.043*front_ply.w);
        vec3 base = max(vec3(0),body-gauze);
        if (tir>0.0) {
            vec4 reverse = brine(end,r,length(exit_site-end),arm,lod,base);
            base = mix(base,reverse.rgb*sqrt(trans),tir*reverse.a);
        }
        vec4 wet = brine(p,d,hit.w,arm,lod,base);
        body = mix(base,wet.rgb,wet.a)+gauze;
    }
#endif
    if (irid_area>0.0) {
        float strength = mix(1.54,0.38,smoothstep(0.38,1.0,irid_area));
        body += rainbow(rainbow_fan,p.xy,facing,skin.gar,seed,strength);
    }
    vec3 color = body*(1.0-fresnel)*(1.0-0.58*heel)+reflection*fresnel;
    color += lit*PEARL*(rim*(0.067+0.237*skin.b)+0.009*age*skin.g);
    float contact = mix(0.53,1.0,smoothstep(-0.008,0.066,near_bed));
    return max(vec3(0.0),color)*contact;
}

void fragment() {
    vec3 v = normalize(transpose(frame)*VIEW);
    float pixel = max(0.0001,length(fwidth(local.xyz))*0.6);
    ALBEDO = illuminate(v,pixel);
}
