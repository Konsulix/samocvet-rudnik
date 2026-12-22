shader_type spatial;
render_mode cull_back, unshaded;

// A conductor sees the studio in the mirror direction. Only the crust
// scatters diffuse light. No screen read, transparent coat or interior ray.
#include "res://shaders/astra/common/rainbow.gdshaderinc"
uniform sampler2D etch : filter_linear_mipmap, repeat_enable;
uniform sampler2D section : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler3D surrounds : filter_linear, repeat_disable;
uniform vec3 volume_origin;
uniform float volume_scale;
uniform vec4 surface; // roughness, oxidation, seed phase, damage
uniform vec3 abrasion;
uniform vec2 tide;
uniform vec4 deposition;
uniform int variety;
uniform int magic;

varying vec3 site;
varying vec3 local_n;
varying float distance_to_drop;
varying flat mat3 into_view;

void vertex() {
    site = VERTEX;
    local_n = NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    into_view = m*(1.0/length(m[0]));
    distance_to_drop = 0.0;
    if (deposition.w>0.) {
        distance_to_drop = length((VERTEX-deposition.xyz)*vec3(1.,1.14,0.84))/deposition.w;
    }
}

float strip(float x,float width,float penumbra) {
    return 1.0-smoothstep(width-penumbra,width+penumbra,abs(x));
}

vec3 reflectors(vec3 r,float roughness) {
    float blur = 0.012+0.191*roughness;
    float h = r.y-0.234*r.x+0.09*r.z;
    vec3 e = mix(vec3(0.048,0.037,0.052),vec3(0.56,0.66,0.91),
                 smoothstep(-0.15,0.91,h));
    float sweep = strip(h-0.205,0.136,blur);
    e += vec3(0.93,0.90,0.86)*sweep;
    e += vec3(0.41,0.34,0.38)*strip(h+0.71+0.18*r.x,0.16,blur+0.12);
    e += vec3(0.76,0.61,0.56)*strip(h+0.26-0.28*r.x,0.053,blur+0.06);
    float key = dot(r,normalize(vec3(-0.81,0.79,0.37)));
    e += vec3(1.81,1.66,1.71)*smoothstep(0.72-blur,0.91+0.35*blur,key);
    float flag = strip(r.x+0.32*r.z+0.19,0.154,blur);
    e *= 1.0-0.93*flag*smoothstep(-0.35,-0.01,h);
    float rim = dot(r,normalize(vec3(0.76,0.34,-0.78)));
    e += vec3(2.56,2.88,3.54)*smoothstep(0.83-blur,0.94+0.32*blur,rim);
    float tall = strip(r.x-0.47*r.z+0.035,0.095,blur);
    e += vec3(2.84,2.73,2.66)*tall*smoothstep(-0.56,-0.17,h)*(1.-0.68*roughness);
    e += vec3(4.67,4.2,3.8)*smoothstep(0.958-0.071*roughness,0.997,
                dot(r,normalize(vec3(-0.38,0.33,-0.91))))*(1.-0.71*roughness);
    return mix(e,vec3(0.41,0.385,0.415),roughness*roughness*0.68);
}

// The reflected ray opens onto an impossible chamber. The nested ribs
// belong to the reflected space, so their vanishing point moves on a turn.
vec4 mirage(vec3 r,vec3 p,float seed,bool pair,vec2 warp) {
    vec2 q = vec2(p.x*0.88,p.y*0.94-(pair ? 0.663 : 0.07))+r.xy*vec2(0.66,0.55);
    q += vec2(0.053*sin(seed),-0.032)+warp;
    if (pair) q+=vec2(0.17*cos(seed*1.14),0.139*p.x);
    // Consecutive archways in perspective. A low pool catches their
    // reflection. Only undisturbed parts of the saw face see the vault.
    float floor_k = 1.-smoothstep(-0.066,-0.011,q.y);
    q.x += floor_k*0.014*sin(q.y*128.+0.46*TIME+4.8*q.x);
    q.y += 0.038*sin(6.7*q.x+seed)+floor_k*0.019*sin(61.*q.y+TIME*0.53);
    float h = max(q.y,-2.61*q.y);
    float arch = h<0.58*abs(q.x) ? abs(q.x) :
        (sqrt(h*h+0.6636*q.x*q.x)-0.58*h)/0.6636;
    float range_k = log2(max(arch,0.044))*1.146+0.32;
    float soft = clamp(fwidth(range_k)*0.66+0.041+0.067*floor_k,0.052,0.247);
    float t = fract(range_k);
    float ribs = strip(t-0.46,0.124,soft);
    float seam = strip(t-0.34,0.021,soft*0.8);
    float groove = strip(t-0.62,0.036,soft);
    float moss = 0.48+0.51*sin(21.*q.x-4.1*q.y+2.6*sin(27.*arch+seed));
    vec3 wall = mix(vec3(0.003,0.058,0.052),vec3(0.026,0.291,0.169),moss);
    wall *= 0.31+1.39*ribs-0.29*groove;
    wall += vec3(0.31,0.51,0.38)*seam;
    wall += vec3(0.085,0.14,0.104)*strip(t-0.82,0.059,soft+0.074);
    wall = mix(wall,vec3(0.23,0.49,0.298),1.-smoothstep(0.019,0.151,arch));
    wall += vec3(0.63,0.47,0.32)*exp(-25.*length(q*vec2(1.09,0.68)));
    wall *= 1.-floor_k*0.42;
    float veil = 0.96-0.71*smoothstep(0.32,0.97,arch);
    return vec4(wall,veil);
}

