shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D profile : repeat_disable, filter_linear;
uniform mat3 slab;
uniform vec2 bed_extent;
uniform vec4 joint;
uniform vec4 parting;
uniform vec4 flags;
uniform int kind;
uniform float mouth;
uniform float phase;
#include "res://shaders/astra/amethyst2_arc.gdshaderinc"

#include "res://shaders/astra/common/limonite_rock.gdshaderinc"

varying vec3 site;
varying vec3 plane;
varying flat mat3 to_view;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(slab);
    to_view = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
    site = slab*VERTEX;
    plane = slab*NORMAL;
}

vec3 mapped(vec2 uv) {
    vec2 g = (texture(relief,uv).rg - vec2(0.5))*vec2(2.0,-2.0);
    return vec3(g,texture(stone,uv).g);
}

float vein(float x, float r) {
    return 1.0-smoothstep(0.0,r+0.62*fwidth(x),abs(x));
}

void fragment() {
    vec3 n = normalize(plane);
    vec3 w = COLOR.rgb*COLOR.rgb;
    w *= w;
    w /= max(0.00001,dot(w,vec3(1.0)));
    vec3 p = site*(0.478+0.17*flags.x)+phase;
    vec3 a = mapped(p.yz);
    vec3 b = mapped(p.xz);
    vec3 c = mapped(p.xy);
    vec3 grad = vec3(w.y*b.x+w.z*c.x, w.x*a.x+w.z*c.y, w.x*a.y+w.y*b.y);
    float rock = dot(w,vec3(a.z,b.z,c.z));
    vec3 second = 3.27*p+vec3(0.361,0.09,0.38);
    float speckle = dot(w,vec3(texture(stone,second.yz).g,texture(stone,second.xz).g,texture(stone,second.xy).g));
    float size = clamp((kind==0 ? 4.21 : 6.7)*speckle,0.25,1.77);
    vec2 uv = vec2(p.x+0.52*p.z,p.y-0.73*p.z);
    vec4 pocket = texture(fields,uv*0.52);
    vec4 chips = texture(fields,uv.yx*2.15);
    vec4 grit = texture(fields,(p.xz+vec2(-0.68,0.93)*p.y)*7.26);
    float stains = pocket.b-0.5;
    float fines = chips.b-0.50;
    float dust = 0.39*grit.b+0.19*grit.a+0.25*grit.r+0.17*grit.g;
    float seam = dot(site,joint.xyz)+joint.w+0.055*stains+0.013*fines;
    float joint_line = vein(seam,0.012+0.008*flags.y);
    float slit = dot(site,parting.xyz)+parting.w+0.048*stains-0.024*fines;
    float lip = vein(slit,0.022+0.048*flags.y);
    float hollow = 1.0-smoothstep(0.07,0.54,COLOR.a);
    float split = smoothstep(0.54,0.96,COLOR.a);
    float fault = 1.0-smoothstep(0.035,0.162,rock);
    float grain = clamp(rock*(kind==0 ? 4.2 : 6.42),0.18,1.9);
    float feeder = smoothstep(-0.15,0.33,stains+0.53*fines+0.2*flags.z);
    float rim = smoothstep(0.12,0.64,UV.y+0.31*stains+0.13*fines);
    float exposed = dot(n,vec3(cos(phase),0.17,sin(phase)));
    float crust = smoothstep(0.13,0.79,rim*0.47+0.50*stains+0.17*fines+0.16*flags.z+0.14*hollow-0.37*exposed);
    float cut = smoothstep(0.29,0.68,exposed+0.41*stains-0.26*fines);
    float oxide = (0.46*lip+vein(seam,0.057+0.064*flags.y)+0.4*fault)*feeder;
    vec3 iron = mix(vec3(0.14,0.045,0.012),vec3(0.37,0.153,0.047),pocket.b);
    vec3 host;
    if (kind==0) {
        // Fresh, granular quartzite with thin iron-stained crossings.
        vec3 fresh = mix(vec3(0.26,0.29,0.34),vec3(0.53,0.49,0.42),0.42+0.33*flags.x+0.42*stains);
        host = 0.378*mix(fresh,vec3(0.176,0.146,0.115),crust*0.89)*(0.91+0.31*cut);
        host = mix(host,iron,clamp(0.52*oxide,0.0,0.65));
        grain = 0.26+0.74*grain;
    } else {
        vec3 dark = mix(vec3(0.039,0.048,0.062),vec3(0.068,0.091,0.098),flags.x);
        vec3 warm = mix(vec3(0.083,0.049,0.031),vec3(0.198,0.138,0.092),flags.y);
        vec3 fresh = kind==1 ? dark : warm;
        vec3 rind = kind==1 ? vec3(0.13,0.108,0.081) : vec3(0.069,0.046,0.035);
        host = 0.61*mix(fresh,rind,crust)*(0.82+0.27*cut+0.46*stains);
        host = mix(host,iron,clamp(oxide*0.53,0.0,0.76));
        float vein_fill = vein(seam+0.008*fines,0.011+0.038*flags.w)*(1.0-feeder);
        host = mix(host,vec3(0.29,0.27,0.22),vein_fill*0.72);
    }
    float polish = 0.0;
    float inward = 0.0;
    if (mouth>0.0) {
        // A succession of silica fronts follows the actual cut, interrupted
        // by the two joints. The weathered outside has no polished bands.
        float dist = (UV.x-mouth)/(1.0-mouth);
        float contact = 1.0-smoothstep(0.0,0.10,UV.y);
        float wave = 0.086*sin(8.7*site.x+10.7*site.z+phase)+0.023*sin(29.3*site.x-37.1*site.z+phase);
        float warp = 0.13*stains+0.039*fines+wave*(0.58+0.55*flags.x);
        float edge = dist+warp;
        polish = contact*(1.0-smoothstep(0.63,0.93,edge))*smoothstep(-0.24,0.043,edge);
        float pinch = clamp(0.48+0.46*sin(4.0*site.z+6.6*site.x+phase)+0.33*stains,0.0,1.0);
        // Successive fronts advance by unequal amounts. The darker band
        // forks where one lobe temporarily ran ahead of the others.
        float lobe = edge+0.046*sin(8.2*edge+phase)+0.038*feeder;
        float lower = 0.151+0.126*flags.w;
        float shelf = 0.39+0.17*flags.z+0.12*pinch;
        float ledge = edge-shelf;
        float middle = smoothstep(lower-0.014,lower+0.047,lobe)-smoothstep(-0.04,0.0,ledge);
        float milk = vein(edge-0.052,0.165)+0.39*vein(lobe-lower,0.039)
                   + 0.66*vein(ledge+0.053,0.081)+0.79*vein(edge-0.704,0.042);
        float thread = vein(ledge,0.023+0.014*feeder)+vein(edge-0.748,0.026)
                     + 0.64*vein(lobe-0.127,0.018)+0.79*vein(ledge+0.182*pinch,0.016);
        vec3 cold = mix(vec3(0.056,0.063,0.154),vec3(0.093,0.212,0.226),flags.y);
        vec3 warm = mix(vec3(0.273,0.116,0.053),vec3(0.339,0.235,0.145),flags.w);
        vec3 silica = kind==1 ? cold : mix(warm,cold,kind==0 ? 0.53 : 0.13);
        vec3 chalcedony = mix(vec3(0.186,0.147,0.177),silica,clamp(0.22+middle+0.56*stains,0.0,1.0));
        vec3 onyx = mix(chalcedony,vec3(0.49,0.418,0.333),clamp(milk+0.17*fines,0.0,1.0));
        onyx = mix(onyx,vec3(0.032,0.016,0.041),clamp(0.92*thread,0.0,1.0));
        onyx += vec3(0.168,0.163,0.146)*vein(ledge+0.041*pinch+wave*0.13,0.012);
        host = mix(host,onyx*0.49,polish);
        grain = mix(grain,0.99+0.19*grain,polish);
        inward = 1.0-smoothstep(-0.26,0.083,dist);
        host = mix(host,vec3(0.059,0.037,0.084),inward);
    }
    if (mouth<0.0) {
        // Agate layers on both broken faces of the arc, from a milky
        // lavender lining to the gold-iron seam at the surviving rind.
        float layer = 0.50+0.50*UV.x+0.077*stains+0.027*fines;
        layer += 0.021*sin(11.0*site.x-7.9*site.y+phase)+0.014*sin(22.7*site.y+9.4*site.x);
        float rind = smoothstep(0.735,0.855,layer);
        float border = layer+0.031*sin(9.4*layer+phase+stains)+0.026*feeder;
        float veinlet = vein(layer-0.522+0.009*stains,0.011)+0.76*vein(border-0.292,0.017);
        float white = vein(layer-0.199,0.067)+0.59*vein(border-0.465,0.028)
                    + vein(layer-0.593,0.041)+0.39*vein(border-0.336,0.015);
        float gold = vein(layer-0.74,0.027)+0.62*vein(border-0.387,0.017);
        float black = vein(layer-0.342,0.041)+0.78*vein(border-0.677,0.037);
        vec3 lilac = mix(vec3(0.077,0.049,0.13),vec3(0.193,0.102,0.157),0.17+0.41*flags.w+0.24*float(kind==2));
        vec3 chalcedony = mix(vec3(0.039,0.012,0.074),lilac,smoothstep(0.08,0.5,layer));
        chalcedony *= (1.0-0.87*black)*(1.0-0.77*veinlet);
        chalcedony = mix(chalcedony,vec3(0.51,0.403,0.377),clamp(white,0.0,1.0));
        chalcedony = mix(chalcedony,vec3(0.563,0.231,0.051),clamp(gold,0.0,1.0));
        float vein_curve = 0.29*sin(3.1*site.y+phase+0.49*site.x)+0.12*sin(6.2*site.x+4.8*site.y);
        float seam_v = UV.y-vein_curve+0.14*stains+0.051*fines;
        // The narrow external feeder is worn through in places, with
        // patches of iron staining where the soft rock broke away.
        float surviving = smoothstep(0.26,0.72,pocket.b+0.52*fines-0.17*hollow+0.19*cut);
        float breadth = 0.072+0.066*surviving+0.029*stains;
        float spine = vein(seam_v,breadth)+0.34*vein(seam_v-0.19,0.027);
        vec3 filling = mix(vec3(0.052,0.031,0.072),vec3(0.129,0.061,0.171),pocket.b);
        host = mix(host,filling,clamp(spine*(0.39+0.61*surviving),0.0,1.0));
        float stain = vein(abs(seam_v)-0.78*breadth,0.021+0.017*feeder);
        host = mix(host,vec3(0.286,0.123,0.033),stain*(0.11+0.83*surviving));
        host = mix(chalcedony*0.51,host,rind);
        polish = (1.0-rind)*smoothstep(0.34,0.867,abs(UV.y));
        grain = mix(grain,0.97+0.25*grain,polish);
        inward = 1.0-smoothstep(0.013,0.235,layer);
    }
    vec3 base = mouth<0.0 ? unroll_arc(site) : site;
    float surface = mouth<0.0 ? (1.0-smoothstep(-0.75,-0.28,UV.x)) : (1.0-smoothstep(0.045,0.31,UV.y));
    float shade = texture(profile,0.5+base.xz/bed_extent).g*surface;
    float ao = (1.0-0.80*shade)*(1.0-0.48*hollow+0.30*split);
    float light = grain*(0.61+0.71*dust+0.37*fines+0.24*stains);
    light *= mix(0.52+0.48*size,1.0,polish);
    light *= 1.0-0.36*vein(slit+0.04*stains,0.010+0.006*fines);
    light *= (1.0-0.33*lip)*(1.0-0.49*joint_line)*(1.0-0.26*fault);
    light *= (1.0-0.21*chips.a)*(1.0-0.41*inward);
    if (limonite) {
        stain_rock(abs(base.y),1.0-shade,shade,slit<0.0 ? lip : joint_line,
                   pocket.rgb,dust,hollow,lip,oxide,host,ao);
    }
    ALBEDO = host*ao*max(0.054,light);
    grad += 0.39*vec3(grit.g-0.5,grit.r-0.5,grit.g-grit.r);
    NORMAL = normalize(to_view*(n+(grad-n*dot(n,grad))*(0.95-0.79*polish)));
    ROUGHNESS = clamp(0.88+0.14*fines-0.39*polish-0.08*split,0.38,0.98);
    SPECULAR = 0.125+0.15*polish;
    EMISSION = vec3(0.019,0.007,0.038)*shade*grain*(1.0-0.41*hollow)*0.46;
}