// Interference adds a reflected lobe to the fixed copper. The nominal area
// comes from the interpolated distance on the unanimated skin.
vec3 peacock(float d,vec2 q,vec4 pits,float cosine,float seed,vec3 incident) {
    if (d>1.47 && irid_area<1.) return vec3(0.);
    float contour = 0.17*sin(3.1*q.y+seed)+0.13*sin(4.8*q.x);
    float edge = d+contour+0.43*(pits.b-0.5);
    float mask = irid_area>=1.0 ? 1.0 : 1.0-smoothstep(0.76,1.13,edge);
    float depth = 0.549+0.23*sin(5.1*q.x+3.2*pits.b)+0.242*cos(7.5*q.y);
    depth += 0.093*sin(7.61*q.x+8.8*q.y+seed);
    depth = (depth+0.37*(pits.b-0.5)-0.21*edge)*sqrt(0.64+0.36*cosine*cosine);
    vec3 wave = rainbow(vec2(0.,1.),q,cosine,pits.rgb,fract(seed),0.38);
    vec3 skin = mix(vec3(0.186,0.017,0.194),vec3(0.038,0.098,0.61),smoothstep(0.38,0.612,depth));
    skin = mix(skin,vec3(0.012,0.428,0.34),smoothstep(0.62,0.893,depth));
    float gleam = 0.16+0.84*smoothstep(0.27,0.637,depth);
    return mask*gleam*(skin+0.21*wave)*(0.181+min(incident,vec3(1.18))*0.32);
}

void fragment() {
    float seed = surface.z;
    float kind = UV.y;
    bool cut = kind>4.5 && kind<6.5;
    bool polished = kind>5.5 && kind<6.5;
    vec3 p = site+seed;
    vec3 axis = normalize(local_n);
    vec3 w = axis*axis;
    w *= w;
    w /= max(0.001,dot(w,vec3(1.)));
    vec2 q = vec2(p.x-0.52*p.z,p.y+0.61*p.z);
    if (cut) {
        q = UV2*(polished ? vec2(0.54,0.82) : vec2(1.11,0.81))+seed;
        p = vec3(q,0.);
        w = vec3(0.,0.,1.);
    }
    vec4 x = texture(etch,p.zy*1.41);
    vec4 y = texture(etch,p.xz*1.41);
    vec4 z = texture(etch,p.xy*1.41);
    vec4 grain = w.x*x+w.y*y+w.z*z;
    vec4 cloud = texture(etch,q*0.53);
    vec4 dust = texture(etch,q*4.85+seed);
    vec3 slope = w.x*vec3(0.,x.g-0.5,x.r-0.5) + w.y*vec3(y.r-0.5,0.,y.g-0.5)
            + w.z*vec3(z.r-0.5,z.g-0.5,0.);
    slope += 0.37*(dust.rgb-0.5)+0.38*(cloud.rgb-0.5);
    float pits = clamp(grain.a+0.41*dust.a,0.,1.)*(cut ? 0.32 : 1.);
    float polished_high = kind>3.5 && kind<4.5 ? 1.-smoothstep(0.13,0.69,COLOR.r) : 0.;
    pits *= 1.-0.71*polished_high;
    float wear = 0.56*COLOR.r+0.44*surface.x;
    float ridge = kind>7.5 ? smoothstep(0.784,0.983,UV.x) : 0.;
    wear *= 1.-0.78*ridge;
    float waterline = 0.;
    float surge = 0.;
    if (magic==1) {
        float rise = 0.398+0.243*sin(0.92*TIME+seed)+0.059*sin(1.83*TIME+2.91*site.x);
        float age = (site.y-tide.x)*tide.y+0.096*site.x+0.19*(cloud.b-0.5)+0.07*sin(5.2*site.x+seed);
        float diff = age-rise+0.09*(grain.b-0.5);
        surge = 1.-smoothstep(-0.04,0.086,diff);
        waterline = strip(diff+0.022,0.016,0.021);
    }
    // Broad stretches of exposed metal carry a single reflection. Keep
    // the fine pitting on weathered shoulders and in the old crust.
    float clean = 0.;
    if (!cut) {
        float bank = texture(etch,q*0.143).b;
        float stain = 0.52*bank+0.24*cloud.b+0.24*wear+0.22*(surface.y-0.5);
        clean = 1.-smoothstep(0.362,0.663,stain+(variety==0 ? 0. : 0.064));
        if (kind>3.5 && kind<4.5) clean *= 0.41+0.54*polished_high;
        clean *= 1.-surge;
        pits *= 1.-0.90*clean;
        slope *= 1.-0.74*clean;
        wear *= 1.-0.43*clean;
    }
    float rough = clamp(0.038+0.44*wear+0.37*pits+0.13*(cloud.b-0.5),0.07,0.89);
    float scuff = max(COLOR.a,polished_high*(0.39+0.21*grain.b));
    float scratch = 0.;
    float gouge = 0.;
    vec2 scrape = vec2(q.x+q.y*0.47,q.y-q.x*0.47);
    if (cut || surface.w>0.) {
        vec4 grit = texture(etch,scrape*vec2(0.37,8.34));
        scuff = smoothstep(0.046,0.94,scuff+surface.w*(0.59*grit.b-0.29));
        if (cut) {
            rough = 0.13+0.14*grit.b+0.21*scuff;
            slope = 0.082*slope+0.11*(grit.rgb-0.5);
        }
    }
    if (surface.w>0.) {
        // A pick skids along the ridge, stripping flakes from the crust.
        // One lip reflects the lamp while the opposite lip stays dark.
        vec3 delta = site-abrasion;
        vec2 u = normalize(vec2(0.81*cos(seed+0.4),0.58));
        vec2 v = vec2(-u.y,u.x);
        float along = dot(delta.xy,u)+0.25*delta.z;
        float across = dot(delta.xy,v)+0.11*delta.z+0.018*(grain.b-0.5)+0.13*along*along;
        float spread = 0.138+0.87*surface.w;
        vec2 pos = vec2(along,across)/spread;
        float length_k = length(vec3(pos.x*1.83,pos.y*4.85,delta.z*1.82));
        float value = 1.-smoothstep(0.49,0.98,length_k+0.54*(dust.b-0.5)+0.72*(grain.b-0.5));
        float order = pos.y+0.012*sin(seed*2.7+pos.x*4.4);
        float hair = abs(fract(39.1*order+0.18*pos.x+0.078*dust.r)-0.5);
        float dent = order+0.031*pos.x;
        float furrow = strip(dent,0.016,0.013)+0.58*strip(order+0.081-0.09*pos.x,0.009,0.008);
        float lip = max(strip(dent+0.026,0.009,0.009),strip(dent-0.024,0.006,0.006));
        lip += 0.41*smoothstep(0.24,0.49,hair)*(1.-smoothstep(0.26,0.68,fwidth(order)*39.1));
        float scars = max(0.,value*(0.36+0.87*surface.w)*(0.64+0.59*grain.b));
        scuff = max(scuff,clamp(scars*(0.56+0.55*lip),0.,1.));
        scratch = value*lip*(0.62+0.42*dust.b);
        gouge = value*furrow*(0.45+0.68*surface.w);
        slope += (scratch-gouge)*vec3(v,0.)*0.72;
        rough = mix(rough,0.32+0.21*dust.b,scuff*0.78);
    }
    float etching = UV.x*(kind>7.5 ? 7.3 : 11.7);
    float resolve = 1.-smoothstep(0.21,0.61,fwidth(etching));
    vec3 grating = (dFdx(VERTEX)*dFdx(UV.x)+dFdy(VERTEX)*dFdy(UV.x))*64.;
    grating /= max(0.001,length(grating));
    vec3 n = normalize(NORMAL+into_view*slope*(0.022+0.167*wear+0.199*pits)
        +0.033*(1.-0.61*clean)*resolve*grating*sin(6.28318*etching+1.6*grain.b));
    vec3 r = reflect(-VIEW,n);
    float cosine = clamp(dot(VIEW,n),0.,1.);
    float grazing = pow(1.-cosine,5.);
    vec3 ray = normalize(r+into_view*site*(cut ? 0.39 : 0.199));
    vec3 incident = reflectors(ray,rough);
    if (cut) incident = 0.074+1.12*incident/(1.+0.61*incident);
    vec3 loc = (site-volume_origin)*volume_scale+0.5;
    vec3 dir = transpose(into_view)*r*volume_scale;
    vec3 bias = axis*volume_scale;
    vec2 hit = texture(surrounds,loc+0.086*bias+0.124*dir).rg;
    hit = max(hit,0.81*texture(surrounds,loc+0.067*bias+0.292*dir).rg);
    vec2 occlusion = texture(surrounds,loc+0.167*bias).rg;
    float cavity = clamp(occlusion.x+occlusion.y+0.52*pits,0.,1.);
    incident = mix(incident,incident*vec3(0.47,0.161,0.123)+vec3(0.122,0.049,0.04),0.83*hit.r);
    incident = mix(incident,vec3(0.13,0.152,0.177)*(0.54+cloud.b),0.79*hit.g);

    float bite = 0.39*cloud.b+0.27*grain.b+0.11*dust.b+0.19*pits+0.27*COLOR.r;
    bite += 0.19*cavity+0.25*(surface.y-0.5);
    if (kind>6.5 && kind<7.5) bite+=0.082;
    bite -= ridge*0.28+0.071*(1.-smoothstep(0.037,0.29,surface.x));
    if (kind>3.5 && kind<4.5) bite+=0.028-0.09*polished_high;
    bite -= clean*(0.25-0.12*cavity);
    float seam = 1.;
    if (cut) {
        bite = 0.282+0.34*(cloud.b-0.5)+0.25*(grain.b-0.5)+0.307*COLOR.r;
        if (polished) {
            vec2 shift = 0.089*(cloud.rg-0.5)+0.041*(grain.rg-0.5)+0.018*(dust.rg-0.5);
            seam = texture(section,0.5+UV2/3.2+shift).r;
            seam += 0.64*(cloud.b-0.5)+0.53*(grain.b-0.5)+0.31*(dust.b-0.5)-0.07;
            bite += 0.39*(1.-smoothstep(0.29,0.61,seam));
        } else {
            seam = 0.78+1.21*(cloud.b-0.5)+0.8*(grain.b-0.5)+0.41*(dust.b-0.5);
            bite += 0.41*(1.-smoothstep(0.31,0.64,seam));
        }
    }
    if (variety==1) bite+=0.107+(cut ? 0.039 : 0.);
    if (variety==2) bite+=0.038;
    if (magic==1) {
        bite = mix(bite*0.79-0.016,0.811+0.23*(grain.b-0.29)+0.23*pits+0.072*cloud.b,surge);
    }
    bite -= 0.55*scuff;
    float tarnish = smoothstep(0.39,0.75,bite);
    float red = smoothstep(0.62,0.83,bite);
    float green = smoothstep(0.764,0.941,bite);
    if (variety==2) {
        red = smoothstep(0.556,0.78,bite);
        green *= 0.12;
    }
    vec3 copper = mix(vec3(0.926,0.326,0.211),vec3(0.475,0.103,0.073),tarnish);
    if (variety==2) copper = mix(copper,vec3(0.446,0.056,0.047),0.17+0.29*tarnish);
    copper = mix(copper,vec3(0.986,0.401,0.268),scuff*0.87);
    if (!cut) {
        copper *= mix(vec3(1.,1.22,1.05),vec3(1.,1.34,1.12),clean)-surge*vec3(0.,0.22,0.05);
    }
    vec3 f = mix(copper,vec3(1.,0.906,0.84),0.78*grazing);
    vec3 metal = f*incident;
    metal /= 1.+0.19*clean*min(incident.r,2.4)*(1.-grazing);
    metal += vec3(0.042,0.018,0.012)*(0.61+0.48*n.y);
    float sun = 0.52+0.47*dot(n,normalize(vec3(0.44,0.78,0.41)));
    float glaze = 0.37+0.51*dust.b+0.40*grain.g+0.24*cloud.b;
    vec3 oxide = mix(vec3(0.034,0.009,0.017),vec3(0.22,0.021,0.013),cloud.b);
    vec3 jade = mix(vec3(0.006,0.042,0.027),vec3(0.065,0.307,0.181),grain.b);
    jade = mix(jade,vec3(0.049,0.206,0.199),smoothstep(0.58,0.95,cloud.b+0.11*grain.a));
    jade += vec3(0.11,0.146,0.125)*smoothstep(0.59,0.88,dust.b+0.21*pits);
    if (variety==1) jade = mix(jade,vec3(0.031,0.224,0.238),0.59*smoothstep(0.49,0.73,cloud.b+0.32*pits));
    if (variety==2) oxide*=vec3(1.07,0.82,1.48);
    metal += vec3(0.134,0.046,0.026)*ridge;
    metal = mix(metal,oxide*(0.38+sun)*glaze+incident*vec3(0.139,0.032,0.026),red*0.89);
    metal = mix(metal,jade*(0.17+sun)*glaze+0.016*incident,green*0.97);
    if (cut) {
        float ivory = 1.-smoothstep(0.297,0.407,seam);
        float agate = 0.49*cloud.b+0.34*grain.b+0.17*dust.b;
        vec3 ground = mix(vec3(0.023,0.034,0.048),vec3(0.486,0.468,0.415),smoothstep(0.46,0.598,agate));
        float crust = smoothstep(0.06,0.28,seam+0.21*(grain.b-0.5));
        if (variety==1) crust=max(crust,smoothstep(0.31,0.58,agate+0.26*pits));
        ground = mix(ground,variety==2 ? oxide : jade,crust*(variety==1 ? 0.95 : 0.55));
        ground += 0.18*strip(agate-0.489,0.016,0.009);
        metal = mix(metal,ground*(0.26+sun)*glaze+0.061*incident,ivory);
        metal += vec3(0.24,0.097,0.058)*strip(seam-0.525,0.024,0.018);
    }
    if (surface.w>0.) {
        metal = mix(metal,0.079+metal/(1.+0.59*metal),0.64*scuff);
        metal = metal*(1.-0.62*gouge)+vec3(0.52,0.221,0.155)*scratch;
    }
    if (irid_area>0.) {
        metal += peacock(distance_to_drop,q,cloud,cosine,seed,incident)*(1.-0.75*green);
    }
    if (magic==2) {
        float travel = fract(0.316*TIME+0.49*sin(seed)-0.66*COLOR.b-0.12*site.y-0.047*grain.b);
        float heat_v = strip(travel-0.36,0.096,0.081)+0.44*strip(travel-0.55,0.023,0.024);
        // A cooler afterglow follows the hot front along the last
        // terraces, strongest in the newly exposed copper.
        heat_v += 0.26*strip(travel-0.77,0.063,0.142)*(1.-0.68*green);
        float split = strip(travel-0.288,0.028,0.034);
        float thread = smoothstep(0.37,0.74,grain.b+0.41*grain.a+0.16*dust.r);
        metal += heat_v*(0.39+0.61*thread)*vec3(0.81,0.126,0.061)*(0.64+0.39*sun);
        metal += split*thread*vec3(0.79,0.47,0.281)*smoothstep(0.34,0.79,grain.g);
    } else if (magic==1) {
        metal += vec3(0.073,0.238,0.177)*waterline*glaze*(0.31+0.67*sun);
    }
    if (magic==3 && cut) {
        vec3 outside = reflect(-VIEW,normalize(NORMAL));
        vec2 warp = 0.043*(cloud.rg-0.5)+0.018*(grain.rg-0.5);
        vec4 hall = mirage(outside,into_view*site,seed,polished,warp);
        float open = smoothstep(0.19,0.78,cosine)*(1.-0.63*scuff)*hall.a;
        metal = mix(metal,0.19*metal+hall.rgb*glaze,open*0.94);
    }
    ALBEDO = metal*max(0.13,COLOR.g*(1.-0.57*cavity)*(1.-0.41*pits));
}
